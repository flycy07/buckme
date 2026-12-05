import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimens.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/money_format.dart';
import 'surfaces.dart';

/// Large "100 €" amount card (Quantità 7848), editable with the numeric
/// keyboard. Used by Quantità, the payment screen and the goal editor.
///
/// The visible label is plain text (exact "100 €" kerning); an invisible field
/// on top receives taps and keyboard input. While editing, a blinking caret
/// follows the digits.
class AmountField extends StatefulWidget {
  const AmountField({
    super.key,
    required this.controller,
    this.onChanged,
    this.autofocus = false,
    this.height = 96,
    this.maxDigits = 6,
  });

  final TextEditingController controller;
  final ValueChanged<int>? onChanged;
  final bool autofocus;
  final double height;
  final int maxDigits;

  static int valueOf(TextEditingController c) => int.tryParse(c.text) ?? 0;

  @override
  State<AmountField> createState() => _AmountFieldState();
}

class _AmountFieldState extends State<AmountField> with SingleTickerProviderStateMixin {
  final _focus = FocusNode();
  final _replaceOnNextEdit = _ReplaceOnFirstEdit();

  /// On iOS Safari a focus requested without a tap is ignored: the keyboard
  /// never opens, and the field already "has focus", so the tap that should
  /// open it does nothing and the amount stays on its default. There the user
  /// taps first, which is a real gesture and always works.
  bool get _autofocus =>
      widget.autofocus && defaultTargetPlatform != TargetPlatform.iOS;

  late final AnimationController _blink = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  );

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (_focus.hasFocus) {
        _replaceOnNextEdit.armed = true;
        _blink.repeat();
      } else {
        _blink.stop();
      }
      setState(() {});
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    _blink.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = AppTypography.amountLarge;
    // The real field sits on top with transparent text, instead of being
    // wrapped in Opacity(0): iOS Safari refuses to focus a text input whose
    // element is invisible, which left the amount stuck on its default.
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _focus.requestFocus(),
      child: AppCard(
        radius: AppDimens.radiusInner,
        padding: EdgeInsets.zero,
        child: SizedBox(
          height: widget.height,
          child: Stack(
            alignment: Alignment.center,
            children: [
              ValueListenableBuilder(
                valueListenable: widget.controller,
                builder: (context, value, _) => Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(MoneyFormat.amount(int.tryParse(value.text) ?? 0), style: style),
                    if (_focus.hasFocus)
                      FadeTransition(
                        opacity: _blink.drive(_BlinkTween()),
                        child: Container(
                          width: 2.5,
                          height: 36,
                          margin: const EdgeInsets.only(left: 3),
                          color: AppColors.primary,
                        ),
                      ),
                  ],
                ),
              ),
              Positioned.fill(
                child: TextField(
                  controller: widget.controller,
                  focusNode: _focus,
                  autofocus: _autofocus,
                  onChanged: (t) => widget.onChanged?.call(int.tryParse(t) ?? 0),
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    _replaceOnNextEdit,
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(widget.maxDigits),
                  ],
                  textAlign: TextAlign.center,
                  style: style.copyWith(color: Colors.transparent),
                  expands: true,
                  maxLines: null,
                  showCursor: false,
                  cursorColor: Colors.transparent,
                  enableInteractiveSelection: false,
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    counterText: '',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The field is invisible, so a selection can't be shown: after focusing,
/// the first keystroke replaces the whole amount (backspace clears it).
/// Platform-independent, unlike a select-all on focus.
class _ReplaceOnFirstEdit extends TextInputFormatter {
  bool armed = false;

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    if (!armed || oldValue.text == newValue.text) return newValue;
    armed = false;
    final old = oldValue.text, now = newValue.text;
    String typed;
    if (now.length <= old.length) {
      typed = '';
    } else if (now.startsWith(old)) {
      typed = now.substring(old.length);
    } else if (now.endsWith(old)) {
      typed = now.substring(0, now.length - old.length);
    } else {
      typed = now;
    }
    return TextEditingValue(text: typed, selection: TextSelection.collapsed(offset: typed.length));
  }
}

/// Square-wave blink: visible for the first half of each second.
class _BlinkTween extends Animatable<double> {
  @override
  double transform(double t) => t < 0.5 ? 1 : 0;
}

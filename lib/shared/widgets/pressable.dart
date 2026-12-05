import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimens.dart';

/// Interactive wrapper reproducing the prototype's touch feedback: a dark
/// outline appears around the touched element (photos 7658, 7676, 7696,
/// 7777, 7814) and stays visible while the next screen slides in.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    required this.onTap,
    this.borderRadius = const BorderRadius.all(Radius.circular(AppDimens.radiusCard)),
    this.outlineColor = AppColors.focusOutline,
    this.enabled = true,
    this.semanticLabel,
  });

  final Widget child;
  final VoidCallback? onTap;
  final BorderRadius borderRadius;
  final Color outlineColor;
  final bool enabled;
  final String? semanticLabel;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  static const _actionDelay = Duration(milliseconds: 90);
  static const _holdAfterTap = Duration(milliseconds: 450);

  bool _highlighted = false;
  int _generation = 0;

  bool get _active => widget.enabled && widget.onTap != null;

  void _set(bool value) {
    if (mounted && _highlighted != value) setState(() => _highlighted = value);
  }

  Future<void> _handleTap() async {
    final gen = ++_generation;
    _set(true);
    await Future<void>.delayed(_actionDelay);
    if (!mounted) return;
    widget.onTap?.call();
    await Future<void>.delayed(_holdAfterTap);
    if (gen == _generation) _set(false);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: _active,
      label: widget.semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: _active ? (_) => _set(true) : null,
        onTapCancel: _active ? () => _set(false) : null,
        onTap: _active ? _handleTap : null,
        child: Stack(
          children: [
            widget.child,
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedOpacity(
                  opacity: _highlighted ? 1 : 0,
                  duration: const Duration(milliseconds: 80),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: widget.borderRadius,
                      border: Border.all(
                        color: widget.outlineColor,
                        width: AppDimens.focusStroke,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

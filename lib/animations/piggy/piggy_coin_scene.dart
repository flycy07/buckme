import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// One-shot animation shown after money is put aside: a coin falls from above
/// into the slot of the real piggy bank artwork
/// (`assets/images/piggy_bank.png`), the piggy bounces, sparkles appear and the
/// amount pops up above it.
class PiggyCoinScene extends StatefulWidget {
  const PiggyCoinScene({super.key, required this.amount, this.height = 160});

  /// Amount just added, shown as "+X" once the coin is in.
  final int amount;
  final double height;

  @override
  State<PiggyCoinScene> createState() => _PiggyCoinSceneState();
}

class _PiggyCoinSceneState extends State<PiggyCoinScene>
    with SingleTickerProviderStateMixin {
  static const double _aspect = 688 / 560;
  static const double _topPadding = 24;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1700),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion) {
      _controller.value = 1;
    } else if (!_controller.isAnimating && _controller.value == 0) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final piggyHeight = widget.height - _topPadding;
    final piggyWidth = piggyHeight * _aspect;
    return Center(
      child: SizedBox(
        height: widget.height,
        width: piggyWidth,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              top: _topPadding,
              left: 0,
              right: 0,
              bottom: 0,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: AnimatedBuilder(
                      animation: _controller,
                      builder: (context, child) {
                        final motion = _Motion.of(_controller.value);
                        return Transform.translate(
                          offset: Offset(0, motion.hop),
                          child: Transform(
                            alignment: Alignment.bottomCenter,
                            transform: Matrix4.identity()
                              ..scale(1 + motion.squash * 0.8,
                                  1 - motion.squash),
                            child: child,
                          ),
                        );
                      },
                      child: Image.asset(
                        'assets/images/piggy_bank.png',
                        fit: BoxFit.contain,
                        filterQuality: FilterQuality.medium,
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: IgnorePointer(
                      child: AnimatedBuilder(
                        animation: _controller,
                        builder: (context, _) => CustomPaint(
                          painter: _CoinPainter(progress: _controller.value),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  final e = const Interval(0.55, 0.9, curve: Curves.easeOutCubic)
                      .transform(_controller.value);
                  return Opacity(
                    opacity: e,
                    child: Transform.translate(
                      offset: Offset(0, 8 * (1 - e)),
                      child: child,
                    ),
                  );
                },
                child: Text(
                  '+${widget.amount} €',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.goldDark,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    height: 1,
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

/// Squash and hop of the piggy once the coin is in.
class _Motion {
  const _Motion({required this.squash, required this.hop});

  final double squash;
  final double hop;

  factory _Motion.of(double t) {
    if (t <= 0.5) return const _Motion(squash: 0, hop: 0);
    final e = (t - 0.5) / 0.5;
    return _Motion(
      squash: 0.10 * math.cos(e * math.pi * 3.2) * math.exp(-4 * e),
      hop: -6.0 *
          math.sin(math.pi * ((t - 0.5) / 0.34).clamp(0.0, 1.0)),
    );
  }
}

/// Coin falling into the slot, plus the sparkles around the piggy.
class _CoinPainter extends CustomPainter {
  _CoinPainter({required this.progress});

  final double progress;

  /// Centre of the coin slot, relative to the piggy artwork.
  static const Offset _slot = Offset(0.475, 0.075);

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.clamp(0.0, 1.0);
    _paintCoin(canvas, size, t);
    _paintSparkles(canvas, size, t);
  }

  void _paintCoin(Canvas canvas, Size size, double t) {
    if (t >= 0.6) return;
    final fall = const Interval(0.05, 0.5, curve: Curves.easeInCubic).transform(t);
    final squeeze =
        const Interval(0.5, 0.6, curve: Curves.easeIn).transform(t);
    final radius = size.width * 0.062;
    final start = Offset(size.width * 0.57, -radius * 2.2);
    final end = Offset(_slot.dx * size.width, _slot.dy * size.height);
    final centre = Offset(
      start.dx + (end.dx - start.dx) * fall,
      start.dy + (end.dy - start.dy) * fall + squeeze * radius * 0.5,
    );
    final alpha = 1 - squeeze;

    canvas.save();
    canvas.translate(centre.dx, centre.dy);
    canvas.rotate(fall * 0.4);
    canvas.scale(1 + squeeze * 0.45, 1 - squeeze * 0.9);
    canvas.drawCircle(
      Offset.zero,
      radius,
      Paint()..color = AppColors.coinLight.withValues(alpha: alpha),
    );
    canvas.drawCircle(
      Offset.zero,
      radius,
      Paint()
        ..color = AppColors.coinRim.withValues(alpha: alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = radius * 0.22,
    );
    canvas.drawCircle(
      Offset.zero,
      radius * 0.66,
      Paint()
        ..color = AppColors.coin.withValues(alpha: alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = radius * 0.13,
    );
    final text = TextPainter(
      text: TextSpan(
        text: '€',
        style: TextStyle(
          color: AppColors.coinRim.withValues(alpha: alpha),
          fontSize: radius * 1.35,
          fontWeight: FontWeight.w900,
          height: 1,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    text.paint(canvas, Offset(-text.width / 2, -text.height / 2));
    canvas.restore();
  }

  void _paintSparkles(Canvas canvas, Size size, double t) {
    if (t < 0.5) return;
    final e = ((t - 0.5) / 0.45).clamp(0.0, 1.0);
    final opacity = math.sin(e * math.pi).clamp(0.0, 1.0);
    if (opacity <= 0) return;
    const sparkles = [
      (Offset(0.18, 0.22), 0.045),
      (Offset(0.72, 0.10), 0.035),
      (Offset(0.95, 0.42), 0.040),
      (Offset(0.24, 0.62), 0.030),
    ];
    final paint =
        Paint()..color = AppColors.goldLight.withValues(alpha: opacity);
    for (final (relative, scale) in sparkles) {
      final centre = Offset(relative.dx * size.width, relative.dy * size.height);
      final s = scale * size.width;
      final path = Path()
        ..moveTo(centre.dx, centre.dy - s)
        ..quadraticBezierTo(centre.dx, centre.dy, centre.dx + s, centre.dy)
        ..quadraticBezierTo(centre.dx, centre.dy, centre.dx, centre.dy + s)
        ..quadraticBezierTo(centre.dx, centre.dy, centre.dx - s, centre.dy)
        ..quadraticBezierTo(centre.dx, centre.dy, centre.dx, centre.dy - s)
        ..close();
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_CoinPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

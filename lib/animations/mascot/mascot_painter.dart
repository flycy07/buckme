import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'mascot_timeline.dart';

/// Paints the extruded "b" mascot and its coin at time [time] (seconds).
///
/// Geometry is expressed in the 100×120 unit space of [MascotTimeline] and
/// scaled so that the mascot is [mascotHeight] logical pixels tall, standing
/// on a ground line at [groundFraction] of the canvas height.
class MascotPainter extends CustomPainter {
  MascotPainter({
    required this.time,
    required this.mascotHeight,
    this.groundFraction = 0.84,
    this.celebrate = false,
  }) : super(repaint: time);

  final ValueListenable<double> time;
  final double mascotHeight;
  final double groundFraction;

  /// Goal reached: sunglasses, gold chain and money floating around.
  final bool celebrate;

  static final Path _front = _buildFront();
  static const _extrude = Offset(-7, -1.6);

  static Path _buildFront() {
    // Proportions from 7652/7664: short thick stem, large bowl.
    final stem = Path()
      ..addRRect(RRect.fromLTRBAndCorners(14, 14, 46, 112,
          topLeft: const Radius.circular(16),
          topRight: const Radius.circular(16),
          bottomLeft: const Radius.circular(20)));
    final bowl = Path()..addOval(Rect.fromCircle(center: const Offset(60, 78), radius: 42));
    return Path.combine(PathOperation.union, stem, bowl);
  }

  TextPainter? _dollar;

  @override
  void paint(Canvas canvas, Size size) {
    final t = time.value;
    final s = mascotHeight / MascotTimeline.unitHeight;
    final groundY = size.height * groundFraction;
    final cx = size.width / 2;

    // Fall distance: the feet start just above the top edge of the scene, so
    // the bottom of the b peeks in after ~0.1 s (7647).
    final drop = (groundY + size.height * 0.15) * MascotTimeline.fallHeight(t);

    _paintShadow(canvas, Offset(cx, groundY), s, t);

    // Money in the air, behind the mascot.
    if (celebrate && t > MascotTimeline.end) {
      canvas.save();
      canvas.translate(cx, groundY);
      canvas.scale(s);
      canvas.translate(-MascotTimeline.anchor.dx, -MascotTimeline.anchor.dy);
      _paintMoney(canvas, t);
      canvas.restore();
    }

    // Body, scaled around the ground contact point. In the idle loop it
    // leans a little toward the coin lying on its right.
    final scale = MascotTimeline.bodyScale(t);
    final lean = MascotTimeline.idleLean(t);
    canvas.save();
    final hop = celebrate ? MascotTimeline.celebrationHop(t) : 0.0;
    canvas.translate(cx + 2.5 * s * lean, groundY - drop - hop * s);
    canvas.rotate(MascotTimeline.bodyRotation(t) + 0.09 * lean);
    canvas.scale(s * scale.dx, s * scale.dy);
    canvas.translate(-MascotTimeline.anchor.dx, -MascotTimeline.anchor.dy);
    _paintBody(canvas);
    if (celebrate) {
      _paintCoolFace(canvas, t);
    } else {
      _paintFace(canvas, t, lean);
    }
    canvas.restore();

    if (MascotTimeline.coinVisible(t)) {
      canvas.save();
      canvas.translate(cx, groundY);
      canvas.scale(s);
      canvas.translate(-MascotTimeline.anchor.dx, -MascotTimeline.anchor.dy);
      _paintCoin(canvas, t);
      canvas.restore();
    }
  }

  void _paintShadow(Canvas canvas, Offset ground, double s, double t) {
    final sh = MascotTimeline.shadow(t);
    final w = 78 * s * sh.dx;
    final paint = Paint()
      ..color = AppColors.groundShadow.withValues(alpha: AppColors.groundShadow.a * sh.dy)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 1.2 * s);
    canvas.drawOval(
      Rect.fromCenter(center: ground.translate(2 * s, 0), width: w, height: 6.5 * s),
      paint,
    );
  }

  void _paintBody(Canvas canvas) {
    // Solid extrusion: sweep the silhouette along the depth vector.
    final side = Paint()..color = AppColors.mascotSide;
    const steps = 10;
    for (var i = steps; i >= 1; i--) {
      final k = i / steps;
      if (i == steps) side.color = AppColors.mascotSideDark;
      canvas.drawPath(_front.shift(_extrude * k), side);
      side.color = AppColors.mascotSide;
    }

    final bounds = _front.getBounds();
    final front = Paint()
      ..shader = const LinearGradient(
        begin: Alignment(-0.8, -1),
        end: Alignment(0.7, 1),
        colors: [AppColors.mascotFrontLight, AppColors.mascotFront],
      ).createShader(bounds);
    canvas.drawPath(_front, front);

    // Subtle rim light on the front edge.
    canvas.drawPath(
      _front,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = Colors.white.withValues(alpha: 0.25),
    );
  }

  void _paintFace(Canvas canvas, double t, double lean) {
    final lid = MascotTimeline.lid(t);
    final gaze = MascotTimeline.gazeDown(t);
    _paintEye(canvas, const Offset(49, 76), lid, gaze, left: true, side: lean);
    _paintEye(canvas, const Offset(73, 76), lid, gaze, left: false, side: lean);

    // Frown.
    final mouth = Path()
      ..moveTo(54, 99)
      ..quadraticBezierTo(61, 90.5, 68, 99);
    canvas.drawPath(
      mouth,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.9
        ..strokeCap = StrokeCap.round
        ..color = AppColors.mascotInk,
    );
  }

  void _paintEye(Canvas canvas, Offset c, double lid, double gaze,
      {required bool left, double side = 0}) {
    const w = 18.0, h = 15.0;
    final eyeRect = Rect.fromCenter(center: c, width: w, height: h);
    final ink = Paint()
      ..color = AppColors.mascotInk
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    if (lid >= 0.98) {
      // Closed: lid line + lower lash line ("= =" in 7650).
      final y = c.dy + 0.5;
      canvas.drawLine(Offset(c.dx - w / 2 + 0.5, y - 1.6), Offset(c.dx + w / 2 - 0.5, y - 1.6), ink);
      canvas.drawLine(Offset(c.dx - w / 2 + 2, y + 1.8), Offset(c.dx + w / 2 - 2, y + 1.8), ink..strokeWidth = 1.2);
      return;
    }

    final eye = Path()..addOval(eyeRect);
    canvas.drawPath(eye, Paint()..color = AppColors.mascotEyeWhite);

    canvas.save();
    canvas.clipPath(eye);
    // Pupil, low in the eye (gloomy look), drifting down toward the coin.
    // Pupil, low in the eye (gloomy look), drifting toward the coin.
    final pupil = Offset(c.dx + (left ? 0.3 : -0.3) + 2.2 * side, c.dy + 2.2 + 1.2 * gaze + 0.6 * side);
    canvas.drawCircle(pupil, 3.5, Paint()..color = AppColors.mascotInk);
    canvas.drawCircle(pupil.translate(-0.9, -1), 0.8, Paint()..color = Colors.white);

    // Upper lid, slanted downward toward the outer corner (sad/annoyed).
    final edgeY = eyeRect.top + h * lid;
    const tilt = 1.6;
    final outer = left ? eyeRect.left : eyeRect.right;
    final inner = left ? eyeRect.right : eyeRect.left;
    final lidPath = Path()
      ..moveTo(outer - (left ? 2 : -2), eyeRect.top - 4)
      ..lineTo(inner + (left ? 2 : -2), eyeRect.top - 4)
      ..lineTo(inner + (left ? 2 : -2), edgeY - tilt)
      ..lineTo(outer - (left ? 2 : -2), edgeY + tilt)
      ..close();
    canvas.drawPath(lidPath, Paint()..color = AppColors.mascotLid);
    canvas.drawLine(Offset(outer, edgeY + tilt), Offset(inner, edgeY - tilt), ink);
    canvas.restore();

    canvas.drawPath(
      eye,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..color = AppColors.mascotInk.withValues(alpha: 0.55),
    );
  }

  void _paintCoin(Canvas canvas, double t) {
    final pos = MascotTimeline.coinPosition(t);
    final facing = MascotTimeline.coinFacing(t);
    final lying = MascotTimeline.coinLying(t);
    const r = MascotTimeline.coinRadius;

    final fx = math.max(facing.abs(), 0.14);
    final sy = 1 - 0.42 * lying;

    canvas.save();
    canvas.translate(pos.dx, pos.dy + r * 0.42 * lying);
    canvas.rotate(MascotTimeline.coinRotation(t));
    canvas.scale(1, sy);

    // Edge thickness, visible when the coin turns.
    final edgeShift = (1 - fx) * 2.4 + 1.0;
    canvas.drawOval(
      Rect.fromCenter(center: Offset(edgeShift, 0), width: 2 * r * fx, height: 2 * r),
      Paint()..color = AppColors.coinRim,
    );
    canvas.drawRect(
      Rect.fromLTRB(0, -r, edgeShift, r),
      Paint()..color = AppColors.coinRim,
    );
    final faceRect = Rect.fromCenter(center: Offset.zero, width: 2 * r * fx, height: 2 * r);
    canvas.drawOval(
      faceRect,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.35, -0.4),
          colors: [AppColors.coinLight, AppColors.coin],
        ).createShader(faceRect),
    );

    // Idle glint: a slanted light band sweeping across the face.
    final shine = MascotTimeline.coinShine(t);
    if (shine != null) {
      canvas.save();
      canvas.clipPath(Path()..addOval(faceRect));
      canvas.translate(-1.8 * r + 3.6 * r * shine, 0);
      canvas.skew(-0.5, 0);
      canvas.drawRect(
        Rect.fromLTRB(-r * 0.3, -r * 1.2, r * 0.3, r * 1.2),
        Paint()..color = Colors.white.withValues(alpha: 0.9 * math.sin(math.pi * shine)),
      );
      canvas.restore();
    }
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 2 * r * fx * 0.72, height: 2 * r * 0.72),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = AppColors.coinRim.withValues(alpha: 0.7),
    );

    if (fx > 0.35) {
      final dollar = _dollar ??= TextPainter(
        text: const TextSpan(
          text: r'€',
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w900,
            color: AppColors.coinRim,
            height: 1,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      canvas.save();
      canvas.scale(fx, 1);
      dollar.paint(canvas, Offset(-dollar.width / 2, -dollar.height / 2));
      canvas.restore();
    }
    canvas.restore();

    final sparkle = MascotTimeline.coinSparkle(t);
    if (sparkle > 0) _paintSparkle(canvas, pos.translate(r * 0.75, -r * 0.2), sparkle);
  }

  /// Four-point star with a soft glow.
  void _paintSparkle(Canvas canvas, Offset c, double k) {
    final len = 10 * k, w = 1.8 * k;
    final star = Path()
      ..moveTo(c.dx, c.dy - len)
      ..quadraticBezierTo(c.dx + w, c.dy - w, c.dx + len, c.dy)
      ..quadraticBezierTo(c.dx + w, c.dy + w, c.dx, c.dy + len)
      ..quadraticBezierTo(c.dx - w, c.dy + w, c.dx - len, c.dy)
      ..quadraticBezierTo(c.dx - w, c.dy - w, c.dx, c.dy - len)
      ..close();
    canvas.drawCircle(
      c,
      len * 0.6,
      Paint()
        ..color = AppColors.coinLight.withValues(alpha: 0.55 * k)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
    );
    canvas.drawPath(star, Paint()..color = Colors.white.withValues(alpha: k));
  }

  /// Happy face plus the accessories of the goal-reached state.
  void _paintCoolFace(Canvas canvas, double t) {
    // Grin: dark mouth with a white row of teeth and the tongue.
    final mouth = Path()
      ..moveTo(49, 96)
      ..quadraticBezierTo(61, 112, 73, 96)
      ..close();
    canvas.drawPath(mouth, Paint()..color = AppColors.mascotMouth);
    canvas.save();
    canvas.clipPath(mouth);
    canvas.drawRect(const Rect.fromLTRB(45, 90, 77, 99), Paint()..color = AppColors.mascotEyeWhite);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(61, 108), width: 12, height: 8),
      Paint()..color = AppColors.mascotTongue,
    );
    canvas.restore();
    canvas.drawPath(
      mouth,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..strokeJoin = StrokeJoin.round
        ..color = AppColors.mascotInk,
    );

    final pop = MascotTimeline.celebrationPop(t);
    if (pop <= 0) return; // still falling: no accessories yet

    canvas.save();
    canvas.translate(61, 80);
    canvas.scale(pop, pop);
    canvas.translate(-61, -80);
    _paintGlasses(canvas, t);
    _paintChain(canvas, t);
    canvas.restore();
  }

  void _paintGlasses(Canvas canvas, double t) {
    final lensLeft = RRect.fromLTRBAndCorners(
      40, 69, 57, 84,
      topLeft: const Radius.circular(5),
      topRight: const Radius.circular(3),
      bottomLeft: const Radius.circular(3),
      bottomRight: const Radius.circular(6),
    );
    final lensRight = RRect.fromLTRBAndCorners(
      65, 69, 82, 84,
      topLeft: const Radius.circular(3),
      topRight: const Radius.circular(5),
      bottomLeft: const Radius.circular(6),
      bottomRight: const Radius.circular(3),
    );
    final frame = Paint()..color = AppColors.glasses;
    canvas.drawRRect(lensLeft.inflate(1.3), frame);
    canvas.drawRRect(lensRight.inflate(1.3), frame);

    final lensPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF4A4A55), AppColors.glasses],
      ).createShader(lensLeft.outerRect);
    canvas.drawRRect(lensLeft, lensPaint);
    canvas.drawRRect(lensRight, lensPaint);
    canvas.drawLine(const Offset(58, 74), const Offset(64, 74), frame..strokeWidth = 2.6);

    // Temple arm running back along the left side of the head.
    final arm = Path()
      ..moveTo(40, 71)
      ..lineTo(24, 66)
      ..lineTo(15, 68);
    canvas.drawPath(
      arm,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..color = AppColors.glasses,
    );

    // Moving glint on the lenses.
    final glint = MascotTimeline.glassesGlint(t);
    if (glint > 0) {
      final shift = -10 + 24 * glint;
      for (final r in [lensLeft, lensRight]) {
        canvas.save();
        canvas.clipRRect(r);
        canvas.drawRect(
          Rect.fromLTWH(r.left + shift, r.top - 4, 4, r.height + 8),
          Paint()..color = Colors.white.withValues(alpha: 0.55 * math.sin(math.pi * glint)),
        );
        canvas.restore();
      }
    }
  }

  void _paintChain(Canvas canvas, double t) {
    final sway = MascotTimeline.chainSway(t);
    canvas.save();
    canvas.translate(61, 96);
    canvas.rotate(sway);

    // Chain: alternating links following the bottom of the bowl.
    const links = 9;
    for (var i = 0; i < links; i++) {
      final k = i / (links - 1);
      final x = -27 + 54 * k;
      final y = 14 + 7 * (1 - math.pow(2 * k - 1, 2).toDouble());
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(i.isEven ? 0.4 : -0.4);
      canvas.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(-3.4, -2.2, 6.8, 4.4), const Radius.circular(2.2)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..color = i.isEven ? AppColors.gold : AppColors.goldLight,
      );
      canvas.restore();
    }

    // € pendant hanging under the middle link.
    const pendant = Offset(0, 27);
    canvas.drawCircle(pendant.translate(0.6, 0.8), 6.4, Paint()..color = AppColors.goldDark);
    canvas.drawCircle(
      pendant,
      6,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.4, -0.5),
          colors: [AppColors.goldLight, AppColors.gold],
        ).createShader(Rect.fromCircle(center: pendant, radius: 6)),
    );
    final dollar = _dollar ??= TextPainter(
      text: const TextSpan(
        text: r'€',
        style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900, color: AppColors.goldDark, height: 1),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    dollar.paint(canvas, pendant - Offset(dollar.width / 2, dollar.height / 2));
    canvas.restore();
  }

  /// Banknotes and coins drifting around the celebrating mascot.
  void _paintMoney(Canvas canvas, double t) {
    final loop = (t - MascotTimeline.end) / MascotTimeline.idlePeriod;

    // Two banknotes fluttering at the sides.
    const bills = [Offset(-46, 52), Offset(48, 38)];
    for (var i = 0; i < bills.length; i++) {
      final phase = (loop + i * 0.45) * 2 * math.pi;
      final pos = bills[i].translate(3.5 * math.sin(phase), 4 * math.cos(phase));
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(0.35 * math.sin(phase + 1.2));
      canvas.scale(1, 1 - 0.35 * math.sin(phase).abs());
      _paintBill(canvas);
      canvas.restore();
    }

    // Three coins circling behind the head.
    for (var i = 0; i < 3; i++) {
      final phase = (loop + i / 3) * 2 * math.pi;
      final pos = Offset(
        61 + 44 * math.cos(phase + i * 1.1),
        58 + 22 * math.sin(phase * 1.0 + i * 1.7),
      );
      final facing = 0.3 + 0.7 * math.cos(2 * phase + i).abs();
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.scale(facing, 1);
      canvas.drawCircle(const Offset(0.8, 1), 7, Paint()..color = AppColors.goldDark);
      canvas.drawCircle(
        Offset.zero,
        6.6,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-0.4, -0.5),
            colors: [AppColors.goldLight, AppColors.gold],
          ).createShader(Rect.fromCircle(center: Offset.zero, radius: 6.6)),
      );
      final mark = _dollar ??= TextPainter(
        text: const TextSpan(
          text: r'€',
          style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w900, color: AppColors.goldDark, height: 1),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      if (facing > 0.55) mark.paint(canvas, Offset(-mark.width / 2, -mark.height / 2));
      canvas.restore();
    }
  }

  void _paintBill(Canvas canvas) {
    final rect = RRect.fromRectAndRadius(const Rect.fromLTWH(-14, -8, 28, 16), const Radius.circular(2));
    canvas.drawRRect(rect.shift(const Offset(1.2, 1.4)), Paint()..color = Colors.black.withValues(alpha: 0.12));
    canvas.drawRRect(rect, Paint()..color = AppColors.bill);
    canvas.drawRRect(
      rect.deflate(2.2),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = AppColors.billLight,
    );
    canvas.drawCircle(
      Offset.zero,
      4.6,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..color = AppColors.billLight,
    );
    final mark = _dollar ??= TextPainter(
      text: const TextSpan(
        text: r'€',
        style: TextStyle(fontSize: 8, fontWeight: FontWeight.w900, color: AppColors.billLight, height: 1),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    mark.paint(canvas, Offset(-mark.width / 2, -mark.height / 2));
  }

  @override
  bool shouldRepaint(MascotPainter old) =>
      old.mascotHeight != mascotHeight ||
      old.groundFraction != groundFraction ||
      old.celebrate != celebrate ||
      old.time != time;
}

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Thin line icons drawn to match the reference style (1.4 dp strokes).
/// Replace with the official SVGs when available (docs/02 §C6).
enum LineIconType { card, piggy, cash, atm }

class LineIcon extends StatelessWidget {
  const LineIcon(this.type, {super.key, this.size = 20, this.color = AppColors.textPrimary, this.accent});

  final LineIconType type;
  final double size;
  final Color color;

  /// Secondary colour (the ATM body is purple in photo 7696).
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final aspect = switch (type) {
      LineIconType.atm => 1.1,
      LineIconType.card || LineIconType.cash || LineIconType.piggy => 0.72,
    };
    return CustomPaint(
      size: Size(size, size * aspect),
      painter: _LineIconPainter(type, color, accent ?? color),
    );
  }
}

class _LineIconPainter extends CustomPainter {
  _LineIconPainter(this.type, this.color, this.accent);

  final LineIconType type;
  final Color color;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = (w / 14).clamp(1.2, 2.6)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    switch (type) {
      case LineIconType.card:
        final r = RRect.fromRectAndRadius(
            Rect.fromLTWH(stroke.strokeWidth / 2, stroke.strokeWidth / 2, w - stroke.strokeWidth, h - stroke.strokeWidth),
            Radius.circular(w * 0.12));
        canvas.drawRRect(r, stroke);
        canvas.drawLine(Offset(w * 0.2, h * 0.55), Offset(w * 0.55, h * 0.55), stroke);
        canvas.drawLine(Offset(w * 0.2, h * 0.72), Offset(w * 0.4, h * 0.72), stroke);
      case LineIconType.cash:
        final r = Rect.fromLTWH(stroke.strokeWidth / 2, stroke.strokeWidth / 2, w - stroke.strokeWidth, h - stroke.strokeWidth);
        canvas.drawRect(r, stroke);
        final tp = TextPainter(
          text: TextSpan(
            text: r'€',
            style: TextStyle(color: color, fontSize: h * 0.72, fontWeight: FontWeight.w700, height: 1),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset((w - tp.width) / 2, (h - tp.height) / 2));
      case LineIconType.piggy:
        final body = Rect.fromLTWH(w * 0.12, h * 0.14, w * 0.74, h * 0.66);
        final path = Path()
          ..addRRect(RRect.fromRectAndRadius(body, Radius.circular(h * 0.33)));
        canvas.drawPath(path, stroke);
        // snout
        canvas.drawLine(Offset(w * 0.86, h * 0.38), Offset(w * 0.97, h * 0.38), stroke);
        canvas.drawLine(Offset(w * 0.97, h * 0.38), Offset(w * 0.97, h * 0.58), stroke);
        canvas.drawLine(Offset(w * 0.97, h * 0.58), Offset(w * 0.86, h * 0.58), stroke);
        // legs + ear + slot
        canvas.drawLine(Offset(w * 0.28, h * 0.8), Offset(w * 0.28, h * 0.95), stroke);
        canvas.drawLine(Offset(w * 0.66, h * 0.8), Offset(w * 0.66, h * 0.95), stroke);
        canvas.drawLine(Offset(w * 0.40, h * 0.30), Offset(w * 0.58, h * 0.30), stroke);
        canvas.drawLine(Offset(w * 0.02, h * 0.40), Offset(w * 0.12, h * 0.46), stroke);
      case LineIconType.atm:
        final accentStroke = Paint()
          ..color = accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke.strokeWidth
          ..strokeJoin = StrokeJoin.miter;
        // ATM body (open on the right where the hand overlaps).
        final atm = Path()
          ..moveTo(w * 0.42, h * 0.83)
          ..lineTo(w * 0.04, h * 0.83)
          ..lineTo(w * 0.04, h * 0.04)
          ..lineTo(w * 0.62, h * 0.04)
          ..lineTo(w * 0.62, h * 0.30);
        canvas.drawPath(atm, accentStroke);
        canvas.drawLine(Offset(w * 0.18, h * 0.18), Offset(w * 0.18, h * 0.70), accentStroke);
        canvas.drawCircle(Offset(w * 0.47, h * 0.20), w * 0.055, stroke);
        // Hand with index finger pressing.
        final hand = Path()
          ..moveTo(w * 0.46, h * 0.50)
          ..lineTo(w * 0.43, h * 0.40)
          ..quadraticBezierTo(w * 0.42, h * 0.33, w * 0.48, h * 0.33)
          ..lineTo(w * 0.60, h * 0.55)
          ..lineTo(w * 0.64, h * 0.40)
          ..quadraticBezierTo(w * 0.69, h * 0.33, w * 0.74, h * 0.40)
          ..lineTo(w * 0.92, h * 0.62)
          ..quadraticBezierTo(w * 0.97, h * 0.70, w * 0.90, h * 0.80)
          ..lineTo(w * 0.78, h * 0.96)
          ..lineTo(w * 0.55, h * 0.96)
          ..quadraticBezierTo(w * 0.47, h * 0.96, w * 0.45, h * 0.86)
          ..lineTo(w * 0.40, h * 0.62)
          ..quadraticBezierTo(w * 0.40, h * 0.52, w * 0.46, h * 0.50)
          ..close();
        canvas.drawPath(hand, stroke);
    }
  }

  @override
  bool shouldRepaint(_LineIconPainter old) =>
      old.type != type || old.color != color || old.accent != accent;
}

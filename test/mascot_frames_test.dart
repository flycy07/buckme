import 'package:buckme/animations/mascot/mascot_painter.dart';
import 'package:buckme/animations/mascot/mascot_timeline.dart';
import 'package:buckme/core/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Renders the mascot timeline at the instants of the reference photos
/// (7646 → 7664), plus the idle loop, into strips for visual comparison.
///
/// Regenerate with: flutter test --update-goldens test/mascot_frames_test.dart
void main() {
  const introTimes = [0.0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 1.0, 1.1, 1.2, 1.5, 1.8];
  // Idle loop (B5): rest, blink, lean, glint, sparkle, back.
  const idleTimes = [0.2, 0.59, 1.3, 1.6, 1.75, 2.0, 2.4, 3.0];

  Future<void> strip(WidgetTester tester, List<double> times, String golden) async {
    const cols = 7;
    final rows = (times.length / cols).ceil();
    tester.view.physicalSize = Size(cols * 220, rows * 140);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: RepaintBoundary(
          child: ColoredBox(
            color: Colors.white,
            child: Wrap(
              children: [
                for (final t in times)
                  Container(
                    width: 220,
                    height: 140,
                    padding: const EdgeInsets.all(5),
                    child: ColoredBox(
                      color: AppColors.illustrationGray,
                      child: ClipRect(
                        child: CustomPaint(
                          painter: MascotPainter(
                            time: ValueNotifier(t),
                            mascotHeight: 130 * 0.6,
                            groundFraction: 0.85,
                          ),
                          size: Size.infinite,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    await expectLater(find.byType(RepaintBoundary).first, matchesGoldenFile(golden));
  }

  testWidgets('mascot intro frame strip', (tester) async {
    await strip(tester, introTimes, 'goldens/mascot_frames.png');
  });

  testWidgets('mascot idle loop strip', (tester) async {
    await strip(tester, [for (final u in idleTimes) MascotTimeline.end + u], 'goldens/mascot_idle.png');
  });
}

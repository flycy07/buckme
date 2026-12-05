import 'package:flutter/material.dart';

import 'mascot_painter.dart';
import 'mascot_timeline.dart';

/// Self-contained, replayable "b + coin" animation.
///
/// Increment [playToken] to replay it (Home does so every time it becomes
/// visible again, as in photo 7767). With system "reduce motion" enabled the
/// final frame is shown directly.
class MascotScene extends StatefulWidget {
  const MascotScene({
    super.key,
    required this.mascotHeight,
    this.playToken = 0,
    this.groundFraction = 0.84,
    this.delay = Duration.zero,
    this.celebrate = false,
  });

  final double mascotHeight;
  final int playToken;
  final double groundFraction;
  final Duration delay;

  /// Goal reached: the mascot wears sunglasses and a gold chain, with money
  /// floating around. It goes back to normal when the balance drops again.
  final bool celebrate;

  @override
  State<MascotScene> createState() => _MascotSceneState();
}

class _MascotSceneState extends State<MascotScene> with TickerProviderStateMixin {
  /// The 2 s intro (drop + coin), then [_idle] loops forever (B5).
  late final AnimationController _intro =
      AnimationController(vsync: this, duration: MascotTimeline.duration)
        ..addStatusListener(_onIntroStatus);
  late final AnimationController _idle = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: (MascotTimeline.idlePeriod * 1000).round()),
  );
  late final _TimeListenable _time = _TimeListenable(_intro, _idle);
  int _run = 0;

  bool get _reduceMotion => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_intro.status == AnimationStatus.dismissed && !_intro.isAnimating) _play();
  }

  @override
  void didUpdateWidget(MascotScene oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.playToken != widget.playToken ||
        (oldWidget.celebrate != widget.celebrate && !oldWidget.celebrate)) {
      _play();
    }
  }

  void _onIntroStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && !_reduceMotion) _idle.repeat();
  }

  Future<void> _play() async {
    final run = ++_run;
    _idle
      ..stop()
      ..value = 0;
    if (_reduceMotion) {
      _intro.value = 1;
      return;
    }
    _intro.value = 0;
    if (widget.delay > Duration.zero) {
      await Future<void>.delayed(widget.delay);
      if (!mounted || run != _run) return;
    }
    _intro.forward(from: 0);
  }

  @override
  void dispose() {
    _time.dispose();
    _intro.dispose();
    _idle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        painter: MascotPainter(
          time: _time,
          mascotHeight: widget.mascotHeight,
          groundFraction: widget.groundFraction,
          celebrate: widget.celebrate,
        ),
        size: Size.infinite,
      ),
    );
  }
}

/// Elapsed seconds: intro time, then intro end + time inside the idle loop.
class _TimeListenable extends ValueNotifier<double> {
  _TimeListenable(this._intro, this._idle) : super(0) {
    _intro.addListener(_sync);
    _idle.addListener(_sync);
  }

  final AnimationController _intro;
  final AnimationController _idle;

  void _sync() {
    final introT = _intro.value * MascotTimeline.end;
    value = _intro.isCompleted && _idle.value > 0
        ? MascotTimeline.end + 1e-6 + _idle.value * MascotTimeline.idlePeriod
        : introT;
  }

  @override
  void dispose() {
    _intro.removeListener(_sync);
    _idle.removeListener(_sync);
    super.dispose();
  }
}

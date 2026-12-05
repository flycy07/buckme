import 'dart:math' as math;
import 'dart:ui';

/// Pure timeline of the "b + coin" animation, reconstructed from the burst
/// photos 7646 → 7664 (≈100 ms apart). Every value is a function of the
/// elapsed time `t` (seconds), so the painter stays stateless and the motion
/// is identical at 60 or 120 Hz.
///
/// | t (s) | photo | body                                   | coin                         |
/// |-------|-------|----------------------------------------|------------------------------|
/// | 0.0   | 7646  | not visible                            | —                            |
/// | 0.1   | 7647  | bottom peeks in from the top edge      | —                            |
/// | 0.2   | 7648  | mid-air, slightly tilted, small shadow | —                            |
/// | 0.3   | 7649  | almost down, stretched vertically      | —                            |
/// | 0.4   | 7650  | strong squash, eyes shut               | appears high, top-right      |
/// | 0.5   | 7651  | recovering, wincing                    | hits the top of the bowl     |
/// | 0.6   | 7652  | rest shape, eyes open, annoyed         | dropped to the ground (right)|
/// | 0.7   | 7653  |                                        | bounces up, eye level        |
/// | 0.8–1.0 | 54-56 |                                      | top-right of the head        |
/// | 1.1   | 7657  |                                        | coming down, right edge      |
/// | 1.2   | 7658  | squints                                | in front of the right eye    |
/// | 1.5   | 7661  | looks down                             | near the ground              |
/// | 1.8   | 7664  | final pose                             | lying on the ground          |
///
/// After the intro (t > [end]) an idle loop of [idlePeriod] seconds repeats
/// (brief B5): a blink, a small lean toward the coin, and the coin sparkling.
abstract final class MascotTimeline {
  static const duration = Duration(milliseconds: 2000);
  static const double end = 2.0;

  // Unit space of the mascot: 100 × 120, ground at y = 120.
  static const double unitWidth = 100;
  static const double unitHeight = 120;
  static const Offset anchor = Offset(58, 119);

  static const double impact = 0.36;

  // ---- Idle loop (B5) -------------------------------------------------------

  static const double idlePeriod = 3.6;

  /// Position inside the idle loop, or null during the intro.
  static double? idlePhase(double t) => t <= end ? null : (t - end) % idlePeriod;

  /// 0 → 1 → 0 lean toward the coin (right side), held in the middle.
  static double idleLean(double t) {
    final u = idlePhase(t);
    if (u == null) return 0;
    if (u < 1.1) return 0;
    if (u < 1.5) return _smooth(_norm(u, 1.1, 1.5));
    if (u < 2.2) return 1;
    if (u < 2.6) return 1 - _smooth(_norm(u, 2.2, 2.6));
    return 0;
  }

  /// Glint sweeping across the coin face: progress 0..1, or null when idle.
  static double? coinShine(double t) {
    final u = idlePhase(t);
    if (u == null || u < 1.45 || u > 2.05) return null;
    return _norm(u, 1.45, 2.05);
  }

  /// Star sparkle intensity on the coin edge (0 = hidden).
  static double coinSparkle(double t) {
    final u = idlePhase(t);
    if (u == null || u < 1.7 || u > 2.3) return 0;
    return math.sin(math.pi * _norm(u, 1.7, 2.3));
  }

  // ---- Goal reached (sunglasses, chain, money) -----------------------------

  /// 0 → 1 with a small overshoot: the accessories pop on after landing.
  static double celebrationPop(double t) {
    if (t < impact) return 0;
    final k = _norm(t, impact, 0.66);
    const c = 1.70158;
    final q = k - 1;
    return (1 + (c + 1) * q * q * q + c * q * q).clamp(0.0, 1.22);
  }

  /// Little upward hop of the whole body when celebrating (mascot units).
  static double celebrationHop(double t) {
    final u = idlePhase(t);
    if (u == null) return 0;
    final s = math.sin(2 * math.pi * u / idlePeriod);
    return s <= 0 ? 0 : 1.7 * s;
  }

  /// Gentle swing of the gold chain, in radians.
  static double chainSway(double t) {
    final u = idlePhase(t);
    if (u == null) return 0;
    return 0.08 * math.sin(2 * math.pi * u / idlePeriod);
  }

  /// 0 → 1 glint running across the sunglasses, 0 when there is none.
  static double glassesGlint(double t) {
    final u = idlePhase(t);
    if (u == null || u < 2.5 || u > 3.2) return 0;
    return _norm(u, 2.5, 3.2);
  }

  // ---- Body ---------------------------------------------------------------

  /// 1 = start of the fall (above the scene), 0 = on the ground.
  /// Ease-in-out sine matches the measured positions of 7647–7649.
  static double fallHeight(double t) {
    if (t >= impact) return 0;
    final k = t / impact;
    return 1 - (1 - math.cos(math.pi * k)) / 2;
  }

  /// Tilt while falling (7648, 7649), in radians.
  static double bodyRotation(double t) => t >= impact ? 0 : 0.14 * fallHeight(t);

  /// Horizontal / vertical scale of the body (squash & stretch).
  static Offset bodyScale(double t) {
    if (t < impact) {
      final k = _smooth(_norm(t, 0.18, impact));
      return Offset(1 - 0.1 * k, 1 + 0.16 * k);
    }
    if (t < 0.42) {
      final k = _easeOut(_norm(t, impact, 0.42));
      return Offset(_lerp(0.9, 1.28, k), _lerp(1.16, 0.6, k));
    }
    if (t < 0.85) {
      // Damped spring back to rest: ~0.88 at 0.5 s (7651), ~1.0 at 0.6 s (7652).
      final k = _norm(t, 0.42, 0.85);
      final damp = math.exp(-4 * k) * math.cos(1.5 * math.pi * k);
      return Offset(1 + 0.28 * damp, 1 - 0.4 * damp);
    }
    return const Offset(1, 1);
  }

  /// Ground shadow: (width factor, opacity factor).
  static Offset shadow(double t) {
    final r = 1 - fallHeight(t).clamp(0.0, 1.0);
    final s = bodyScale(t).dx;
    return Offset((0.4 + 0.6 * r) * s, 0.25 + 0.75 * r);
  }

  /// Upper-lid coverage of the eyes: 0 = wide open, 1 = shut.
  static double lid(double t) {
    final u = idlePhase(t);
    if (u != null) {
      // Blink: 0.5 → shut → 0.5 in 180 ms.
      if (u >= 0.5 && u < 0.68) return 0.5 + 0.5 * math.sin(math.pi * _norm(u, 0.5, 0.68));
      return 0.5;
    }
    if (t < impact) return 0.3; // falling: open, already gloomy (7648)
    if (t < 0.56) return 1; // shut / wincing (7650 – 7651)
    if (t < 0.62) return _lerp(1, 0.45, _easeOut(_norm(t, 0.56, 0.62)));
    if (t < 1.1) return 0.45; // annoyed (7652 – 7657)
    if (t < 1.18) return _lerp(0.45, 0.78, _smooth(_norm(t, 1.1, 1.18))); // squint
    if (t < 1.3) return 0.78; // 7658 / 7777
    if (t < 1.45) return _lerp(0.78, 0.5, _smooth(_norm(t, 1.3, 1.45)));
    return 0.5;
  }

  /// Pupils look down toward the coin at the end (7661, 7664, 7838).
  static double gazeDown(double t) => _smooth(_norm(t, 1.3, 1.6));

  // ---- Coin ---------------------------------------------------------------

  static const double coinRadius = 9;
  static const double coinAppear = 0.38;
  static const double _groundY = 111; // coin centre when touching the ground

  /// Key positions (time, x, y) read from the photos, in mascot units.
  static const _coinKeys = <(double, double, double)>[
    (0.38, 95, -24),
    (0.50, 95, 41), // hits the bowl (7651)
    (0.60, 105, _groundY), // on the ground, right side (7652)
    (0.70, 99, 76), // eye level (7653)
    (0.80, 96, 58), // (7654)
    (1.00, 95, 52), // top-right of the head (7656)
    (1.10, 93, 66), // (7657)
    (1.20, 77, 75), // in front of the right eye (7658)
    (1.50, 92, 102), // near the ground (7661)
    (1.64, 99, _groundY), // lands
    (1.76, 102, 106), // small hop
    (1.88, 104, _groundY), // rest (7664)
  ];

  static bool coinVisible(double t) => t >= coinAppear;

  static Offset coinPosition(double t) {
    final keys = _coinKeys;
    if (t <= keys.first.$1) return Offset(keys.first.$2, keys.first.$3);
    if (t >= keys.last.$1) return Offset(keys.last.$2, keys.last.$3);
    var i = 0;
    while (t > keys[i + 1].$1) {
      i++;
    }
    final a = keys[i], b = keys[i + 1];
    var k = (t - a.$1) / (b.$1 - a.$1);
    // The first drop accelerates (gravity); the rest follows a smooth spline.
    if (i == 0 || i == 1) k = k * k;
    final p0 = keys[math.max(i - 1, 0)], p3 = keys[math.min(i + 2, keys.length - 1)];
    return Offset(
      _catmullRom(p0.$2, a.$2, b.$2, p3.$2, k),
      math.min(_catmullRom(p0.$3, a.$3, b.$3, p3.$3, k), _groundY),
    );
  }

  /// Coin facing: 1 = front, 0 = edge-on (spin around the vertical axis).
  static double coinFacing(double t) {
    if (t < 1.64) return math.cos(15 * (t - coinAppear));
    final last = math.cos(15 * (1.64 - coinAppear));
    return _lerp(last, 1, _smooth(_norm(t, 1.64, 1.9)));
  }

  /// In-plane rotation (tumbling while airborne).
  static double coinRotation(double t) {
    if (t < 1.64) return 0.45 * math.sin(7 * (t - coinAppear));
    return _lerp(0.45 * math.sin(7 * (1.64 - coinAppear)), 0, _smooth(_norm(t, 1.64, 1.9)));
  }

  /// Vertical squash of the coin once it lies on the ground (7664, 7838).
  static double coinLying(double t) => _smooth(_norm(t, 1.76, 1.95));

  // ---- helpers ------------------------------------------------------------

  static double _catmullRom(double p0, double p1, double p2, double p3, double k) {
    final k2 = k * k, k3 = k2 * k;
    return 0.5 *
        ((2 * p1) +
            (-p0 + p2) * k +
            (2 * p0 - 5 * p1 + 4 * p2 - p3) * k2 +
            (-p0 + 3 * p1 - 3 * p2 + p3) * k3);
  }

  static double _norm(double t, double a, double b) => ((t - a) / (b - a)).clamp(0.0, 1.0);
  static double _lerp(double a, double b, double k) => a + (b - a) * k;
  static double _smooth(double k) => k * k * (3 - 2 * k);
  static double _easeOut(double k) => 1 - math.pow(1 - k, 3).toDouble();
}

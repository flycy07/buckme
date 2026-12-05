import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

import '../../app/app_scope.dart';
import '../../core/routing/app_router.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/loan_link.dart';
import '../../shared/widgets/buckme_logo.dart';

/// Splash: the brand intro video plays full screen, then the app opens.
///
/// The bundled MP4 (`assets/video/splash_intro.mp4`, 1080×1920, no audio) is
/// muted so phones and browsers let it autoplay. If the file cannot be read
/// or played, the static splash background with the logo shows instead and the
/// app moves on after a short pause.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  static const videoAsset = 'assets/video/splash_intro.mp4';

  /// How long the static splash waits when the video is unavailable.
  static const fallbackHold = Duration(milliseconds: 1500);

  /// Hard stop, in case the player never reports the end of the clip.
  static const backstop = Duration(seconds: 9);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  late final VideoPlayerController _controller;
  Timer? _backstop;
  Timer? _endTimer;
  bool _ready = false;
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.asset(SplashScreen.videoAsset)
      ..addListener(_onValue);
    _controller.setLooping(false);
    _controller.setVolume(0);
    _backstop = Timer(SplashScreen.backstop, _leave);
    _controller.initialize().then((_) {
      if (!mounted) return;
      _controller.setVolume(0);
      _controller.play();
      setState(() => _ready = true);
      final length = _controller.value.duration;
      _endTimer = Timer(
        length > Duration.zero ? length + const Duration(milliseconds: 250) : Duration.zero,
        _leave,
      );
    }).catchError((Object _) {
      if (!mounted) return;
      // No video: the brand still stays up for a moment, then the app opens.
      _backstop?.cancel();
      _backstop = Timer(SplashScreen.fallbackHold, _leave);
    });
  }

  void _onValue() {
    if (!_ready) return;
    final value = _controller.value;
    if (value.duration <= Duration.zero) return;
    if (value.position >= value.duration - const Duration(milliseconds: 60)) {
      _leave();
    }
  }

  /// Decides where the app opens; runs once.
  Future<void> _leave() async {
    if (_leaving || !mounted) return;
    _leaving = true;
    _backstop?.cancel();
    _endTimer?.cancel();
    final deps = AppScope.of(context);
    await deps.ready;
    if (!mounted) return;
    SystemChrome.setSystemUIOverlayStyle(AppTheme.lightOverlay);
    final shared = LoanLink.decode(LoanLink.openedToken);
    if (shared != null) {
      Navigator.of(context)
          .pushReplacementNamed(AppRoutes.loanView, arguments: shared);
      return;
    }
    Navigator.of(context).pushReplacementNamed(
      deps.profile.isSignedIn ? AppRoutes.home : AppRoutes.welcome,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Decode every brand image now, so the next screen has no pop-in.
    BrandAssets.precache(context);
  }

  @override
  void dispose() {
    _backstop?.cancel();
    _endTimer?.cancel();
    _controller.removeListener(_onValue);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.darkOverlay,
      child: Scaffold(
        backgroundColor: const Color(0xFF0E0E0E),
        body: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(BrandAssets.splashBackground, fit: BoxFit.cover),
            if (_ready)
              FittedBox(
                fit: BoxFit.cover,
                clipBehavior: Clip.hardEdge,
                child: SizedBox(
                  width: _controller.value.size.width,
                  height: _controller.value.size.height,
                  child: VideoPlayer(_controller),
                ),
              )
            else
              const _BrandStill(),
          ],
        ),
      ),
    );
  }
}

/// The logo/wordmark still used while the clip loads (and if it never plays).
class _BrandStill extends StatelessWidget {
  const _BrandStill();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        const cream = Color(0xFFFFF8EE);
        return Align(
          alignment: const Alignment(0, -0.1),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: EdgeInsets.only(left: w * 0.05),
                child: BuckmeLogo(
                  height: w * 0.38 / BrandAssets.markAspect,
                  color: cream,
                ),
              ),
              SizedBox(height: w * 0.065),
              BuckmeWordmark(
                height: w * 0.63 / BrandAssets.wordmarkAspect,
                color: cream,
              ),
            ],
          ),
        );
      },
    );
  }
}

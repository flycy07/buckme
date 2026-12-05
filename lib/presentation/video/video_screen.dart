import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/widgets/buttons.dart';

/// "Video del conto di risparmio per famiglie" (8003).
///
/// Plays the bundled MP4 (assets/video/buckme_pizza.mp4) instead of embedding
/// a player from the web: the video lives inside the app download.
class VideoScreen extends StatefulWidget {
  const VideoScreen({super.key});

  static const asset = 'assets/video/buckme_pizza.mp4';

  /// Same video online, used only if the bundled file cannot be decoded.
  static final Uri fallbackUrl =
      Uri.parse('https://www.youtube.com/watch?v=zg4Dh8iN_j8');

  @override
  State<VideoScreen> createState() => _VideoScreenState();
}

class _VideoScreenState extends State<VideoScreen> {
  late final VideoPlayerController _controller;
  bool _ready = false;
  bool _failed = false;
  bool _playing = false;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.asset(VideoScreen.asset)
      ..addListener(_onValue);
    _controller.initialize().then((_) {
      if (!mounted) return;
      setState(() => _ready = true);
      _controller.play();
    }).catchError((Object _) {
      if (mounted) setState(() => _failed = true);
    });
  }

  void _onValue() {
    final playing = _controller.value.isPlaying;
    if (playing != _playing) setState(() => _playing = playing);
  }

  void _togglePlay() {
    if (!_ready) return;
    if (_controller.value.isPlaying) {
      _controller.pause();
    } else {
      if (_controller.value.position >= _controller.value.duration) {
        _controller.seekTo(Duration.zero);
      }
      _controller.play();
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onValue);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ratio = _ready && _controller.value.aspectRatio > 0
        ? _controller.value.aspectRatio
        : 16 / 9;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.lightOverlay,
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 24, 0),
                child: Text(
                  'Video del conto di risparmio per famiglie',
                  style: AppTypography.cardTitle.copyWith(fontSize: 21),
                ),
              ),
              const SizedBox(height: 18),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: AspectRatio(
                    aspectRatio: ratio,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _togglePlay,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          if (_ready)
                            FittedBox(
                              fit: BoxFit.cover,
                              child: SizedBox(
                                width: _controller.value.size.width,
                                height: _controller.value.size.height,
                                child: VideoPlayer(_controller),
                              ),
                            )
                          else
                            const ColoredBox(color: AppColors.videoTrack),
                          if (!_playing) _PlayBadge(loading: !_ready && !_failed),
                          if (_ready)
                            Align(
                              alignment: Alignment.bottomCenter,
                              child: VideoProgressIndicator(
                                _controller,
                                allowScrubbing: true,
                                padding: const EdgeInsets.only(bottom: 8),
                                colors: const VideoProgressColors(
                                  playedColor: AppColors.videoPlayhead,
                                  bufferedColor: AppColors.cloud,
                                  backgroundColor: AppColors.videoTrack,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const Spacer(),
              if (_failed)
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                  child: TextButton(
                    onPressed: () async {
                      try {
                        await launchUrl(
                          VideoScreen.fallbackUrl,
                          mode: LaunchMode.externalApplication,
                        );
                      } catch (_) {
                        // Nothing can open the link either.
                      }
                    },
                    child: Text(
                      'Il video non si carica. Tocca qui per vederlo online.',
                      textAlign: TextAlign.center,
                      style: AppTypography.bodySecondary.copyWith(
                        fontSize: 13,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
                child: AppButton.primary(
                  label: 'OK',
                  onTap: () => Navigator.of(context).maybePop(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlayBadge extends StatelessWidget {
  const _PlayBadge({required this.loading});

  final bool loading;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.45),
          shape: BoxShape.circle,
        ),
        child: loading
            ? const Padding(
                padding: EdgeInsets.all(20),
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation(Colors.white),
                ),
              )
            : const Icon(Icons.play_arrow_rounded, size: 38, color: Colors.white),
      ),
    );
  }
}

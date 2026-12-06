import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

import '../../core/theme/app_typography.dart';

/// "Video del conto di risparmio per famiglie" (8003).
///
/// Plays the bundled MP4 (assets/video/buckme_conto.mp4) a tutto schermo: the
/// video fills the display edge to edge, with only a close button and the
/// progress bar drawn on top of it.
class VideoScreen extends StatefulWidget {
  const VideoScreen({super.key});

  static const asset = 'assets/video/buckme_conto.mp4';

  @override
  State<VideoScreen> createState() => _VideoScreenState();
}

class _VideoScreenState extends State<VideoScreen> {
  late final VideoPlayerController _controller;
  bool _ready = false;
  bool _failed = false;
  bool _playing = false;
  bool _ended = false;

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
    if (!_ready) return;
    final value = _controller.value;
    final ended = value.duration > Duration.zero &&
        value.position >= value.duration &&
        !value.isPlaying;
    if (value.isPlaying != _playing || ended != _ended) {
      setState(() {
        _playing = value.isPlaying;
        _ended = ended;
      });
    }
  }

  void _togglePlay() {
    if (!_ready) return;
    if (_controller.value.isPlaying) {
      _controller.pause();
    } else {
      if (_ended) _controller.seekTo(Duration.zero);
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
    final size = _controller.value.size;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          fit: StackFit.expand,
          children: [
            if (_ready && size.width > 0 && size.height > 0)
              FittedBox(
                fit: BoxFit.cover,
                clipBehavior: Clip.hardEdge,
                child: SizedBox(
                  width: size.width,
                  height: size.height,
                  child: VideoPlayer(_controller),
                ),
              ),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _togglePlay,
              child: const SizedBox.expand(),
            ),
            if (!_playing && !_failed)
              _PlayBadge(loading: !_ready, ended: _ended),
            if (_failed) const _Failure(),
            // Top scrim keeps the title readable over bright frames.
            IgnorePointer(
              child: Align(
                alignment: Alignment.topCenter,
                child: Container(
                  height: 140,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xB3000000), Color(0x00000000)],
                    ),
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Align(
                alignment: Alignment.topLeft,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                  child: Row(
                    children: [
                      _CloseButton(onTap: () => Navigator.of(context).maybePop()),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Video del conto di risparmio per famiglie',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.cardTitle.copyWith(
                            fontSize: 16,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (_ready)
              Align(
                alignment: Alignment.bottomCenter,
                child: SafeArea(
                  top: false,
                  child: VideoProgressIndicator(
                    _controller,
                    allowScrubbing: true,
                    padding: const EdgeInsets.only(bottom: 4),
                    colors: const VideoProgressColors(
                      playedColor: Color(0xFFE0307A),
                      bufferedColor: Colors.white38,
                      backgroundColor: Colors.white24,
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

class _CloseButton extends StatelessWidget {
  const _CloseButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.45),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: const SizedBox(
          width: 42,
          height: 42,
          child: Icon(Icons.close_rounded, size: 22, color: Colors.white),
        ),
      ),
    );
  }
}

class _PlayBadge extends StatelessWidget {
  const _PlayBadge({required this.loading, required this.ended});

  final bool loading;
  final bool ended;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Center(
        child: Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.45),
            shape: BoxShape.circle,
          ),
          child: loading
              ? const Padding(
                  padding: EdgeInsets.all(22),
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation(Colors.white),
                  ),
                )
              : Icon(
                  ended ? Icons.replay_rounded : Icons.play_arrow_rounded,
                  size: 40,
                  color: Colors.white,
                ),
        ),
      ),
    );
  }
}

class _Failure extends StatelessWidget {
  const _Failure();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Text(
          'Il video non si carica. Riprova tra un momento.',
          textAlign: TextAlign.center,
          style: AppTypography.bodySecondary.copyWith(color: Colors.white70),
        ),
      ),
    );
  }
}

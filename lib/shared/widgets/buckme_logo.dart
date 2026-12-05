import 'package:flutter/material.dart';

/// Brand images generated from the supplied `assets/buckme logo.png`
/// by `tool/build_brand_assets.py` (white on transparent, tinted at runtime).
abstract final class BrandAssets {
  static const mark = 'assets/images/logo_mark.png';
  static const wordmark = 'assets/images/logo_wordmark.png';
  static const patternTile = 'assets/images/pattern_tile.png';
  static const splashBackground = 'assets/images/splash_bg.jpg';

  /// Width / height of the trimmed images.
  static const markAspect = 688 / 802;
  static const wordmarkAspect = 1155 / 232;

  /// Pixel height of one mark inside [patternTile].
  static const patternMarkPx = 30.0;

  static Future<void> precache(BuildContext context) => Future.wait([
        for (final path in [mark, wordmark, patternTile, splashBackground])
          precacheImage(AssetImage(path), context),
      ]);
}

/// The "b" mark at any height, in any colour.
class BuckmeLogo extends StatelessWidget {
  const BuckmeLogo({super.key, required this.height, required this.color});

  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      BrandAssets.mark,
      height: height,
      width: height * BrandAssets.markAspect,
      color: color,
      colorBlendMode: BlendMode.srcIn,
      filterQuality: FilterQuality.medium,
      gaplessPlayback: true,
    );
  }
}

/// The rounded `buckme` wordmark.
class BuckmeWordmark extends StatelessWidget {
  const BuckmeWordmark({super.key, required this.height, required this.color});

  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      BrandAssets.wordmark,
      height: height,
      width: height * BrandAssets.wordmarkAspect,
      color: color,
      colorBlendMode: BlendMode.srcIn,
      filterQuality: FilterQuality.medium,
      gaplessPlayback: true,
    );
  }
}

/// Tiled pattern of small "b" marks (same layout as the splash background)
/// used behind the light pages and the balance card.
class LogoPattern extends StatelessWidget {
  const LogoPattern({super.key, required this.color, this.logoHeight = 15});

  final Color color;

  /// Rendered height of each mark, in logical pixels.
  final double logoHeight;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: DecoratedBox(
        decoration: BoxDecoration(
          image: DecorationImage(
            image: const AssetImage(BrandAssets.patternTile),
            repeat: ImageRepeat.repeat,
            alignment: Alignment.topLeft,
            scale: BrandAssets.patternMarkPx / logoHeight,
            colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
            filterQuality: FilterQuality.medium,
          ),
        ),
      ),
    );
  }
}

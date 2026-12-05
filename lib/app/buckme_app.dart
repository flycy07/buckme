import 'package:flutter/material.dart';

import '../core/routing/app_router.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';

class BuckmeApp extends StatelessWidget {
  const BuckmeApp({super.key});

  /// Width of the phone layout. The design is measured in dp for a 360 dp
  /// screen, so on a wider window (desktop browser) the app keeps those
  /// proportions and stays centred instead of being stretched.
  static const double _maxContentWidth = 480;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BuckMe',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      initialRoute: AppRoutes.splash,
      onGenerateRoute: AppRouter.onGenerateRoute,
      navigatorObservers: [appRouteObserver],
      // The layout is designed in dp for phones; very large accessibility
      // text sizes are capped so cards keep the reference proportions.
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        final data = mq.copyWith(textScaler: mq.textScaler.clamp(maxScaleFactor: 1.2));
        if (data.size.width <= _maxContentWidth) {
          return MediaQuery(data: data, child: child!);
        }
        return ColoredBox(
          color: AppColors.background,
          child: Center(
            child: SizedBox(
              width: _maxContentWidth,
              height: data.size.height,
              child: MediaQuery(
                data: data.copyWith(
                  size: Size(_maxContentWidth, data.size.height),
                  padding: EdgeInsets.zero,
                  viewPadding: EdgeInsets.zero,
                  viewInsets: EdgeInsets.zero,
                ),
                child: child!,
              ),
            ),
          ),
        );
      },
    );
  }
}

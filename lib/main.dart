import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app/app_scope.dart';
import 'app/buckme_app.dart';
import 'core/theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(AppTheme.darkOverlay);

  final dependencies = AppDependencies();
  // Start loading mock data while the splash animation runs.
  dependencies.warmUp();

  runApp(AppScope(dependencies: dependencies, child: const BuckmeApp()));
}

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:window_manager/window_manager.dart';

import 'app/app_info.dart';
import 'app/theme.dart';
import 'screens/home_page.dart';

Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();

  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    try {
      await windowManager.ensureInitialized();
      await windowManager.setMinimumSize(const Size(960, 700));
      await windowManager.setSize(const Size(1180, 860));
      await windowManager.center();
      await windowManager.setTitle(AppInfo.name);
    } catch (error) {
      debugPrint('Window setup skipped: $error');
    }
  }

  SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);

  runApp(AuroraSoundsApp(launchArgs: args));
}

class AuroraSoundsApp extends StatelessWidget {
  const AuroraSoundsApp({super.key, this.launchArgs = const []});

  final List<String> launchArgs;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppInfo.name,
      debugShowCheckedModeBanner: false,
      theme: buildAuroraTheme(),
      home: HomePage(launchArgs: launchArgs),
    );
  }
}

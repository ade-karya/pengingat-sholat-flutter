import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:my_diary/fitness_app/fitness_app_home_screen.dart';
import 'package:my_diary/fitness_app/fitness_app_theme.dart';
import 'package:my_diary/sholat/data/progress_store.dart';
import 'package:my_diary/sholat/data/settings_store.dart';
import 'package:my_diary/sholat/services/app_bootstrap.dart';
import 'package:my_diary/sholat/services/app_permissions.dart';
import 'package:my_diary/sholat/ui/md_components.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(<DeviceOrientation>[
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  await AppBootstrap.init();
  final settings = await SettingsStore.create();
  final progress = await ProgressStore.create();
  final permissions = AppPermissions();
  runApp(
    MyApp(
      settings: settings,
      progress: progress,
      permissions: permissions,
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({
    super.key,
    required this.settings,
    required this.progress,
    required this.permissions,
  });

  final SettingsStore settings;
  final ProgressStore progress;
  final AppPermissions permissions;

  @override
  Widget build(BuildContext context) {
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: !kIsWeb && Platform.isAndroid
            ? Brightness.dark
            : Brightness.light,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
    );
    return MaterialApp(
      title: 'Pengingat Sholat',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Roboto',
        scaffoldBackgroundColor: FitnessAppTheme.background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: MdColors.blue,
          primary: MdColors.blue,
          secondary: MdColors.gold,
          surface: Colors.white,
        ),
        textTheme: FitnessAppTheme.textTheme,
        dividerTheme: const DividerThemeData(color: MdColors.line),
      ),
      home: FitnessAppHomeScreen(
        settings: settings,
        progress: progress,
        permissions: permissions,
      ),
    );
  }
}

class HexColor extends Color {
  HexColor(String hexColor) : super(_getColorFromHex(hexColor));

  static int _getColorFromHex(String hexColor) {
    hexColor = hexColor.toUpperCase().replaceAll('#', '');
    if (hexColor.length == 6) {
      hexColor = 'FF$hexColor';
    }
    return int.parse(hexColor, radix: 16);
  }
}

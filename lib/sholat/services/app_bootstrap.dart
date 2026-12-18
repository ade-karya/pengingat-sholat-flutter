import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'background_service.dart';
import 'notification_service.dart';
import 'widget_service.dart';

/// Inisialisasi lintas layar: basis data zona waktu, notifikasi, tugas latar,
/// dan widget. Semua langkah platform aman gagal (mis. di unit test).
class AppBootstrap {
  AppBootstrap._();

  static bool _coreReady = false;

  static Future<void> initCore() async {
    if (_coreReady) return;
    tzdata.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (_) {
      // Biarkan tz.local bawaan; perhitungan shalat memakai zona dari store.
    }
    _coreReady = true;
  }

  static Future<void> init() async {
    await initCore();
    await NotificationService.init();
    await WidgetService.init();
    await BackgroundService.init();
  }
}

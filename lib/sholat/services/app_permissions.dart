import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

import 'location_service.dart';
import 'notification_service.dart';

/// Status izin yang dibutuhkan layar (lokasi, lokasi latar, notifikasi,
/// exact alarm) plus permintaan izinnya. Padanan logika izin MainActivity.
class AppPermissions extends ChangeNotifier {
  bool locationGranted = false;
  bool backgroundLocationGranted = false;
  bool exactAlarms = true;
  bool notificationsGranted = true;

  Future<void> refresh() async {
    locationGranted = await LocationService.hasPermission();
    backgroundLocationGranted = await LocationService.hasBackgroundPermission();
    exactAlarms = await NotificationService.canScheduleExact();
    try {
      notificationsGranted = await Permission.notification.isGranted;
    } catch (_) {
      notificationsGranted = true;
    }
    notifyListeners();
  }

  /// Minta izin lokasi (foreground). Mengembalikan pesan bila ditolak.
  Future<String?> requestLocation() async {
    try {
      final status = await Permission.locationWhenInUse.request();
      await refresh();
      if (!status.isGranted) {
        return 'Izin lokasi ditolak. Pilih kota secara manual di Pengaturan.';
      }
      return null;
    } catch (_) {
      return 'Izin lokasi tidak tersedia di perangkat ini.';
    }
  }

  /// Minta izin “selalu” untuk deteksi masjid pada jam shalat.
  Future<String> requestMosqueLocation() async {
    if (backgroundLocationGranted) {
      return 'Izin lokasi sudah lengkap. Deteksi masjid aktif pada rentang waktu shalat wajib.';
    }
    if (!locationGranted) {
      final message = await requestLocation();
      if (message != null) return message;
    }
    try {
      final status = await Permission.locationAlways.request();
      await refresh();
      if (status.isGranted) {
        return 'Izin “selalu” diberikan. Deteksi masjid akan membaca lokasi pada rentang waktu shalat wajib hingga Ba’diyah selesai.';
      }
      return 'Izin “selalu” belum diberikan. Deteksi masjid hanya berjalan bila aplikasi sedang dibuka; izinkan “Selalu” agar berjalan pada jam shalat.';
    } catch (_) {
      return 'Izin lokasi latar belakang belum diberikan.';
    }
  }

  Future<void> requestNotifications() async {
    try {
      await Permission.notification.request();
    } catch (_) {
      await NotificationService.requestPermissions();
    }
    await refresh();
  }

  Future<void> requestExactAlarms() async {
    await NotificationService.requestExactAlarmPermission();
    await refresh();
  }
}

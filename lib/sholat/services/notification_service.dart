import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../data/schedule.dart';
import '../data/settings_store.dart';

/// Pengingat waktu shalat & sunnah lewat notifikasi lokal.
///
/// Pengganti AlarmScheduler/PrayerReceiver versi Kotlin: alarm dijadwalkan
/// ulang 7 hari ke depan setiap aplikasi dibuka / pengaturan berubah / tugas
/// latar berjalan, memakai channel `waktu_sholat` yang menghormati toggle
/// suara & getar pengguna.
class NotificationService {
  NotificationService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const String channelId = 'waktu_sholat';
  static const String channelName = 'Waktu Sholat & Sunnah';
  static const String channelDescription =
      'Pengingat masuk waktu shalat wajib dan sunnah';

  static bool _initialized = false;
  static void Function(String? payload)? _onTap;

  static bool get isInitialized => _initialized;

  static Future<void> init({
    void Function(String? payload)? onTap,
  }) async {
    _onTap = onTap;
    if (_initialized) return;
    try {
      const android = AndroidInitializationSettings('ic_stat_prayer');
      const darwin = DarwinInitializationSettings();
      await _plugin.initialize(
        settings: const InitializationSettings(android: android, iOS: darwin),
        onDidReceiveNotificationResponse: (response) =>
            _onTap?.call(response.payload),
      );
      _initialized = true;
    } catch (error) {
      _initialized = false;
      debugPrint('NotificationService tidak tersedia: $error');
    }
  }

  static AndroidFlutterLocalNotificationsPlugin? _android() {
    try {
      return _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
    } catch (_) {
      return null;
    }
  }

  /// Buat ulang channel bila toggle suara/getar berubah (Android menahan
  /// pengaturan channel setelah dibuat).
  static Future<void> configureChannel({
    required bool sound,
    required bool vibrate,
  }) async {
    final android = _android();
    if (android == null) return;
    try {
      final channels = await android.getNotificationChannels() ?? const [];
      AndroidNotificationChannel? existing;
      for (final channel in channels) {
        if (channel.id == channelId) existing = channel;
      }
      if (existing != null &&
          (existing.playSound != sound || existing.enableVibration != vibrate)) {
        await android.deleteNotificationChannel(channelId: channelId);
        existing = null;
      }
      if (existing == null) {
        await android.createNotificationChannel(
          AndroidNotificationChannel(
            channelId,
            channelName,
            description: channelDescription,
            importance: Importance.max,
            playSound: sound,
            enableVibration: vibrate,
          ),
        );
      }
    } catch (error) {
      debugPrint('configureChannel gagal: $error');
    }
  }

  static Future<void> requestPermissions() async {
    try {
      await _android()?.requestNotificationsPermission();
    } catch (_) {}
    try {
      await _plugin
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(alert: true, badge: true, sound: true);
    } catch (_) {}
  }

  static Future<bool> canScheduleExact() async {
    final android = _android();
    if (android == null) return true;
    try {
      return await android.canScheduleExactNotifications() ?? true;
    } catch (_) {
      return true;
    }
  }

  static Future<void> requestExactAlarmPermission() async {
    try {
      await _android()?.requestExactAlarmsPermission();
    } catch (_) {}
  }

  static NotificationDetails _details({
    required bool sound,
    required bool vibrate,
    String? bigText,
  }) =>
      NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          channelName,
          channelDescription: channelDescription,
          icon: 'ic_stat_prayer',
          importance: Importance.max,
          priority: Priority.high,
          category: AndroidNotificationCategory.alarm,
          visibility: NotificationVisibility.public,
          playSound: sound,
          enableVibration: vibrate,
          styleInformation:
              bigText == null ? null : BigTextStyleInformation(bigText),
        ),
        iOS: const DarwinNotificationDetails(),
      );

  /// Batalkan alarm lama (semua kemungkinan pengingat) lalu jadwalkan ulang
  /// sesuai pengaturan terkini untuk [daysAhead] hari.
  static Future<int> scheduleAll(
    SettingsStore store, {
    int daysAhead = 7,
  }) async {
    if (!_initialized) return 0;
    await configureChannel(
      sound: store.soundEnabled,
      vibrate: store.vibrateEnabled,
    );
    final now = DateTime.now().millisecondsSinceEpoch;
    final zone = store.timeZone;
    final all = <Reminder>[];

    // Batalkan semua alarm terjadwal lebih dulu agar sisa pengaturan lama
    // (mis. ikhtiyat berubah) tidak ikut berbunyi.
    try {
      await _plugin.cancelAllPendingNotifications();
    } catch (_) {}

    for (var d = 0; d <= daysAhead; d++) {
      final day = now + d * 86400000;
      for (final reminder in ScheduleBuilder.buildForDay(store, day)) {
        if (reminder.triggerMillis > now + 5000) all.add(reminder);
      }
    }
    all.sort((a, b) => a.triggerMillis.compareTo(b.triggerMillis));

    // iOS membatasi jumlah notifikasi terjadwal; ambil yang paling dekat.
    final selected =
        !kIsWeb && Platform.isIOS && all.length > 60 ? all.take(60) : all;

    final exact = await canScheduleExact();
    var scheduled = 0;
    for (final reminder in selected) {
      final details = _details(
        sound: store.soundEnabled,
        vibrate: store.vibrateEnabled,
        bigText:
            '${reminder.body}\n\n${reminder.note}'.trim(),
      );
      final when = tz.TZDateTime.fromMillisecondsSinceEpoch(
        zone,
        reminder.triggerMillis,
      );
      try {
        await _plugin.zonedSchedule(
          id: reminder.requestCode,
          title: reminder.title,
          body: reminder.body,
          scheduledDate: when,
          notificationDetails: details,
          androidScheduleMode: exact
              ? AndroidScheduleMode.exactAllowWhileIdle
              : AndroidScheduleMode.inexactAllowWhileIdle,
          payload: reminder.id,
        );
        scheduled++;
      } catch (_) {
        try {
          await _plugin.zonedSchedule(
            id: reminder.requestCode,
            title: reminder.title,
            body: reminder.body,
            scheduledDate: when,
            notificationDetails: details,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            payload: reminder.id,
          );
          scheduled++;
        } catch (_) {}
      }
    }
    return scheduled;
  }

  /// Notifikasi hening: kabar “terdeteksi di masjid +XP”.
  static Future<void> showMosqueDetected({
    required String prayerLabel,
    required String mosqueName,
    required int xpGained,
  }) async {
    if (!_initialized) return;
    final body = xpGained > 0
        ? '$prayerLabel tercatat di $mosqueName • +$xpGained XP'
        : '$prayerLabel tercatat di $mosqueName';
    try {
      await _plugin.show(
        id: mosqueName.hashCode & 0x7FFFFFFF,
        title: 'Terdeteksi di masjid',
        body: body,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            channelName,
            channelDescription: channelDescription,
            icon: 'ic_stat_prayer',
            importance: Importance.high,
            priority: Priority.defaultPriority,
            category: AndroidNotificationCategory.status,
            visibility: NotificationVisibility.private,
            silent: true,
            styleInformation: BigTextStyleInformation(body),
          ),
          iOS: const DarwinNotificationDetails(),
        ),
      );
    } catch (_) {}
  }

  static Future<void> cancelAll() async {
    try {
      await _plugin.cancelAll();
    } catch (_) {}
  }
}

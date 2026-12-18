import 'package:home_widget/home_widget.dart';
import 'package:timezone/timezone.dart' as tz;

import '../core/formatters.dart';
import '../core/next_prayer.dart';
import '../data/settings_store.dart';

/// Menyegarkan widget layar utama Android/iOS dengan waktu shalat berikutnya.
///
/// Nilai disimpan lewat `home_widget` lalu dibaca oleh `PrayerWidgetProvider`
/// native (RemoteViews dari layout `widget_prayer.xml`).
class WidgetService {
  WidgetService._();

  static const String androidName = 'PrayerWidgetProvider';
  static const String qualifiedAndroidName =
      'com.example.my_diary.PrayerWidgetProvider';
  static const String appGroupId = 'group.com.example.my_diary';

  static Future<void> init() async {
    try {
      await HomeWidget.setAppGroupId(appGroupId);
    } catch (_) {}
  }

  static Future<void> update(SettingsStore store) async {
    try {
      final now = DateTime.now().millisecondsSinceEpoch;
      final zone = store.timeZone;
      final today = store.prayerTimesFor(now);
      final tomorrow = store.prayerTimesFor(now + 86400000);
      final isFriday =
          tz.TZDateTime.fromMillisecondsSinceEpoch(zone, now).weekday ==
              DateTime.friday;
      final next = nextPrayerInfo(
        today: today,
        tomorrow: tomorrow,
        now: now,
        isFriday: isFriday,
      );
      await HomeWidget.saveWidgetData<String>('next_name', next.label);
      await HomeWidget.saveWidgetData<String>(
        'next_time',
        '${Formatters.time(next.at, zone)} • ${Formatters.dateMedium(next.at, zone)}',
      );
      await HomeWidget.saveWidgetData<String>('countdown', next.countdown);
      await HomeWidget.saveWidgetData<int>('today_fajr', today.fajr);
      await HomeWidget.saveWidgetData<int>('today_dhuhr', today.dhuhr);
      await HomeWidget.saveWidgetData<int>('today_asr', today.asr);
      await HomeWidget.saveWidgetData<int>('today_maghrib', today.maghrib);
      await HomeWidget.saveWidgetData<int>('today_isha', today.isha);
      await HomeWidget.saveWidgetData<int>('tomorrow_fajr', tomorrow.fajr);
      await HomeWidget.saveWidgetData<bool>('is_friday', isFriday);
      await HomeWidget.saveWidgetData<String>('tz_id', zone.name);
      await HomeWidget.updateWidget(
        androidName: androidName,
        qualifiedAndroidName: qualifiedAndroidName,
      );

      // Segarkan widget tepat pada tiap waktu shalat berikutnya (bila alarm
      // widget diizinkan); provider menghitung sendiri dari jadwal tersimpan.
      final updates = <DateTime>[];
      for (final at in <int>[
        today.fajr,
        today.dhuhr,
        today.asr,
        today.maghrib,
        today.isha,
        tomorrow.fajr,
        tomorrow.dhuhr,
        tomorrow.asr,
        tomorrow.maghrib,
        tomorrow.isha,
      ]) {
        if (at > now) updates.add(DateTime.fromMillisecondsSinceEpoch(at));
      }
      if (updates.isNotEmpty) {
        await HomeWidget.scheduleWidgetUpdates(
          updates,
          androidName: androidName,
          qualifiedAndroidName: qualifiedAndroidName,
        );
      }
    } catch (_) {
      // Widget tidak tersedia (mis. di unit test / desktop).
    }
  }
}

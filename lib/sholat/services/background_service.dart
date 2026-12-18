import 'package:flutter/widgets.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:workmanager/workmanager.dart';

import '../data/prayer_models.dart';
import '../data/progress_store.dart';
import '../data/schedule.dart';
import '../data/settings_store.dart';
import 'app_bootstrap.dart';
import 'mosque_check_service.dart';
import 'notification_service.dart';
import 'widget_service.dart';

const String rescheduleTask = 'sholat_reschedule';
const String mosqueCheckTask = 'mosque_check';

/// Titik masuk tugas latar (harus top-level + vm:entry-point).
@pragma('vm:entry-point')
void sholatCallbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    WidgetsFlutterBinding.ensureInitialized();
    try {
      await AppBootstrap.initCore();
      final store = await SettingsStore.create();
      if (task == rescheduleTask) {
        await NotificationService.init();
        await NotificationService.scheduleAll(store);
        await WidgetService.update(store);
        await BackgroundService.scheduleMosqueChecksForUpcoming(store);
        return true;
      }
      if (task == mosqueCheckTask) {
        final progress = await ProgressStore.create();
        final kindName = inputData?['kind']?.toString();
        final kind = PrayerKind.values
            .where((candidate) => candidate.name == kindName)
            .firstOrNull;
        final dayStart = (inputData?['dayStart'] as num?)?.toInt() ?? 0;
        if (kind == null || dayStart <= 0) return false;
        final result = await MosqueCheckService.checkAtPrayer(
          store: store,
          progress: progress,
          kind: kind,
          dayStart: dayStart,
        );
        if (result.atMosque && result.xpGained > 0) {
          await NotificationService.init();
          final mosque = result.mosque;
          if (mosque != null) {
            await NotificationService.showMosqueDetected(
              prayerLabel: kind.label,
              mosqueName: mosque.name,
              xpGained: result.xpGained,
            );
          }
        }
        return true;
      }
      return true;
    } catch (_) {
      return false;
    }
  });
}

/// Tugas latar: menyusun ulang alarm 7 hari ke depan secara berkala (rolling)
/// dan menjadwalkan pemeriksaan deteksi masjid pada rentang waktu shalat.
class BackgroundService {
  BackgroundService._();

  static Future<void> init() async {
    try {
      await Workmanager().initialize(sholatCallbackDispatcher);
      await Workmanager().registerPeriodicTask(
        'sholat_periodic',
        rescheduleTask,
        frequency: const Duration(hours: 1),
        existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
        constraints: Constraints(networkType: NetworkType.notRequired),
      );
    } catch (_) {
      // Workmanager tidak tersedia (mis. di unit test / desktop).
    }
  }

  /// Jadwalkan pemeriksaan masjid pada offset adzan → Ba'diyah selesai.
  static Future<void> scheduleMosqueChecks({
    required SettingsStore store,
    required PrayerKind kind,
    required int dayStart,
    required int triggerMillis,
  }) async {
    if (!store.mosqueCheckEnabled) return;
    final isFriday = tz.TZDateTime.fromMillisecondsSinceEpoch(
          store.timeZone,
          dayStart,
        ).weekday ==
        DateTime.friday;
    final now = DateTime.now().millisecondsSinceEpoch;
    for (final offset in MosqueCheck.checkOffsetsMinutes(kind, isFriday)) {
      final at = triggerMillis + offset * 60000;
      if (at <= now) continue;
      try {
        await Workmanager().registerOneOffTask(
          'mosque_${kind.name}_${dayStart}_$offset',
          mosqueCheckTask,
          inputData: <String, dynamic>{
            'kind': kind.name,
            'dayStart': dayStart,
            'offset': offset,
          },
          initialDelay: Duration(milliseconds: at - now),
          existingWorkPolicy: ExistingWorkPolicy.replace,
          constraints: Constraints(networkType: NetworkType.connected),
          tag: 'mosque_checks',
        );
      } catch (_) {}
    }
  }

  /// Pemeriksaan untuk hari ini dan besok (rolling bersama alarm).
  static Future<void> scheduleMosqueChecksForUpcoming(SettingsStore store) async {
    if (!store.mosqueCheckEnabled) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    for (var d = 0; d <= 1; d++) {
      final dayStart =
          ScheduleBuilder.dayStartMillis(now + d * 86400000, store);
      final reminders = ScheduleBuilder.buildForDay(store, dayStart)
          .where((reminder) => reminder.kind == ReminderKind.wajib);
      for (final reminder in reminders) {
        final kind = MosqueCheck.prayerKindFromReminderId(reminder.id);
        if (kind == null) continue;
        await scheduleMosqueChecks(
          store: store,
          kind: kind,
          dayStart: dayStart,
          triggerMillis: reminder.triggerMillis,
        );
      }
    }
  }

  /// Batalkan semua pemeriksaan masjid yang terjadwal (saat sakelar dimatikan).
  static Future<void> cancelMosqueChecks() async {
    try {
      await Workmanager().cancelByTag('mosque_checks');
    } catch (_) {}
  }
}

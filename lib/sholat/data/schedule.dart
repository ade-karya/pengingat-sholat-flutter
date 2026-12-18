import 'package:timezone/timezone.dart' as tz;

import 'islamic_calendar.dart';
import 'prayer_calculator.dart';
import 'prayer_models.dart';
import 'settings_store.dart';
import 'sunnah_data.dart';

enum ReminderKind { wajib, sunnah, preWajib }

/// Waktu pengingat shalat rawatib qabliyah.
///
/// Qabliyah (rawatib sebelum) baru masuk waktunya setelah waktu shalat
/// wajibnya tiba, yaitu setelah adzan dan sebelum shalat fardhu. Karena itu
/// pengingat dijadwalkan beberapa menit SETELAH masuk waktu wajib. Jeda
/// Maghrib dibuat lebih singkat karena jendela adzan–iqamah memang pendek.
class QabliyahTiming {
  QabliyahTiming._();

  static const int defaultMinutesAfter = 5;
  static const int maghribMinutesAfter = 2;

  static int triggerMillis(int prayerAt, PrayerKind kind) {
    final minutes =
        kind == PrayerKind.maghrib ? maghribMinutesAfter : defaultMinutesAfter;
    return prayerAt + minutes * 60000;
  }
}

/// Waktu pengingat Tahajjud.
///
/// Pilihan pengguna disimpan sebagai selisih menit dari **awal sepertiga
/// malam terakhir** yang dihitung ulang setiap malam dari Maghrib→Subuh
/// lokasi.
class TahajjudTiming {
  TahajjudTiming._();

  /// Pilihan yang ditampilkan di UI: awal sepertiga, lalu tiap 30 menit.
  static const List<int> offsetOptionsMinutes = <int>[0, 30, 60, 90];

  /// Jangan sampai alarm menabrak waktu Subuh; sisakan jeda 10 menit.
  static const int beforeFajrGuardMinutes = 10;

  static int? triggerMillis(int lastThirdStart, int fajr, int offsetMinutes) {
    final at = lastThirdStart + (offsetMinutes < 0 ? 0 : offsetMinutes) * 60000;
    return at <= fajr - beforeFajrGuardMinutes * 60000 ? at : null;
  }
}

class Reminder {
  const Reminder({
    required this.id,
    required this.title,
    required this.body,
    required this.triggerMillis,
    required this.kind,
    required this.note,
  });

  final String id;
  final String title;
  final String body;
  final int triggerMillis;
  final ReminderKind kind;

  /// Untuk notifikasi: teks dalil singkat / keutamaan.
  final String note;

  /// Request code deterministik agar alarm lama bisa dibatalkan saat
  /// pengaturan berubah.
  int get requestCode {
    final hash = _javaStringHash('$id|$triggerMillis');
    final absolute = hash.abs();
    return absolute % 1000000000;
  }

  /// Hash String ala Java/Kotlin (31×h + kode unit, aritmetika 32-bit) agar
  /// request code identik dengan versi Kotlin.
  static int _javaStringHash(String value) {
    var hash = 0;
    for (final unit in value.codeUnits) {
      hash = (31 * hash + unit) & 0xFFFFFFFF;
    }
    return hash >= 0x80000000 ? hash - 0x100000000 : hash;
  }
}

/// Membangun daftar pengingat untuk satu tanggal (menurut zona waktu lokasi).
class ScheduleBuilder {
  ScheduleBuilder._();

  static int dayStartMillis(int millis, SettingsStore store) {
    final zone = store.timeZone;
    final at = tz.TZDateTime.fromMillisecondsSinceEpoch(zone, millis);
    return tz.TZDateTime(zone, at.year, at.month, at.day)
        .millisecondsSinceEpoch;
  }

  static bool isFriday(int dayStart, SettingsStore store) =>
      tz.TZDateTime.fromMillisecondsSinceEpoch(store.timeZone, dayStart)
          .weekday ==
      DateTime.friday;

  /// [forceIncludeAll] dipakai scheduler untuk membatalkan semua alarm yang
  /// mungkin pernah dijadwalkan, apa pun toggle saat ini.
  static List<Reminder> buildForDay(
    SettingsStore store,
    int dayMillis, {
    bool forceIncludeAll = false,
  }) {
    final zone = store.timeZone;
    final start = dayStartMillis(dayMillis, store);
    final local = tz.TZDateTime.fromMillisecondsSinceEpoch(zone, start);
    final isFriday = local.weekday == DateTime.friday;
    final times = store.prayerTimesFor(start);
    // Tarawih dikerjakan setelah Isya, yaitu pada tanggal Islam yang dimulai
    // sejak Maghrib tanggal Masehi ini.
    final isRamadan = IslamicCalendar.isRamadanOnNightOf(start, zone);
    final out = <Reminder>[];

    bool wajibEnabled(PrayerKind kind) =>
        forceIncludeAll || store.isWajibEnabled(kind);
    bool sunnahEnabled(String id) => forceIncludeAll || store.isSunnahEnabled(id);
    final dayKey = (start ~/ 86400000).toString();

    void add(
      String id,
      String title,
      String body,
      int at,
      ReminderKind kind,
      String note,
    ) {
      out.add(
        Reminder(
          id: '${id}_$dayKey',
          title: title,
          body: body,
          triggerMillis: at,
          kind: kind,
          note: note,
        ),
      );
    }

    // ---------- Wajib ----------
    final wajibNotes = <PrayerKind, String>{
      PrayerKind.fajr:
          "QS. An-Nisa' [4]: 103 — shalat ditentukan waktunya. 2 rakaat.",
      PrayerKind.dhuhr: isFriday
          ? "QS. An-Nisa' [4]: 103 — Jumat 2 rakaat menggantikan Dzuhur."
          : "QS. An-Nisa' [4]: 103 — 4 rakaat.",
      PrayerKind.asr:
          'QS. Al-Baqarah [2]: 238 — peliharalah shalat wustha. 4 rakaat.',
      PrayerKind.maghrib: 'QS. Hud [11]: 114 — permulaan malam. 3 rakaat.',
      PrayerKind.isha: "QS. Al-Isra' [17]: 78 — hingga gelap malam. 4 rakaat.",
    };
    final wajibList = <(PrayerKind, int)>[
      (PrayerKind.fajr, times.fajr),
      (PrayerKind.dhuhr, times.dhuhr),
      (PrayerKind.asr, times.asr),
      (PrayerKind.maghrib, times.maghrib),
      (PrayerKind.isha, times.isha),
    ];
    for (final (kind, at) in wajibList) {
      if (!wajibEnabled(kind)) continue;
      final title = kind == PrayerKind.dhuhr && isFriday
          ? 'Waktu Shalat Jumat'
          : 'Waktu Shalat ${kind.label}';
      final body = kind == PrayerKind.dhuhr && isFriday
          ? '2 rakaat wajib — dengarkan khutbah dengan khusyuk.'
          : '${kind.rakaat} rakaat wajib.';
      add('wajib_${kind.name}', title, body, at, ReminderKind.wajib,
          wajibNotes[kind] ?? '');
      if (!forceIncludeAll && store.preReminderMinutes > 0) {
        add(
          'pre_${kind.name}',
          'Persiapan Shalat ${kind == PrayerKind.dhuhr && isFriday ? 'Jumat' : kind.label}',
          '±${store.preReminderMinutes} menit lagi masuk waktu shalat.',
          at - store.preReminderMinutes * 60000,
          ReminderKind.preWajib,
          'Bersiaplah — berwudhu dan menuju tempat shalat.',
        );
      }
    }

    // ---------- Sunnah Rawatib ----------
    void sunnah(SunnahInfo info, int at, {PrayerKind? afterPrayer}) {
      final body = afterPrayer == null
          ? '${info.rakaatText} • ${info.hukum}'
          : '${info.rakaatText} • ${info.hukum} • Setelah masuk waktu ${afterPrayer.label}, sebelum shalat fardhu.';
      add('sunnah_${info.id}', info.title, body, at, ReminderKind.sunnah,
          info.dalilTitle);
    }

    if (sunnahEnabled('qabliyah_subuh')) {
      sunnah(
        SunnahInfo.qabliyahSubuh,
        QabliyahTiming.triggerMillis(times.fajr, PrayerKind.fajr),
        afterPrayer: PrayerKind.fajr,
      );
    }
    if (!isFriday) {
      if (sunnahEnabled('qabliyah_dhuhr')) {
        sunnah(
          SunnahInfo.qabliyahDhuhr,
          QabliyahTiming.triggerMillis(times.dhuhr, PrayerKind.dhuhr),
          afterPrayer: PrayerKind.dhuhr,
        );
      }
      if (sunnahEnabled('badiyah_dhuhr')) {
        sunnah(SunnahInfo.baDiyahDhuhr, times.dhuhr + 5 * 60000);
      }
    } else {
      if (sunnahEnabled('badiyah_jumat')) {
        sunnah(SunnahInfo.baDiyahJumat, times.dhuhr + 5 * 60000);
      }
    }
    if (sunnahEnabled('qabliyah_ashar')) {
      sunnah(
        SunnahInfo.qabliyahAshar,
        QabliyahTiming.triggerMillis(times.asr, PrayerKind.asr),
        afterPrayer: PrayerKind.asr,
      );
    }
    if (sunnahEnabled('qabliyah_maghrib')) {
      sunnah(
        SunnahInfo.qabliyahMaghrib,
        QabliyahTiming.triggerMillis(times.maghrib, PrayerKind.maghrib),
        afterPrayer: PrayerKind.maghrib,
      );
    }
    if (sunnahEnabled('badiyah_maghrib')) {
      sunnah(SunnahInfo.baDiyahMaghrib, times.maghrib + 5 * 60000);
    }
    if (sunnahEnabled('badiyah_isya')) {
      sunnah(SunnahInfo.baDiyahIsya, times.isha + 5 * 60000);
    }

    // ---------- Dhuha ----------
    if (sunnahEnabled('dhuha')) {
      sunnah(SunnahInfo.dhuha, times.sunrise + 20 * 60000);
    }

    // ---------- Witir (setelah Isya) ----------
    if (sunnahEnabled('witir')) {
      sunnah(SunnahInfo.witir, times.isha + 60 * 60000);
    }

    // ---------- Tarawih (Ramadhan) ----------
    if (isRamadan && sunnahEnabled('tarawih')) {
      sunnah(SunnahInfo.tarawih, times.isha + 15 * 60000);
    }

    // ---------- Tahajjud ----------
    if (sunnahEnabled('tahajjud')) {
      final lastThirdStart = lastThirdStartFor(store, start);
      final at = TahajjudTiming.triggerMillis(
        lastThirdStart,
        times.fajr,
        store.tahajjudOffsetMinutes,
      );
      if (at != null) sunnah(SunnahInfo.tahajjud, at);
    }

    out.sort((a, b) => a.triggerMillis.compareTo(b.triggerMillis));
    return out;
  }

  /// Mulai sepertiga malam terakhir untuk malam yang berakhir pada Subuh di
  /// tanggal [dayMillis].
  static int lastThirdStartFor(SettingsStore store, int dayMillis) {
    final start = dayStartMillis(dayMillis, store);
    final yesterday = store.prayerTimesFor(start - 86400000);
    final today = store.prayerTimesFor(start);
    return PrayerCalculator.lastThirdOfNightStart(yesterday, today.fajr);
  }

  static Reminder? nextReminder(List<Reminder> reminders, int now) {
    for (final reminder in reminders) {
      if (reminder.triggerMillis > now) return reminder;
    }
    return null;
  }
}

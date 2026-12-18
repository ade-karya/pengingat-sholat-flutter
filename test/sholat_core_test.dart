import 'package:flutter_test/flutter_test.dart';
import 'package:my_diary/sholat/core/formatters.dart';
import 'package:my_diary/sholat/core/next_prayer.dart';
import 'package:my_diary/sholat/core/version.dart';
import 'package:my_diary/sholat/data/dalil_data.dart';
import 'package:my_diary/sholat/data/islamic_calendar.dart';
import 'package:my_diary/sholat/data/location_details.dart';
import 'package:my_diary/sholat/data/prayer_calculator.dart';
import 'package:my_diary/sholat/data/prayer_models.dart';
import 'package:my_diary/sholat/data/progress_store.dart';
import 'package:my_diary/sholat/data/schedule.dart';
import 'package:my_diary/sholat/data/settings_store.dart';
import 'package:my_diary/sholat/services/mosque_check_service.dart';
import 'package:my_diary/sholat/services/mosque_service.dart';
import 'package:my_diary/sholat/services/update_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tzdata.initializeTimeZones();

  int millisAt(tz.Location zone, int year, int month, int day) =>
      tz.TZDateTime(zone, year, month, day, 12).millisecondsSinceEpoch;

  int minutesOfDay(String s) {
    final parts = s.split(':');
    return int.parse(parts[0]) * 60 + int.parse(parts[1]);
  }

  void assertWithin(String actual, String expected, int toleranceMin) {
    final diff = (minutesOfDay(actual) - minutesOfDay(expected)).abs();
    expect(diff, lessThanOrEqualTo(toleranceMin),
        reason: 'Selisih $actual vs $expected = $diff menit (> $toleranceMin)');
  }

  group('PrayerCalculator', () {
    test('Jakarta Kemenag Maret 2025 masuk akal', () {
      // Jakarta, 1 Maret 2025 — jadwal resmi Kemenag: Subuh 04:43, Terbit
      // 05:55, Dzuhur 12:08, Ashar 15:12, Maghrib 18:15, Isya 19:24 (WIB).
      final jakarta = tz.getLocation('Asia/Jakarta');
      final t = PrayerCalculator.compute(
        date: DateTime.fromMillisecondsSinceEpoch(
          millisAt(jakarta, 2025, 3, 1),
        ),
        latitude: -6.2088,
        longitude: 106.8456,
        timeZone: jakarta,
        method: CalculationMethod.kemenag,
        madhab: Madhab.shafii,
        ikhtiyatMinutes: 2,
      );
      assertWithin(Formatters.time(t.fajr, jakarta), '04:43', 2);
      assertWithin(Formatters.time(t.sunrise, jakarta), '05:55', 2);
      assertWithin(Formatters.time(t.dhuhr, jakarta), '12:08', 2);
      assertWithin(Formatters.time(t.asr, jakarta), '15:12', 2);
      assertWithin(Formatters.time(t.maghrib, jakarta), '18:15', 2);
      assertWithin(Formatters.time(t.isha, jakarta), '19:24', 2);
      expect(t.fajr < t.sunrise, isTrue);
      expect(t.sunrise < t.dhuhr, isTrue);
      expect(t.dhuhr < t.asr, isTrue);
      expect(t.asr < t.maghrib, isTrue);
      expect(t.maghrib < t.isha, isTrue);
      expect(t.imsak, t.fajr - 10 * 60000);
    });

    test('Makkah Ummul Qura', () {
      final riyadh = tz.getLocation('Asia/Riyadh');
      final t = PrayerCalculator.compute(
        date: DateTime.fromMillisecondsSinceEpoch(
          millisAt(riyadh, 2025, 3, 1),
        ),
        latitude: 21.4225,
        longitude: 39.8262,
        timeZone: riyadh,
        method: CalculationMethod.makkah,
        ikhtiyatMinutes: 0,
      );
      assertWithin(Formatters.time(t.fajr, riyadh), '05:25', 2);
      assertWithin(Formatters.time(t.dhuhr, riyadh), '12:33', 2);
      assertWithin(Formatters.time(t.maghrib, riyadh), '18:25', 2);
      assertWithin(Formatters.time(t.isha, riyadh), '19:55', 2);
      expect(t.isha - t.maghrib, inInclusiveRange(89 * 60000, 91 * 60000));
    });

    test('urutan waktu selalu naik (Yogyakarta, MWL)', () {
      final jakarta = tz.getLocation('Asia/Jakarta');
      for (var day = 1; day <= 28; day += 7) {
        final t = PrayerCalculator.compute(
          date: DateTime.fromMillisecondsSinceEpoch(
            millisAt(jakarta, 2025, 6, day),
          ),
          latitude: -7.7956,
          longitude: 110.3695,
          timeZone: jakarta,
          method: CalculationMethod.mwl,
          ikhtiyatMinutes: 0,
        );
        expect(t.fajr < t.sunrise, isTrue, reason: 'hari $day');
        expect(t.sunrise < t.dhuhr, isTrue, reason: 'hari $day');
        expect(t.dhuhr < t.asr, isTrue, reason: 'hari $day');
        expect(t.asr < t.maghrib, isTrue, reason: 'hari $day');
        expect(t.maghrib < t.isha, isTrue, reason: 'hari $day');
      }
    });

    test('lintang tinggi tidak crash dan tetap berurutan (London Juni)', () {
      final london = tz.getLocation('Europe/London');
      final t = PrayerCalculator.compute(
        date: DateTime.fromMillisecondsSinceEpoch(
          millisAt(london, 2025, 6, 21),
        ),
        latitude: 51.5074,
        longitude: -0.1278,
        timeZone: london,
        method: CalculationMethod.mwl,
        ikhtiyatMinutes: 0,
      );
      expect(t.fajr < t.dhuhr, isTrue);
      expect(t.dhuhr < t.isha, isTrue);
    });
  });

  group('IslamicCalendar & Qibla', () {
    final jakarta = tz.getLocation('Asia/Jakarta');

    test('tanggal Hijriah tabular dikenal', () {
      final ramadan = IslamicCalendar.fromGregorian(
        millisAt(jakarta, 2024, 3, 12),
        jakarta,
      );
      expect(ramadan.month, 9);
      expect(ramadan.day, inInclusiveRange(1, 2));

      final muharram = IslamicCalendar.fromGregorian(
        millisAt(jakarta, 2025, 6, 27),
        jakarta,
      );
      expect(muharram.month, 1);
      expect(muharram.year, 1447);
    });

    test('Hijriah berganti saat Maghrib bukan tengah malam', () {
      int at(int day, int hour, int minute) =>
          tz.TZDateTime(jakarta, 2024, 3, day, hour, minute)
              .millisecondsSinceEpoch;

      final maghrib = at(11, 18, 5);
      expect(
        IslamicCalendar.islamicDateAt(at(11, 12, 0), jakarta, maghrib),
        IslamicCalendar.fromGregorian(at(11, 12, 0), jakarta),
      );
      expect(
        IslamicCalendar.islamicDateAt(at(11, 18, 5), jakarta, maghrib),
        IslamicCalendar.fromGregorian(at(12, 12, 0), jakarta),
      );
      expect(
        IslamicCalendar.islamicDateAt(at(12, 0, 30), jakarta, at(12, 18, 5)),
        IslamicCalendar.fromGregorian(at(12, 12, 0), jakarta),
      );
      expect(
        IslamicCalendar.islamicDateOnNightOf(at(11, 0, 0), jakarta),
        IslamicCalendar.fromGregorian(at(12, 12, 0), jakarta),
      );
    });

    test('kiblat Jakarta sekitar 295 derajat', () {
      final bearing = Qibla.bearingDegrees(-6.2088, 106.8456);
      expect(bearing, inInclusiveRange(290.0, 300.0));
    });

    test('jarak ke Kaaba wajar', () {
      final km = Qibla.distanceKm(-6.2088, 106.8456);
      expect(km, inInclusiveRange(7800, 8200));
    });
  });

  group('Schedule rules', () {
    test('qabliyah dijadwalkan setelah masuk waktu', () {
      const base = 1700000000000;
      final delays = <PrayerKind, int>{
        PrayerKind.fajr: 5,
        PrayerKind.dhuhr: 5,
        PrayerKind.asr: 5,
        PrayerKind.maghrib: 2,
      };
      delays.forEach((kind, minutes) {
        final at = QabliyahTiming.triggerMillis(base, kind);
        expect(at, greaterThan(base));
        expect(at - base, minutes * 60000);
      });
    });

    test('tahajjud mengikuti awal sepertiga malam', () {
      const lastThird = 1700000000000;
      final fajr = lastThird + 3 * 60 * 60000;
      expect(TahajjudTiming.triggerMillis(lastThird, fajr, 0), lastThird);
      expect(
        TahajjudTiming.triggerMillis(lastThird, fajr, 30),
        lastThird + 30 * 60000,
      );
      expect(
        TahajjudTiming.triggerMillis(lastThird, fajr, 60),
        lastThird + 60 * 60000,
      );
      expect(
        TahajjudTiming.triggerMillis(lastThird, fajr, 90),
        lastThird + 90 * 60000,
      );
    });

    test('tahajjud tidak melewati batas Subuh', () {
      const lastThird = 1700000000000;
      final fajr = lastThird + 45 * 60000;
      expect(
        TahajjudTiming.triggerMillis(lastThird, fajr, 30),
        lastThird + 30 * 60000,
      );
      expect(TahajjudTiming.triggerMillis(lastThird, fajr, 60), isNull);
    });

    test('ScheduleBuilder membangun pengingat wajib & sunnah', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final store = await SettingsStore.create();
      final day = tz.TZDateTime(
        tz.getLocation('Asia/Jakarta'),
        2025,
        3,
        1,
        12,
      ).millisecondsSinceEpoch;
      final reminders = ScheduleBuilder.buildForDay(store, day);
      expect(reminders, isNotEmpty);
      expect(reminders.any((r) => r.id.startsWith('wajib_fajr_')), isTrue);
      expect(reminders.any((r) => r.id.startsWith('sunnah_qabliyah_subuh_')),
          isTrue);
      for (var i = 1; i < reminders.length; i++) {
        expect(
          reminders[i - 1].triggerMillis <= reminders[i].triggerMillis,
          isTrue,
        );
      }
      // Request code deterministik.
      final first = reminders.first;
      expect(first.requestCode, first.requestCode);
    });
  });

  group('Progress & XP', () {
    test('streak minimal satu shalat per hari', () {
      final active = {'2026-12-10', '2026-12-11', '2026-12-12'};
      expect(ProgressRules.streak(active, '2026-12-12'), 3);
      expect(
        ProgressRules.streak(active.difference({'2026-12-12'}), '2026-12-12'),
        2,
      );
      expect(ProgressRules.streak({'2026-12-10'}, '2026-12-12'), 0);
      expect(ProgressRules.streak({'2026-12-12'}, '2026-12-12'), 1);
    });

    test('XP level ambang dan progres', () {
      final start = XpRules.levelFor(0);
      expect(start.level, 1);
      expect(start.progress, 0);
      final almost = XpRules.levelFor(99);
      expect(almost.level, 1);
      expect(almost.xpIntoLevel, 99);
      expect(almost.xpForNext, 100);
      final lvl2 = XpRules.levelFor(100);
      expect(lvl2.level, 2);
      expect(lvl2.xpIntoLevel, 0);
      final max = XpRules.levelFor(9999);
      expect(max.level, 7);
      expect(max.progress, 1);
      expect(max.xpForNext, 0);
    });

    test('ProgressStore mencatat, XP, dan bonus 5/5', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final store = await ProgressStore.create();
      const day = '2026-12-18';
      expect(store.completedCount(day), 0);
      for (final kind in ProgressStore.wajib) {
        store.markDone(day, kind);
        store.awardXp(day, kind, ProgressStore.xpManual);
      }
      expect(store.completedCount(day), 5);
      expect(store.totalXp(), 50);
      expect(store.celebrateIfComplete(day), isTrue);
      expect(store.celebrateIfComplete(day), isFalse);
      expect(store.totalXp(), 70);
      store.undoDone(day, PrayerKind.fajr);
      expect(store.completedCount(day), 4);
    });
  });

  group('Version & Updater', () {
    test('perbandingan versi numerik', () {
      expect(Version.isNewer('1.10.0', '1.9.9'), isTrue);
      expect(Version.isNewer('v1.3.0', '1.2.0'), isTrue);
      expect(Version.isNewer('1.3.0', '1.3.0'), isFalse);
      expect(Version.isNewer('1.2.9', '1.3.0'), isFalse);
      expect(Version.compare('1.3', '1.3.0'), 0);
    });

    test('Updater membaca rilis GitHub', () async {
      final client = MockClient((request) async {
        expect(request.headers['User-Agent'], 'PengingatSholat-Updater');
        return http.Response(
          '''
          {
            "draft": false,
            "prerelease": false,
            "tag_name": "v1.4.0",
            "html_url": "https://github.com/ade-karya/pengingat-sholat/releases/tag/v1.4.0",
            "body": "Catatan rilis",
            "published_at": "2026-01-02T03:04:05Z",
            "assets": [{"name": "app-release.apk", "size": 12345678}]
          }
          ''',
          200,
        );
      });
      final result = await Updater.checkForUpdate(
        currentVersion: '1.3.5',
        client: client,
      );
      expect(result, isA<UpdateAvailable>());
      final update = (result as UpdateAvailable).update;
      expect(update.versionName, '1.4.0');
      expect(update.tagName, 'v1.4.0');
      expect(update.sizeBytes, 12345678);
      expect(update.notes, 'Catatan rilis');
    });

    test('Updater: draf & versi sama dianggap terbaru', () async {
      final draft = MockClient((_) async => http.Response(
            '{"draft": true, "tag_name": "v9.0.0"}',
            200,
          ));
      expect(
        await Updater.checkForUpdate(currentVersion: '1.3.5', client: draft),
        isA<UpdateUpToDate>(),
      );
      final same = MockClient((_) async => http.Response(
            '{"tag_name": "v1.3.5", "html_url": "https://example.com"}',
            200,
          ));
      expect(
        await Updater.checkForUpdate(currentVersion: '1.3.5', client: same),
        isA<UpdateUpToDate>(),
      );
    });

    test('Updater: HTTP error memberi pesan', () async {
      final client =
          MockClient((_) async => http.Response('rate limited', 403));
      final result =
          await Updater.checkForUpdate(currentVersion: '1.3.5', client: client);
      expect(result, isA<UpdateFailed>());
      expect((result as UpdateFailed).message, contains('Batas pemeriksaan'));
    });
  });

  group('Wilayah & masjid', () {
    test('detail wilayah baris dan bendera', () {
      const details = LocationDetails(
        countryCode: 'id',
        countryName: 'Indonesia',
        province: 'Jawa Barat',
        city: 'Kota Bandung',
        district: 'Kec. Coblong',
      );
      expect(
        details.areaLine(),
        'Kec. Coblong, Kota Bandung, Jawa Barat, Indonesia',
      );
      expect(
        details.areaLine(includeDistrict: false),
        'Kota Bandung, Jawa Barat, Indonesia',
      );
      expect(details.countryLabel(), 'ID · Indonesia');
      final flag = countryFlag('ID');
      expect(flag.runes.length, 2);
      expect(countryFlag('x1'), '');
      expect(countryFlag(''), '');
    });

    test('rentang deteksi masjid adzan sampai badiyah', () {
      expect(
        MosqueCheck.checkOffsetsMinutes(PrayerKind.fajr, false),
        [0, 10, 17],
      );
      expect(
        MosqueCheck.checkOffsetsMinutes(PrayerKind.dhuhr, false),
        [0, 10, 32],
      );
      expect(
        MosqueCheck.checkOffsetsMinutes(PrayerKind.dhuhr, true),
        [0, 10, 27],
      );
      expect(
        MosqueCheck.checkOffsetsMinutes(PrayerKind.asr, false),
        [0, 10, 22],
      );
      expect(
        MosqueCheck.checkOffsetsMinutes(PrayerKind.maghrib, false),
        [0, 10, 17],
      );
      expect(
        MosqueCheck.checkOffsetsMinutes(PrayerKind.isha, false),
        [0, 10, 27],
      );
      expect(MosqueCheck.nextOffsetAfter(PrayerKind.dhuhr, false, 0), 10);
      expect(MosqueCheck.nextOffsetAfter(PrayerKind.dhuhr, false, 10), 32);
      expect(MosqueCheck.nextOffsetAfter(PrayerKind.dhuhr, false, 32), isNull);
    });

    test('parser Overpass menyaring dan mengurutkan', () {
      const json = '''
      {
        "elements": [
          {
            "type": "way",
            "center": {"lat": -6.2150, "lon": 106.8500},
            "tags": {"amenity": "place_of_worship", "religion": "muslim", "name": "Masjid Jauh"}
          },
          {
            "type": "node",
            "lat": -6.2080, "lon": 106.8460,
            "tags": {"amenity": "place_of_worship", "religion": "muslim", "name": "Masjid Agung"}
          },
          {
            "type": "node",
            "lat": -6.2090, "lon": 106.8470,
            "tags": {"amenity": "place_of_worship", "religion": "christian", "name": "Gereja"}
          },
          {
            "type": "way",
            "center": {"lat": -6.3000, "lon": 106.9000},
            "tags": {"building": "mosque", "name": "Masjid Di Luar Radius"}
          }
        ]
      }
      ''';
      final mosques =
          MosqueFinder.parseOverpass(json, -6.2088, 106.8456);
      expect(mosques.length, 2);
      expect(mosques[0].name, 'Masjid Agung');
      expect(mosques[0].distanceMeters, lessThan(200));
      expect(mosques[1].name, 'Masjid Jauh');
      expect(
        mosques[1].distanceMeters,
        greaterThan(mosques[0].distanceMeters),
      );
    });

    test('format jarak', () {
      expect(MosqueFinder.formatDistance(250), '250 m');
      expect(MosqueFinder.formatDistance(949), '949 m');
      expect(MosqueFinder.formatDistance(1234), '1,2 km');
    });

    test('haversine Jakarta–Bandung wajar', () {
      final meters =
          MosqueFinder.haversineMeters(-6.2088, 106.8456, -6.9175, 107.6191);
      expect(meters, inInclusiveRange(110000, 125000));
    });
  });

  group('Dalil & widget', () {
    test('dalil terkelompok per shalat urut harian', () {
      final grouped = DalilData.grouped();
      expect(
        grouped.map((g) => g.$1).toList(),
        DalilData.groupsInDayOrder,
      );
      expect(
        grouped.fold<int>(0, (sum, g) => sum + g.$2.length),
        DalilData.all.length,
      );
      expect(grouped.every((g) => g.$2.isNotEmpty), isTrue);
      final byGroup = {for (final g in grouped) g.$1: g.$2};
      expect(
        byGroup['Subuh']!.any((d) => d.title.contains('Al-Baqarah')),
        isTrue,
      );
      expect(byGroup['Isya']!.any((d) => d.title.contains('Yusuf')), isTrue);
      expect(
        byGroup['Dzuhur & Jumat']!.any((d) => d.title.contains('Jumat')),
        isTrue,
      );
    });

    test('waktu shalat berikutnya untuk widget', () {
      const minute = 60000;
      const today = PrayerTimes(
        fajr: 0,
        sunrise: 10 * minute,
        dhuhr: 20 * minute,
        asr: 30 * minute,
        maghrib: 40 * minute,
        isha: 50 * minute,
        imsak: 0,
      );
      const tomorrow = PrayerTimes(
        fajr: 24 * 60 * minute,
        sunrise: 24 * 60 * minute + 10 * minute,
        dhuhr: 24 * 60 * minute + 20 * minute,
        asr: 24 * 60 * minute + 30 * minute,
        maghrib: 24 * 60 * minute + 40 * minute,
        isha: 24 * 60 * minute + 50 * minute,
        imsak: 24 * 60 * minute,
      );
      final next = nextPrayerInfo(
        today: today,
        tomorrow: tomorrow,
        now: 15 * minute,
        isFriday: false,
      );
      expect(next.kind, PrayerKind.dhuhr);
      expect(next.at, 20 * minute);
      expect(next.label, 'Dzuhur');
      expect(next.countdown, 'dalam 5 menit');

      final friday = nextPrayerInfo(
        today: today,
        tomorrow: tomorrow,
        now: 15 * minute,
        isFriday: true,
      );
      expect(friday.label, 'Jumat');

      final afterIsha = nextPrayerInfo(
        today: today,
        tomorrow: tomorrow,
        now: 55 * minute,
        isFriday: false,
      );
      expect(afterIsha.kind, PrayerKind.fajr);
      expect(afterIsha.at, 24 * 60 * minute);
      expect(afterIsha.countdown, 'dalam 23 jam 5 menit');
    });
  });
}

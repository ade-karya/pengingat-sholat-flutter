import 'dart:math' as math;

import 'package:timezone/timezone.dart' as tz;

import 'islamic_calendar.dart';
import 'prayer_models.dart';

/// Hisab waktu sholat berbasis posisi matahari (algoritma presisi-rendah
/// Meeus). Terverifikasi terhadap jadwal Kemenag Jakarta & Ummul Qura Makkah
/// dalam ±2 menit.
class PrayerCalculator {
  PrayerCalculator._();

  static PrayerTimes compute({
    required DateTime date,
    required double latitude,
    required double longitude,
    required tz.Location timeZone,
    CalculationMethod method = CalculationMethod.kemenag,
    Madhab madhab = Madhab.shafii,
    int ikhtiyatMinutes = 2,
  }) {
    final local = tz.TZDateTime.from(date, timeZone);
    final dayStart = tz.TZDateTime(
      timeZone,
      local.year,
      local.month,
      local.day,
    );
    return computeForDay(
      dayStartMillis: dayStart.millisecondsSinceEpoch,
      tzOffsetMinutes: dayStart.timeZoneOffset.inMinutes.toDouble(),
      year: local.year,
      month: local.month,
      day: local.day,
      latitude: latitude,
      longitude: longitude,
      method: method,
      madhab: madhab,
      ikhtiyatMinutes: ikhtiyatMinutes,
    );
  }

  /// Inti hisab yang murni (tanpa plugin): [dayStartMillis] adalah tengah
  /// malam lokal dari tanggal [year]-[month]-[day].
  static PrayerTimes computeForDay({
    required int dayStartMillis,
    required double tzOffsetMinutes,
    required int year,
    required int month,
    required int day,
    required double latitude,
    required double longitude,
    CalculationMethod method = CalculationMethod.kemenag,
    Madhab madhab = Madhab.shafii,
    int ikhtiyatMinutes = 2,
  }) {
    if (latitude < -90.0 || latitude > 90.0) {
      throw ArgumentError.value(latitude, 'latitude', 'Latitude di luar rentang');
    }
    if (longitude < -180.0 || longitude > 180.0) {
      throw ArgumentError.value(
        longitude,
        'longitude',
        'Longitude di luar rentang',
      );
    }

    final latRad = latitude * math.pi / 180.0;

    double? hourAngleMinutes(double altitudeDeg, double declRad) {
      final zenithRad = (90.0 - altitudeDeg) * math.pi / 180.0;
      final cosH = (math.cos(zenithRad) / (math.cos(latRad) * math.cos(declRad))) -
          math.tan(latRad) * math.tan(declRad);
      if (cosH < -1.0 || cosH > 1.0) return null;
      return math.acos(cosH) * 180.0 / math.pi * 4.0;
    }

    double solarNoonMinutes((double, double) declAndEoT) {
      final eqTimeMinutes = declAndEoT.$2;
      return 720.0 - eqTimeMinutes - 4.0 * longitude + tzOffsetMinutes;
    }

    (double, double) sunParamsAt(double localMinutesOfDay) {
      final utcMillis = dayStartMillis +
          (localMinutesOfDay * 60000.0).toInt() -
          (tzOffsetMinutes * 60000.0).toInt();
      return _sunDeclinationAndEquationOfTime(utcMillis);
    }

    // Iterasi dua kali: perkiraan awal tengah hari, lalu perkiraan tiap sholat.
    var noon = solarNoonMinutes(sunParamsAt(720.0));

    double? timeForAltitude(
      double altitudeDeg,
      bool afterNoon,
      double initialGuess,
    ) {
      var guess = initialGuess;
      for (var i = 0; i < 2; i++) {
        final params = sunParamsAt(guess);
        final decl = params.$1;
        final n = solarNoonMinutes(sunParamsAt(guess));
        final half = hourAngleMinutes(altitudeDeg, decl);
        if (half == null) return null;
        guess = afterNoon ? n + half : n - half;
      }
      return guess;
    }

    // Syuruq/Maghrib: piringan atas matahari di ufuk ditambah refraksi
    // => altitude -0.833°.
    final sunriseMin = timeForAltitude(-0.833, false, noon - 360.0);
    final sunsetMin = timeForAltitude(-0.833, true, noon + 360.0);
    noon = solarNoonMinutes(sunParamsAt(noon));

    final fajrMinRaw = timeForAltitude(-method.fajrAngle, false, noon - 420.0);
    final ishaAngle = method.ishaAngle;
    final ishaMinRaw = ishaAngle != null
        ? timeForAltitude(-ishaAngle, true, noon + 420.0)
        : null;

    final asrAltitudeDeg = () {
      final decl = sunParamsAt(noon).$1;
      final shadow = madhab.asrFactor + math.tan((latRad - decl).abs());
      return math.atan(1.0 / shadow) * 180.0 / math.pi;
    }();
    final asrMin =
        timeForAltitude(asrAltitudeDeg, true, noon + 240.0) ?? (noon + 240.0);

    // ----- Penyesuaian lintang tinggi (angle-based) bila sudut tidak tercapai ---
    final sunriseFinal = sunriseMin ?? (noon - 360.0);
    final sunsetFinal = sunsetMin ?? (noon + 360.0);
    final nightMinutes = (sunriseFinal + 1440.0) - sunsetFinal;

    var fajrMin = fajrMinRaw;
    if (fajrMin == null) {
      final portion = method.fajrAngle / 60.0;
      fajrMin = sunriseFinal - portion * nightMinutes;
    }
    var ishaMin = ishaMinRaw;
    if (method.ishaIntervalMinutes != null) {
      // Isya berada pada malam setelah Maghrib: yang berlaku adalah tanggal
      // Islam yang dimulai Maghrib hari ini (mis. malam pertama Ramadhan
      // sudah memakai interval Ramadhan).
      final hijri = IslamicCalendar.fromJdn(
        IslamicCalendar.gregorianToJdn(year, month, day) + 1,
      );
      final interval =
          hijri.month == 9 && method.ishaIntervalRamadanMinutes != null
              ? method.ishaIntervalRamadanMinutes!
              : method.ishaIntervalMinutes!;
      ishaMin = sunsetFinal + interval;
    } else if (ishaMin == null && ishaAngle != null) {
      final portion = ishaAngle / 60.0;
      ishaMin = sunsetFinal + portion * nightMinutes;
    }
    ishaMin ??= sunsetFinal + 90.0;

    int toMillis(double minutesOfDay, bool addIkhtiyat) {
      final m = minutesOfDay + (addIkhtiyat ? ikhtiyatMinutes : 0);
      final rounded = (m + 0.5).floor(); // bulatkan ke menit terdekat
      return dayStartMillis + rounded * 60000;
    }

    final fajr = toMillis(fajrMin, true);
    return PrayerTimes(
      fajr: fajr,
      // Ikhtiyat untuk Syuruq diterapkan ke arah sebaliknya (dikurangi),
      // sebagaimana jadwal resmi Kemenag: batas akhir Subuh didahulukan.
      sunrise: toMillis(sunriseFinal, false) - ikhtiyatMinutes * 60000,
      dhuhr: toMillis(noon, true),
      asr: toMillis(asrMin, true),
      maghrib: toMillis(sunsetFinal, true),
      isha: toMillis(ishaMin, true),
      imsak: fajr - 10 * 60000,
    );
  }

  /// Deklinasi matahari (radian) & equation of time (menit) — algoritma posisi
  /// matahari presisi-rendah Jean Meeus.
  static (double, double) _sunDeclinationAndEquationOfTime(int utcMillis) {
    final jd = utcMillis / 86400000.0 + 2440587.5;
    final t = (jd - 2451545.0) / 36525.0;

    double norm360(double x) {
      var r = x % 360.0;
      if (r < 0) r += 360.0;
      return r;
    }

    double sinD(double deg) => math.sin(deg * math.pi / 180.0);
    double cosD(double deg) => math.cos(deg * math.pi / 180.0);

    final meanLongitude = norm360(280.46646 + t * (36000.76983 + 0.0003032 * t));
    final meanAnomalyDeg = 357.52911 + t * (35999.05029 - 0.0001537 * t);
    final equationOfCenter =
        sinD(meanAnomalyDeg) * (1.914602 - t * (0.004817 + 0.000014 * t)) +
            sinD(2 * meanAnomalyDeg) * (0.019993 - 0.000101 * t) +
            sinD(3 * meanAnomalyDeg) * 0.000289;
    final trueLongitude = meanLongitude + equationOfCenter;
    final omegaDeg = 125.04 - 1934.136 * t;
    final apparentLongitude = trueLongitude - 0.00569 - 0.00478 * sinD(omegaDeg);

    final meanObliquity = 23.0 +
        (26.0 + (21.448 - t * (46.815 + t * (0.00059 - t * 0.001813))) / 60.0) /
            60.0;
    final correctedObliquity = meanObliquity + 0.00256 * cosD(omegaDeg);

    final declRad =
        math.asin(sinD(correctedObliquity) * sinD(apparentLongitude));
    final rightAscensionDeg = norm360(
      math.atan2(
            cosD(correctedObliquity) * sinD(apparentLongitude),
            cosD(apparentLongitude),
          ) *
          180.0 /
          math.pi,
    );
    var diff = (meanLongitude - rightAscensionDeg) % 360.0;
    if (diff > 180.0) diff -= 360.0;
    if (diff < -180.0) diff += 360.0;
    final eqTimeMinutes = diff * 4.0;
    return (declRad, eqTimeMinutes);
  }

  /// Awal sepertiga malam terakhir: sepertiga terakhir dari rentang
  /// Maghrib → Subuh berikutnya.
  static int lastThirdOfNightStart(PrayerTimes today, int tomorrowFajr) {
    final night = tomorrowFajr - today.maghrib;
    return tomorrowFajr - night ~/ 3;
  }
}

import 'dart:math' as math;

import 'package:timezone/timezone.dart' as tz;

class HijriDate {
  const HijriDate(this.year, this.month, this.day);

  final int year;
  final int month;
  final int day;

  String get monthName =>
      month >= 1 && month < monthNames.length ? monthNames[month] : '?';

  @override
  String toString() => '$day $monthName $year H';

  @override
  bool operator ==(Object other) =>
      other is HijriDate &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  static const List<String> monthNames = <String>[
    '',
    'Muharram',
    'Safar',
    "Rabi'ulawal",
    "Rabi'ulakhir",
    'Jumadilawal',
    'Jumadilakhir',
    'Rajab',
    "Sya'ban",
    'Ramadhan',
    'Syawal',
    "Dzulqa'dah",
    'Dzulhijjah',
  ];
}

/// Kalender Hijriah tabular (aritmetika, siklus 30 tahun). Tanggal ini adalah
/// perkiraan hisab tabular — penetapan awal bulan (terutama Ramadhan, Syawal,
/// Dzulhijjah) tetap mengikuti keputusan pemerintah/otoritas setempat
/// berdasarkan observasi hilal (sidang isbat).
///
/// Dipakai aplikasi hanya untuk: label tanggal Hijriah & penanda bulan Ramadhan
/// (waktu Tarawih dan interval Isya Ummul Qura).
///
/// Batas hari: kalender Masehi berganti tengah malam, sedangkan hari Islam
/// berganti saat Maghrib. Karena itu ada dua pemetaan: [fromGregorian]
/// memetakan tanggal Masehi, sedangkan [islamicDateAt] dan
/// [islamicDateOnNightOf] memetakan tanggal Islam yang berlaku pada suatu
/// momen/malam.
class IslamicCalendar {
  IslamicCalendar._();

  static const Set<int> _leapYearsInCycle = <int>{
    2, 5, 7, 10, 13, 16, 18, 21, 24, 26, 29,
  };

  /// 1 Muharram 1 H.
  static const int epochJdn = 1948440;

  static HijriDate fromGregorian(int millis, [tz.Location? timeZone]) {
    final local = timeZone == null
        ? DateTime.fromMillisecondsSinceEpoch(millis)
        : tz.TZDateTime.fromMillisecondsSinceEpoch(timeZone, millis);
    final jdn = gregorianToJdn(local.year, local.month, local.day);
    return fromJdn(jdn);
  }

  static HijriDate fromDateTime(DateTime date) =>
      fromJdn(gregorianToJdn(date.year, date.month, date.day));

  static bool isRamadan(int millis, [tz.Location? timeZone]) =>
      fromGregorian(millis, timeZone).month == 9;

  /// Tanggal Islam yang berlaku pada momen [millis], dengan batas Maghrib
  /// ([maghribMillis] untuk tanggal Masehi yang sama). Sebelum Maghrib sama
  /// dengan tanggal Masehi; mulai Maghrib sudah masuk tanggal Islam berikutnya
  /// dan tetap sama sampai Maghrib berikutnya.
  static HijriDate islamicDateAt(
    int millis,
    tz.Location timeZone,
    int maghribMillis,
  ) {
    if (millis < maghribMillis) return fromGregorian(millis, timeZone);
    final local = tz.TZDateTime.fromMillisecondsSinceEpoch(timeZone, millis);
    final next = DateTime(local.year, local.month, local.day + 1);
    return fromDateTime(next);
  }

  /// Tanggal Islam yang dimulai pada Maghrib tanggal Masehi
  /// [gregorianDayMillis] (malam itu).
  static HijriDate islamicDateOnNightOf(
    int gregorianDayMillis,
    tz.Location timeZone,
  ) {
    final local =
        tz.TZDateTime.fromMillisecondsSinceEpoch(timeZone, gregorianDayMillis);
    final next = DateTime(local.year, local.month, local.day + 1);
    return fromDateTime(next);
  }

  /// Apakah malam tanggal Masehi tersebut adalah malam bulan Ramadhan?
  static bool isRamadanOnNightOf(
    int gregorianDayMillis,
    tz.Location timeZone,
  ) =>
      islamicDateOnNightOf(gregorianDayMillis, timeZone).month == 9;

  /// Julian Day Number untuk tanggal Gregorian (Fliegel–Van Flandern).
  static int gregorianToJdn(int year, int month, int day) {
    final a = (14 - month) ~/ 12;
    final y = year + 4800 - a;
    final m = month + 12 * a - 3;
    return day +
        (153 * m + 2) ~/ 5 +
        365 * y +
        y ~/ 4 -
        y ~/ 100 +
        y ~/ 400 -
        32045;
  }

  static int _daysBeforeYear(int year) {
    final elapsed = year - 1;
    final cycles = elapsed ~/ 30;
    final rem = elapsed % 30;
    var days = cycles * 10631;
    for (var y = 1; y <= rem; y++) {
      days += _leapYearsInCycle.contains(y) ? 355 : 354;
    }
    return days;
  }

  static bool _isLeapYear(int year) {
    final pos = ((year - 1) % 30) + 1;
    return _leapYearsInCycle.contains(pos);
  }

  static int _daysInMonth(int year, int month) => switch (month) {
        1 || 3 || 5 || 7 || 9 || 11 => 30,
        2 || 4 || 6 || 8 || 10 => 29,
        12 => _isLeapYear(year) ? 30 : 29,
        _ => 29,
      };

  static HijriDate fromJdn(int jdn) {
    var days = jdn - epochJdn; // 0 = 1 Muharram 1 H
    var year = (days * 30 ~/ 10631) + 1;
    while (days < _daysBeforeYear(year)) {
      year--;
    }
    while (days >= _daysBeforeYear(year + 1)) {
      year++;
    }
    days -= _daysBeforeYear(year);
    var month = 1;
    while (true) {
      final dim = _daysInMonth(year, month);
      if (days < dim) break;
      days -= dim;
      month++;
    }
    return HijriDate(year, month, days + 1);
  }
}

/// Arah kiblat (sudut awal dari lokasi ke Ka'bah, derajat dari utara searah
/// jarum jam).
class Qibla {
  Qibla._();

  static const double kaabaLat = 21.422487;
  static const double kaabaLng = 39.826206;

  static double bearingDegrees(double latitude, double longitude) {
    final lat1 = latitude * math.pi / 180.0;
    final lat2 = kaabaLat * math.pi / 180.0;
    final dLng = (kaabaLng - longitude) * math.pi / 180.0;
    final y = math.sin(dLng) * math.cos(lat2);
    final x = math.cos(lat1) * math.sin(lat2) -
        math.sin(lat1) * math.cos(lat2) * math.cos(dLng);
    final bearing = math.atan2(y, x) * 180.0 / math.pi;
    return (bearing + 360.0) % 360.0;
  }

  /// Jarak great-circle ke Ka'bah dalam kilometer.
  static double distanceKm(double latitude, double longitude) {
    const r = 6371.0;
    final dLat = (kaabaLat - latitude) * math.pi / 180.0;
    final dLng = (kaabaLng - longitude) * math.pi / 180.0;
    final a = math.pow(math.sin(dLat / 2), 2) +
        math.cos(latitude * math.pi / 180.0) *
            math.cos(kaabaLat * math.pi / 180.0) *
            math.pow(math.sin(dLng / 2), 2);
    return 2 * r * math.asin(math.sqrt(a));
  }
}

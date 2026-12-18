/// Model dasar waktu shalat: jenis shalat, metode hisab, mazhab, dan hasil
/// perhitungan satu hari. Semua waktu disimpan sebagai epoch milidetik.
library;

enum PrayerKind {
  fajr('Subuh', 'الفجر', 2),
  sunrise('Syuruq (Terbit)', 'الشروق', 0),
  dhuhr('Dzuhur', 'الظهر', 4),
  asr('Ashar', 'العصر', 4),
  maghrib('Maghrib', 'المغرب', 3),
  isha('Isya', 'العشاء', 4),
  imsak('Imsak', 'الإمساك', 0);

  const PrayerKind(this.label, this.arabic, this.rakaat);

  final String label;
  final String arabic;
  final int rakaat;
}

/// Metode perhitungan yang umum dipakai. Default aplikasi: Kemenag RI.
enum CalculationMethod {
  kemenag(
    'Kemenag RI',
    'Subuh -20°, Isya -18° (dipakai Bimas Islam Kemenag)',
    20.0,
    18.0,
  ),
  mwl('Muslim World League', 'Subuh -18°, Isya -17°', 18.0, 17.0),
  isna('ISNA (Amerika Utara)', 'Subuh -15°, Isya -15°', 15.0, 15.0),
  makkah(
    'Ummul Qura, Makkah',
    'Subuh -18,5°, Isya 90 menit setelah Maghrib',
    18.5,
    null,
    ishaIntervalMinutes: 90,
    ishaIntervalRamadanMinutes: 90,
  ),
  egypt('Mesir', 'Subuh -19,5°, Isya -17,5°', 19.5, 17.5),
  karachi('Karachi (Hanafi)', 'Subuh -18°, Isya -18°', 18.0, 18.0);

  const CalculationMethod(
    this.label,
    this.description,
    this.fajrAngle,
    this.ishaAngle, {
    this.ishaIntervalMinutes,
    this.ishaIntervalRamadanMinutes,
  });

  final String label;
  final String description;

  /// Sudut fajar shadiq di bawah ufuk (derajat, positif).
  final double fajrAngle;

  /// Sudut hilangnya syafaq untuk Isya. Null bila memakai interval menit
  /// setelah Maghrib (Ummul Qura).
  final double? ishaAngle;
  final int? ishaIntervalMinutes;
  final int? ishaIntervalRamadanMinutes;
}

enum Madhab {
  shafii(
    'Syafi\'i',
    1.0,
    'Bayangan benda = tinggi benda + bayangan saat tengah hari (mayoritas mazhab & Kemenag)',
  ),
  hanafi(
    'Hanafi',
    2.0,
    'Bayangan benda = 2× tinggi benda + bayangan saat tengah hari',
  );

  const Madhab(this.label, this.asrFactor, this.description);

  final String label;
  final double asrFactor;
  final String description;
}

class PrayerTimes {
  const PrayerTimes({
    required this.fajr,
    required this.sunrise,
    required this.dhuhr,
    required this.asr,
    required this.maghrib,
    required this.isha,
    required this.imsak,
  });

  /// Epoch milidetik untuk tiap waktu (detik sudah dinolkan).
  final int fajr;
  final int sunrise;
  final int dhuhr;
  final int asr;
  final int maghrib;
  final int isha;
  final int imsak;

  int millisOf(PrayerKind kind) => switch (kind) {
        PrayerKind.fajr => fajr,
        PrayerKind.sunrise => sunrise,
        PrayerKind.dhuhr => dhuhr,
        PrayerKind.asr => asr,
        PrayerKind.maghrib => maghrib,
        PrayerKind.isha => isha,
        PrayerKind.imsak => imsak,
      };

  @override
  String toString() =>
      'PrayerTimes(fajr: $fajr, sunrise: $sunrise, dhuhr: $dhuhr, asr: $asr, '
      'maghrib: $maghrib, isha: $isha, imsak: $imsak)';
}

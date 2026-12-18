import '../data/prayer_models.dart';

class NextPrayerInfo {
  const NextPrayerInfo({
    required this.kind,
    required this.at,
    required this.label,
    required this.countdown,
  });

  final PrayerKind kind;
  final int at;
  final String label;

  /// "dalam 1 jam 5 menit" / "dalam 12 menit" / kosong bila sudah lewat.
  final String countdown;
}

/// Waktu shalat wajib berikutnya untuk widget & kartu ringkas.
NextPrayerInfo nextPrayerInfo({
  required PrayerTimes today,
  required PrayerTimes tomorrow,
  required int now,
  required bool isFriday,
}) {
  final candidates = <(PrayerKind, int)>[
    (PrayerKind.fajr, today.fajr),
    (PrayerKind.dhuhr, today.dhuhr),
    (PrayerKind.asr, today.asr),
    (PrayerKind.maghrib, today.maghrib),
    (PrayerKind.isha, today.isha),
    (PrayerKind.fajr, tomorrow.fajr),
  ];
  var next = candidates.firstWhere(
    (candidate) => candidate.$2 > now,
    orElse: () => (PrayerKind.fajr, tomorrow.fajr),
  );
  final label = next.$1 == PrayerKind.dhuhr &&
          isFriday &&
          next.$2 == today.dhuhr
      ? 'Jumat'
      : next.$1.label;
  final diffMin = (next.$2 - now) ~/ 60000;
  final countdown = diffMin >= 60
      ? 'dalam ${diffMin ~/ 60} jam ${diffMin % 60} menit'
      : diffMin > 0
          ? 'dalam $diffMin menit'
          : '';
  return NextPrayerInfo(
    kind: next.$1,
    at: next.$2,
    label: label,
    countdown: countdown,
  );
}

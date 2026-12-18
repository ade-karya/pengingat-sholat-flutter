import 'package:timezone/timezone.dart' as tz;

/// Pemformatan tanggal & waktu berbahasa Indonesia tanpa paket intl.
class Formatters {
  Formatters._();

  static const List<String> dayNames = <String>[
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  static const List<String> dayShortNames = <String>[
    'Sen',
    'Sel',
    'Rab',
    'Kam',
    'Jum',
    'Sab',
    'Min',
  ];

  static const List<String> monthNames = <String>[
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  static String _two(int value) => value.toString().padLeft(2, '0');

  static tz.TZDateTime _at(int millis, tz.Location zone) =>
      tz.TZDateTime.fromMillisecondsSinceEpoch(zone, millis);

  static String time(int millis, tz.Location zone) {
    final at = _at(millis, zone);
    return '${_two(at.hour)}:${_two(at.minute)}';
  }

  static String timeOf(DateTime at) => '${_two(at.hour)}:${_two(at.minute)}';

  static String dateLong(int millis, tz.Location zone) {
    final at = _at(millis, zone);
    return '${dayNames[at.weekday - 1]}, ${at.day} ${monthNames[at.month - 1]} ${at.year}';
  }

  /// "Sabtu, 1 Mar 2025" — padanan format widget.
  static String dateMedium(int millis, tz.Location zone) {
    final at = _at(millis, zone);
    final month = monthNames[at.month - 1];
    return '${dayNames[at.weekday - 1]}, ${at.day} ${month.substring(0, 3)} ${at.year}';
  }

  static String dayShort(DateTime at) => dayShortNames[at.weekday - 1];

  static String dateShort(int millis, tz.Location zone) {
    final at = _at(millis, zone);
    return '${at.day} ${monthNames[at.month - 1]} ${at.year}';
  }

  /// Hitung mundur panjang: "1 jam 02 menit 03 detik" / "02 menit 03 detik".
  static String countdown(int targetMillis, int now) {
    final diffSec = ((targetMillis - now).clamp(0, 1 << 62)) ~/ 1000;
    final h = diffSec ~/ 3600;
    final m = (diffSec % 3600) ~/ 60;
    final s = diffSec % 60;
    if (h > 0) return '$h jam ${_two(m)} menit ${_two(s)} detik';
    return '${_two(m)} menit ${_two(s)} detik';
  }

  /// Hitung mundur ringkas untuk kartu utama: "01:02:03" / "02:03".
  static String compactCountdown(int? target, int now) {
    if (target == null) return '--:--';
    final diff = ((target - now).clamp(0, 1 << 62)) ~/ 1000;
    final h = diff ~/ 3600;
    final m = (diff % 3600) ~/ 60;
    final s = diff % 60;
    if (h > 0) return '${_two(h)}:${_two(m)}:${_two(s)}';
    return '${_two(m)}:${_two(s)}';
  }

  /// "2,4 MB" gaya Indonesia.
  static String megabytes(int bytes) {
    final mb = bytes / 1000000.0;
    return '${mb.toStringAsFixed(1).replaceAll('.', ',')} MB';
  }
}

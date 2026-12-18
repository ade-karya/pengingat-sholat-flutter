import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

import '../core/formatters.dart';
import 'prayer_models.dart';

class DayProgress {
  const DayProgress({
    required this.dayKey,
    required this.label,
    required this.count,
    required this.isToday,
  });

  final String dayKey;
  final String label;
  final int count;
  final bool isToday;
}

/// Jurnal shalat fardhu yang disimpan lokal.
///
/// Sengaja tidak memakai akun/leaderboard: progres hanya untuk diri sendiri.
/// Rangkaian (streak) dihitung dari hari yang memiliki **minimal satu** shalat
/// tercatat, bukan harus lima.
class ProgressStore extends ChangeNotifier {
  ProgressStore._(this._prefs) {
    _readFromPrefs();
  }

  void _readFromPrefs() {
    _done.clear();
    _celebrated.clear();
    _xpByKey.clear();
    _mosqueByKey.clear();
    _dailyBonus.clear();
    for (final key in _prefs.getKeys()) {
      final value = _prefs.get(key);
      if (key.startsWith(_donePrefix)) {
        if (value == true) _done[key.substring(_donePrefix.length)] = true;
      } else if (key.startsWith(_celebratedPrefix)) {
        if (value == true) {
          _celebrated[key.substring(_celebratedPrefix.length)] = true;
        }
      } else if (key.startsWith(_xpPrefix)) {
        if (value is num && value.toInt() > 0) {
          _xpByKey[key.substring(_xpPrefix.length)] = value.toInt();
        }
      } else if (key.startsWith(_bonusPrefix)) {
        if (value is num && value.toInt() > 0) {
          _dailyBonus[key.substring(_bonusPrefix.length)] = value.toInt();
        }
      } else if (key.startsWith(_mosquePrefix)) {
        if (value is String && value.isNotEmpty) {
          _mosqueByKey[key.substring(_mosquePrefix.length)] = value;
        }
      }
    }
  }

  /// Baca ulang dari disk (mis. setelah tugas latar mencatat shalat).
  Future<void> reload() async {
    await _prefs.reload();
    _readFromPrefs();
    notifyListeners();
  }

  static Future<ProgressStore> create() async =>
      ProgressStore._(await SharedPreferences.getInstance());

  final SharedPreferences _prefs;

  final Map<String, bool> _done = <String, bool>{};
  final Map<String, bool> _celebrated = <String, bool>{};
  final Map<String, int> _xpByKey = <String, int>{};
  final Map<String, String> _mosqueByKey = <String, String>{};
  final Map<String, int> _dailyBonus = <String, int>{};

  static const List<PrayerKind> wajib = <PrayerKind>[
    PrayerKind.fajr,
    PrayerKind.dhuhr,
    PrayerKind.asr,
    PrayerKind.maghrib,
    PrayerKind.isha,
  ];

  static const String _donePrefix = 'done_';
  static const String _celebratedPrefix = 'celebrated_';
  static const String _xpPrefix = 'xp_';
  static const String _mosquePrefix = 'mosque_';
  static const String _bonusPrefix = 'bonus_';

  /// Nilai satu cek manual, deteksi di masjid, dan bonus melengkapi 5/5.
  static const int xpManual = 10;
  static const int xpMosque = 25;
  static const int xpDailyBonus = 20;

  bool isDone(String dayKey, PrayerKind kind) =>
      _done[_key(dayKey, kind)] == true;

  int completedCount(String dayKey) =>
      wajib.where((kind) => _done[_key(dayKey, kind)] == true).length;

  int totalCompleted() => _done.values.where((value) => value).length;

  void markDone(String dayKey, PrayerKind kind) {
    final k = _key(dayKey, kind);
    if (_done[k] == true) return;
    _done[k] = true;
    _prefs.setBool(_donePrefix + k, true);
    notifyListeners();
  }

  void undoDone(String dayKey, PrayerKind kind) {
    final k = _key(dayKey, kind);
    if (_done[k] != true) return;
    _done[k] = false;
    _xpByKey.remove(k);
    _mosqueByKey.remove(k);
    _prefs
      ..remove(_donePrefix + k)
      ..remove(_xpPrefix + k)
      ..remove(_mosquePrefix + k);
    notifyListeners();
  }

  // ------------------------------------------------------------ Nilai (XP)

  int xpFor(String dayKey, PrayerKind kind) => _xpByKey[_key(dayKey, kind)] ?? 0;

  int totalXp() =>
      _xpByKey.values.fold(0, (a, b) => a + b) +
      _dailyBonus.values.fold(0, (a, b) => a + b);

  String? mosqueNameFor(String dayKey, PrayerKind kind) =>
      _mosqueByKey[_key(dayKey, kind)];

  /// Beri nilai untuk satu shalat. Idempoten dan hanya menaikkan: cek manual
  /// 10 XP dapat ditingkatkan menjadi 25 XP bila terdeteksi di masjid.
  /// Mengembalikan tambahan XP yang baru diperoleh (0 bila tidak naik).
  int awardXp(
    String dayKey,
    PrayerKind kind,
    int points, {
    String? mosqueName,
  }) {
    final k = _key(dayKey, kind);
    final current = _xpByKey[k] ?? 0;
    var changed = false;
    if (points > current) {
      _xpByKey[k] = points;
      _prefs.setInt(_xpPrefix + k, points);
      changed = true;
    }
    final mosque = mosqueName?.trim() ?? '';
    if (mosque.isNotEmpty && _mosqueByKey[k] != mosque) {
      _mosqueByKey[k] = mosque;
      _prefs.setString(_mosquePrefix + k, mosque);
      changed = true;
    }
    if (changed) notifyListeners();
    return (points - current).clamp(0, 1 << 30);
  }

  void revokeXp(String dayKey, PrayerKind kind) {
    final k = _key(dayKey, kind);
    if (!_xpByKey.containsKey(k) && !_mosqueByKey.containsKey(k)) return;
    _xpByKey.remove(k);
    _mosqueByKey.remove(k);
    _prefs
      ..remove(_xpPrefix + k)
      ..remove(_mosquePrefix + k);
    notifyListeners();
  }

  bool isCelebrated(String dayKey) => _celebrated[dayKey] == true;

  /// Tandai perayaan 5/5 sekali per hari sekaligus bonus harian. Mengembalikan
  /// true bila baru saja ditandai (bonus [xpDailyBonus] diberikan).
  bool celebrateIfComplete(String dayKey) {
    if (completedCount(dayKey) < wajib.length) return false;
    if (_celebrated[dayKey] == true) return false;
    _celebrated[dayKey] = true;
    _dailyBonus.putIfAbsent(dayKey, () => xpDailyBonus);
    _prefs
      ..setBool(_celebratedPrefix + dayKey, true)
      ..setInt(_bonusPrefix + dayKey, xpDailyBonus);
    notifyListeners();
    return true;
  }

  int streak(String todayKey) {
    final activeDays = _done.entries
        .where((entry) => entry.value)
        .map((entry) => entry.key.split('|').first)
        .toSet();
    return ProgressRules.streak(activeDays, todayKey);
  }

  List<DayProgress> lastSevenDays(int todayStart, tz.Location timeZone) {
    final today =
        tz.TZDateTime.fromMillisecondsSinceEpoch(timeZone, todayStart);
    final todayKey =
        ProgressStore.dayKey(todayStart, timeZone);
    final result = <DayProgress>[];
    for (var i = 6; i >= 0; i--) {
      final at = tz.TZDateTime(timeZone, today.year, today.month, today.day - i);
      final key = ProgressStore.dayKey(at.millisecondsSinceEpoch, timeZone);
      result.add(
        DayProgress(
          dayKey: key,
          label: Formatters.dayShort(at),
          count: completedCount(key),
          isToday: key == todayKey,
        ),
      );
    }
    return result;
  }

  String _key(String dayKey, PrayerKind kind) => '$dayKey|${kind.name}';

  static String dayKey(int dayStart, tz.Location timeZone) {
    final at = tz.TZDateTime.fromMillisecondsSinceEpoch(timeZone, dayStart);
    String two(int v) => v.toString().padLeft(2, '0');
    return '${at.year.toString().padLeft(4, '0')}-${two(at.month)}-${two(at.day)}';
  }
}

class LevelInfo {
  const LevelInfo({
    required this.level,
    required this.title,
    required this.xpIntoLevel,
    required this.xpForNext,
    required this.progress,
  });

  final int level;
  final String title;
  final int xpIntoLevel;
  final int xpForNext;

  /// 0..1 menuju level berikutnya; 1 bila sudah level tertinggi.
  final double progress;
}

/// Level dari total XP — judulnya bersahabat, tanpa peringkat orang lain.
class XpRules {
  XpRules._();

  // Ambang XP kumulatif untuk naik ke level tersebut.
  static const List<(int, String)> thresholds = <(int, String)>[
    (0, 'Langkah pertama'),
    (100, 'Mulai konsisten'),
    (300, 'Penjaga waktu'),
    (700, 'Istiqamah'),
    (1200, 'Sahabat masjid'),
    (2000, 'Penjaga subuh'),
    (3500, 'Cahaya masjid'),
  ];

  static LevelInfo levelFor(int totalXp) {
    final xp = totalXp < 0 ? 0 : totalXp;
    var index = 0;
    for (var i = 0; i < thresholds.length; i++) {
      if (xp >= thresholds[i].$1) index = i;
    }
    final current = thresholds[index];
    final next = index + 1 < thresholds.length ? thresholds[index + 1] : null;
    if (next == null) {
      return LevelInfo(
        level: index + 1,
        title: current.$2,
        xpIntoLevel: xp - current.$1,
        xpForNext: 0,
        progress: 1,
      );
    }
    final span = (next.$1 - current.$1) < 1 ? 1 : (next.$1 - current.$1);
    final into = xp - current.$1;
    return LevelInfo(
      level: index + 1,
      title: current.$2,
      xpIntoLevel: into,
      xpForNext: span,
      progress: (into / span).clamp(0.0, 1.0),
    );
  }
}

/// Logika murni agar bisa diuji tanpa platform.
class ProgressRules {
  ProgressRules._();

  static int streak(Set<String> activeDays, String todayKey) {
    final parsed = _parseDate(todayKey);
    if (parsed == null) return 0;
    var date = parsed;
    if (!activeDays.contains(_dateKey(date))) {
      date = date.subtract(const Duration(days: 1));
    }
    var count = 0;
    while (count < 3660 && activeDays.contains(_dateKey(date))) {
      count++;
      date = date.subtract(const Duration(days: 1));
    }
    return count;
  }

  static DateTime? _parseDate(String key) {
    final parts = key.split('-');
    if (parts.length != 3) return null;
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final d = int.tryParse(parts[2]);
    if (y == null || m == null || d == null) return null;
    if (m < 1 || m > 12 || d < 1 || d > 31) return null;
    return DateTime.utc(y, m, d);
  }

  static String _dateKey(DateTime date) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${date.year.toString().padLeft(4, '0')}-${two(date.month)}-${two(date.day)}';
  }
}

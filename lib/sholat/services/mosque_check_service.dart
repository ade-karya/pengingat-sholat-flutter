import 'package:geolocator/geolocator.dart';

import '../data/prayer_models.dart';
import '../data/progress_store.dart';
import '../data/settings_store.dart';
import 'location_service.dart';
import 'mosque_service.dart';

class MosqueCheckResult {
  const MosqueCheckResult({
    this.atMosque = false,
    this.mosque,
    this.nearest,
    this.alreadyDone = false,
    this.xpGained = 0,
    this.celebratedNow = false,
    required this.message,
  });

  final bool atMosque;
  final Mosque? mosque;
  final Mosque? nearest;
  final bool alreadyDone;

  /// Tambahan XP dari pemeriksaan ini (termasuk bonus 5/5 bila baru lengkap).
  final int xpGained;
  final bool celebratedNow;
  final String message;

  MosqueCheckResult copyWith({int? xpGained, bool? celebratedNow}) =>
      MosqueCheckResult(
        atMosque: atMosque,
        mosque: mosque,
        nearest: nearest,
        alreadyDone: alreadyDone,
        xpGained: xpGained ?? this.xpGained,
        celebratedNow: celebratedNow ?? this.celebratedNow,
        message: message,
      );
}

/// Aturan murni deteksi masjid pada waktu shalat wajib.
class MosqueCheck {
  MosqueCheck._();

  static const int followUpMinutes = 10;

  /// Rentang pemeriksaan tiap shalat wajib: dari adzan sampai Ba'diyah (bila
  /// ada) selesai. Subuh 20 mnt, Dzuhur 35 mnt, Jumat 30 mnt, Ashar 25 mnt,
  /// Maghrib 20 mnt, Isya 30 mnt.
  static int windowMinutes(PrayerKind kind, bool isFriday) => switch (kind) {
        PrayerKind.fajr => 20,
        PrayerKind.dhuhr => isFriday ? 30 : 35,
        PrayerKind.asr => 25,
        PrayerKind.maghrib => 20,
        PrayerKind.isha => 30,
        _ => 20,
      };

  /// Menit-menit pemeriksaan dalam rentang itu: tepat adzan, 10 menit
  /// sesudahnya (setelah iqamah), dan 3 menit sebelum rentang berakhir.
  static List<int> checkOffsetsMinutes(PrayerKind kind, bool isFriday) {
    final window = windowMinutes(kind, isFriday);
    final last = (window - 3) < followUpMinutes ? followUpMinutes : (window - 3);
    final offsets = <int>{0, followUpMinutes, last}.toList()..sort();
    return offsets;
  }

  static int windowEndMillis(
    PrayerKind kind,
    bool isFriday,
    int triggerMillis,
  ) =>
      triggerMillis + windowMinutes(kind, isFriday) * 60000;

  static PrayerKind? prayerKindFromReminderId(String reminderId) {
    if (!reminderId.startsWith('wajib_')) return null;
    // 'wajib_ashar' dipertahankan sebagai alias kompatibilitas data lama.
    if (reminderId.startsWith('wajib_ashar') ||
        reminderId.startsWith('wajib_asr')) {
      return PrayerKind.asr;
    }
    for (final kind in ProgressStore.wajib) {
      if (reminderId.startsWith('wajib_${kind.name}')) return kind;
    }
    return null;
  }

  /// Offset pemeriksaan berikutnya setelah [afterOffsetMinutes], atau null
  /// bila rentang selesai.
  static int? nextOffsetAfter(
    PrayerKind kind,
    bool isFriday,
    int afterOffsetMinutes,
  ) {
    for (final offset in checkOffsetsMinutes(kind, isFriday)) {
      if (offset > afterOffsetMinutes) return offset;
    }
    return null;
  }
}

/// Eksekusi pemeriksaan “sedang berada di masjid” (iOS/Android).
///
/// Lokasi hanya dibaca satu kali per pemeriksaan: last-known segar (< 10
/// menit) dipakai langsung, selain itu satu fix GPS dengan batas waktu.
/// Tidak ada pelacakan berkesinambungan dan tidak ada lokasi yang disimpan
/// selain nama masjid hasil deteksi pada jurnal harian.
class MosqueCheckService {
  MosqueCheckService._();

  static Future<MosqueCheckResult> checkAtPrayer({
    required SettingsStore store,
    required ProgressStore progress,
    required PrayerKind kind,
    required int dayStart,
  }) async {
    if (!store.mosqueCheckEnabled) {
      return const MosqueCheckResult(
        message: 'Deteksi masjid saat shalat nonaktif.',
      );
    }
    if (!await LocationService.hasPermission() &&
        !await LocationService.hasBackgroundPermission()) {
      return const MosqueCheckResult(
        message:
            'Izin lokasi untuk deteksi masjid belum diberikan. Buka Pengaturan → Masjid & Nilai.',
      );
    }
    return _check(
      store: store,
      progress: progress,
      kind: kind,
      dayStart: dayStart,
    );
  }

  static Future<MosqueCheckResult> checkNow({
    required SettingsStore store,
    required ProgressStore progress,
    required PrayerKind kind,
    required int dayStart,
  }) async {
    if (!await LocationService.hasPermission()) {
      return const MosqueCheckResult(
        message: 'Izinkan lokasi terlebih dahulu, lalu ketuk lagi.',
      );
    }
    return _check(
      store: store,
      progress: progress,
      kind: kind,
      dayStart: dayStart,
    );
  }

  static Future<MosqueCheckResult> _check({
    required SettingsStore store,
    required ProgressStore progress,
    required PrayerKind kind,
    required int dayStart,
  }) async {
    final position = await _obtainLocation();
    if (position == null) {
      return const MosqueCheckResult(
        message: 'Lokasi belum tersedia. Pastikan GPS menyala lalu coba lagi.',
      );
    }

    Mosque? nearest;
    try {
      nearest = await MosqueFinder.nearest(
        position.latitude,
        position.longitude,
      );
    } catch (_) {
      nearest = null;
    }
    if (nearest == null) {
      return const MosqueCheckResult(
        message:
            'Masjid terdekat tidak dapat dicari. Periksa internet, atau catat shalat secara manual.',
      );
    }

    final label = kind.label;
    if (nearest.distanceMeters > MosqueFinder.atMosqueRadiusMeters) {
      return MosqueCheckResult(
        nearest: nearest,
        message: '$label: masjid terdekat ${nearest.name} berjarak '
            '${MosqueFinder.formatDistance(nearest.distanceMeters)}. '
            'Catat shalat secara manual bila sudah menunaikannya.',
      );
    }

    final dayKey = ProgressStore.dayKey(dayStart, store.timeZone);
    final alreadyDone = progress.isDone(dayKey, kind);
    progress.markDone(dayKey, kind);
    var gained = progress.awardXp(
      dayKey,
      kind,
      ProgressStore.xpMosque,
      mosqueName: nearest.name,
    );
    final celebrated = progress.celebrateIfComplete(dayKey);
    if (celebrated) gained += ProgressStore.xpDailyBonus;

    final message = gained > 0 && celebrated
        ? 'Masya Allah! $label di ${nearest.name} tercatat (+$gained XP, termasuk bonus lengkap hari ini).'
        : gained > 0
            ? 'Terdeteksi di ${nearest.name}. $label tercatat (+$gained XP).'
            : alreadyDone
                ? 'Anda sudah tercatat di ${nearest.name} untuk $label. Barakallahu lakum.'
                : 'Anda berada di ${nearest.name}. $label tercatat.';
    return MosqueCheckResult(
      atMosque: true,
      mosque: nearest,
      nearest: nearest,
      alreadyDone: alreadyDone,
      xpGained: gained,
      celebratedNow: celebrated,
      message: message,
    );
  }

  static Future<Position?> _obtainLocation() async {
    final now = DateTime.now();
    final lastKnown = await LocationService.lastKnown(
      const Duration(minutes: 30),
    );
    if (lastKnown != null &&
        now.difference(lastKnown.timestamp).inMinutes <= 10) {
      return lastKnown;
    }
    final fresh = await LocationService.getPosition(
      timeout: const Duration(seconds: 8),
    );
    return fresh ?? lastKnown;
  }
}

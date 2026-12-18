import 'dart:convert';

import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:permission_handler/permission_handler.dart';
import 'package:timezone/timezone.dart' as tz;

import '../data/location_details.dart';
import '../data/settings_store.dart';
import 'mosque_service.dart';

/// Penyegar lokasi otomatis saat aplikasi dibuka.
///
/// Aturan performa (agar GPS tidak menyala terus):
/// - hanya berjalan bila mode lokasi otomatis aktif dan izin sudah diberikan;
/// - memakai last-known location bila usianya < 10 menit (tanpa menyalakan GPS);
/// - permintaan fix baru dibatasi satu kali per 3 menit;
/// - batas tunggu fix 6 detik, lalu kembali memakai last-known (< 24 jam);
/// - jadwal alarm hanya disusun ulang jika koordinat berubah > 1 km atau zona
///   waktu berubah;
/// - pembacaan nama negara/provinsi/kota dibatasi 8 detik dan di-cache 30 hari.
class LocationService {
  LocationService._();

  static const int minAttemptIntervalMs = 3 * 60 * 1000;
  static const int lastKnownFreshMs = 10 * 60 * 1000;
  static const int lastKnownUsableMs = 24 * 60 * 60 * 1000;
  static const Duration fixTimeout = Duration(seconds: 6);
  static const double minDistanceMeters = 1000;
  static const int detailsMaxAgeMs = 30 * 24 * 60 * 60 * 1000;

  static Future<bool> hasPermission() async {
    try {
      if (await Permission.location.isGranted) return true;
      return await Permission.locationWhenInUse.isGranted;
    } catch (_) {
      return false;
    }
  }

  /// Izin membaca lokasi saat aplikasi di latar belakang (deteksi masjid).
  static Future<bool> hasBackgroundPermission() async {
    try {
      return await Permission.locationAlways.isGranted;
    } catch (_) {
      return false;
    }
  }

  static Future<tz.Location> currentTimeZone() async {
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      return tz.getLocation(info.identifier);
    } catch (_) {
      return tz.local;
    }
  }

  static Future<Position?> getPosition({
    Duration timeout = fixTimeout,
  }) async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return null;
      return await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: timeout,
        ),
      );
    } catch (_) {
      return null;
    }
  }

  static Future<Position?> lastKnown(Duration maxAge) async {
    try {
      final position = await Geolocator.getLastKnownPosition();
      if (position == null) return null;
      final age = DateTime.now().difference(position.timestamp);
      if (age.isNegative || age > maxAge) return null;
      return position;
    } catch (_) {
      return null;
    }
  }

  /// Dipanggil saat aplikasi kembali terbuka. Mengembalikan true bila
  /// koordinat/zona waktu berubah sehingga alarm perlu disusun ulang.
  static Future<bool> refreshIfNeeded(SettingsStore store) async {
    if (!store.autoLocation) return false;
    if (!await hasPermission()) return false;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - store.lastLocationAttemptAt < minAttemptIntervalMs) return false;

    store.markLocationAttempt(now);
    final known = await lastKnown(const Duration(hours: 24));
    Position? chosen;
    if (known != null &&
        now - known.timestamp.millisecondsSinceEpoch <= lastKnownFreshMs) {
      chosen = known;
    } else {
      chosen = await getPosition() ?? known;
    }
    if (chosen == null) return false;
    return _apply(store, chosen, now);
  }

  /// Dipakai saat pengguna menekan tombol lokasi. Selalu meminta fix baru
  /// (maks. 6 detik) dan mengembalikan pesan yang siap ditampilkan.
  static Future<String> refreshNow(SettingsStore store) async {
    if (!await hasPermission()) {
      return 'Izin lokasi belum diberikan. Pilih kota secara manual atau izinkan akses lokasi.';
    }
    bool serviceEnabled;
    try {
      serviceEnabled = await Geolocator.isLocationServiceEnabled();
    } catch (_) {
      serviceEnabled = false;
    }
    if (!serviceEnabled) {
      return 'Layanan lokasi tidak tersedia di perangkat ini.';
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    store.markLocationAttempt(now);
    final known = await lastKnown(const Duration(hours: 24));
    final position = await getPosition() ?? known;
    if (position == null) {
      return 'GPS aktif, tetapi lokasi belum tersedia. Pastikan GPS menyala lalu coba lagi.';
    }
    await _apply(store, position, now, force: true);
    if (store.locationDetails().hasArea) {
      return 'Lokasi diperbarui: ${store.areaLine(includeDistrict: true)}.';
    }
    return 'Koordinat diperbarui. Nama negara/provinsi belum terbaca — sambungkan internet agar detail wilayah muncul.';
  }

  static Future<bool> _apply(
    SettingsStore store,
    Position position,
    int now, {
    bool force = false,
  }) async {
    final zone = await currentTimeZone();
    final distance = MosqueFinder.haversineMeters(
      store.latitude,
      store.longitude,
      position.latitude,
      position.longitude,
    );
    final moved = store.timeZoneId != zone.name || distance >= minDistanceMeters;
    final updateCoordinates = force || moved;
    final currentDetails = store.locationDetails();
    final detailsStale = !currentDetails.hasArea ||
        now - currentDetails.resolvedAt > detailsMaxAgeMs;
    final needsDetails = detailsStale || moved;

    if (!updateCoordinates && !needsDetails) return false;

    LocationDetails? details;
    if (needsDetails) {
      details = await reverseGeocode(position.latitude, position.longitude);
    }

    if (updateCoordinates) {
      store.setGpsLocation(
        position.latitude,
        position.longitude,
        zone,
        details: details,
      );
    } else if (details != null) {
      store.setLocationDetails(details);
    }
    return updateCoordinates;
  }

  /// Koordinat → negara, provinsi, kota/kabupaten, kecamatan (Nominatim).
  /// Dibatasi 8 detik; bila offline, aplikasi tetap memakai koordinat.
  static Future<LocationDetails?> reverseGeocode(
    double latitude,
    double longitude,
  ) async {
    try {
      final uri = Uri.https(
        'nominatim.openstreetmap.org',
        '/reverse',
        <String, String>{
          'format': 'jsonv2',
          'lat': latitude.toString(),
          'lon': longitude.toString(),
          'accept-language': 'id',
          'zoom': '16',
        },
      );
      final response = await http.get(
        uri,
        headers: const <String, String>{
          'User-Agent': 'PengingatSholat/1.3.5 (Flutter port)',
          'Accept': 'application/json',
        },
      ).timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return null;
      final decoded = jsonDecode(response.body);
      if (decoded is! Map) return null;
      final address = decoded['address'] is Map
          ? decoded['address'] as Map
          : const <dynamic, dynamic>{};
      String text(Object? value) => value?.toString().trim() ?? '';
      String firstNonBlank(List<Object?> values) {
        for (final value in values) {
          final t = text(value);
          if (t.isNotEmpty) return t;
        }
        return '';
      }

      final city = firstNonBlank(<Object?>[
        address['city'],
        address['town'],
        address['village'],
        address['municipality'],
        address['county'],
        address['state_district'],
      ]);
      var district = firstNonBlank(<Object?>[
        address['suburb'],
        address['city_district'],
        address['neighbourhood'],
      ]);
      if (district.toLowerCase() == city.toLowerCase()) district = '';

      return LocationDetails(
        countryCode: text(address['country_code']).toUpperCase(),
        countryName: text(address['country']),
        province: firstNonBlank(<Object?>[
          address['state'],
          address['region'],
          address['county'],
        ]),
        city: city,
        district: district,
        fullAddress: text(decoded['display_name']),
        resolvedAt: DateTime.now().millisecondsSinceEpoch,
      );
    } catch (_) {
      return null;
    }
  }
}

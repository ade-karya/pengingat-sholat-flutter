import 'dart:convert';
import 'dart:math' as math;

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class Mosque {
  const Mosque({
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.distanceMeters,
  });

  final String name;
  final double latitude;
  final double longitude;

  /// Jarak dari titik acuan pencarian, dalam meter.
  final double distanceMeters;

  Mosque copyWith({double? distanceMeters}) => Mosque(
        name: name,
        latitude: latitude,
        longitude: longitude,
        distanceMeters: distanceMeters ?? this.distanceMeters,
      );
}

/// Pencari masjid terdekat dari OpenStreetMap (Overpass API).
///
/// Hanya dipanggil pada pemeriksaan eksplisit: tombol “Saya di masjid
/// sekarang”, atau — bila pengguna mengaktifkan deteksi masjid — pada waktu
/// shalat wajib. Hasil disimpan di perangkat selama 30 hari (dan dipakai ulang
/// selama pengguna berada dalam 500 m dari titik pusat cache).
class MosqueFinder {
  MosqueFinder._();

  /// Radius pencarian masjid di sekitar pengguna.
  static const int searchRadiusMeters = 1000;

  /// Pengguna dianggap “di masjid” bila berada dalam jarak ini.
  static const double atMosqueRadiusMeters = 250;

  static const String overpassUrl =
      'https://overpass-api.de/api/interpreter';
  static const int cacheMaxAgeMs = 30 * 24 * 60 * 60 * 1000;
  static const double cacheReuseDistanceMeters = 500;

  // Plugin shared_preferences menyimpan semua kunci dalam satu berkas, jadi
  // cache memakai prefiks (padanan berkas "pengingat_sholat_mosques").
  static const String _cacheKey = 'mosques_cache_json';

  static Future<Mosque?> nearest(double latitude, double longitude) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final prefs = await SharedPreferences.getInstance();
    final cache = _readCache(prefs);
    final cacheUsable = cache != null &&
        now - cache.fetchedAt >= 0 &&
        now - cache.fetchedAt <= cacheMaxAgeMs &&
        haversineMeters(cache.centerLat, cache.centerLng, latitude, longitude) <=
            cacheReuseDistanceMeters;

    List<Mosque> mosques;
    if (cacheUsable) {
      mosques = cache.mosques;
    } else {
      try {
        final fetched = await fetch(latitude, longitude);
        if (fetched.isNotEmpty) {
          await _saveCache(prefs, latitude, longitude, now, fetched);
        }
        mosques = fetched;
      } catch (_) {
        mosques = cache?.mosques ?? const <Mosque>[];
      }
    }

    Mosque? nearest;
    var nearestDistance = double.infinity;
    for (final mosque in mosques) {
      final distance =
          haversineMeters(latitude, longitude, mosque.latitude, mosque.longitude);
      if (distance < nearestDistance) {
        nearestDistance = distance;
        nearest = mosque.copyWith(distanceMeters: distance);
      }
    }
    return nearest;
  }

  static Future<List<Mosque>> fetch(double latitude, double longitude) async {
    final around = '$searchRadiusMeters,'
        '${latitude.toStringAsFixed(6)},${longitude.toStringAsFixed(6)}';
    final query = '[out:json][timeout:15];('
        'node["amenity"="place_of_worship"]["religion"="muslim"](around:$around);'
        'way["amenity"="place_of_worship"]["religion"="muslim"](around:$around);'
        'relation["amenity"="place_of_worship"]["religion"="muslim"](around:$around);'
        'node["building"="mosque"](around:$around);'
        'way["building"="mosque"](around:$around);'
        ');out center tags;';
    final response = await http
        .post(
          Uri.parse(overpassUrl),
          headers: const <String, String>{
            'Content-Type': 'application/x-www-form-urlencoded',
            'Accept': 'application/json',
            'User-Agent': 'PengingatSholat/1.3.0 (mosque-check; Flutter)',
          },
          body: 'data=${Uri.encodeQueryComponent(query)}',
        )
        .timeout(const Duration(seconds: 15));
    if (response.statusCode < 200 || response.statusCode > 299) {
      throw http.ClientException('Overpass HTTP ${response.statusCode}');
    }
    return parseOverpass(response.body, latitude, longitude);
  }

  /// Parser murni (tanpa platform) agar bisa diuji.
  static List<Mosque> parseOverpass(
    String jsonText,
    double centerLat,
    double centerLng,
  ) {
    Object? decoded;
    try {
      decoded = jsonDecode(jsonText);
    } catch (_) {
      return const <Mosque>[];
    }
    if (decoded is! Map) return const <Mosque>[];
    final elements = decoded['elements'];
    if (elements is! List) return const <Mosque>[];

    final result = <Mosque>[];
    for (final element in elements) {
      if (element is! Map) continue;
      double? lat;
      double? lng;
      if (element.containsKey('lat')) {
        lat = _toDouble(element['lat']);
      } else if (element['center'] is Map) {
        lat = _toDouble((element['center'] as Map)['lat']);
      }
      if (element.containsKey('lon')) {
        lng = _toDouble(element['lon']);
      } else if (element['center'] is Map) {
        lng = _toDouble((element['center'] as Map)['lon']);
      }
      if (lat == null ||
          lng == null ||
          lat == 0.0 ||
          lng == 0.0 ||
          lat.isNaN ||
          lng.isNaN) {
        continue;
      }

      final tags =
          element['tags'] is Map ? element['tags'] as Map : const <dynamic, dynamic>{};
      final building = (tags['building'] ?? '').toString();
      final amenity = (tags['amenity'] ?? '').toString();
      final religion = (tags['religion'] ?? '').toString();
      final isMosque = building == 'mosque' ||
          (amenity == 'place_of_worship' &&
              (religion.isEmpty || religion == 'muslim' || religion == 'islam'));
      if (!isMosque) continue;

      final distance = haversineMeters(centerLat, centerLng, lat, lng);
      if (distance > searchRadiusMeters + 50) continue;

      var name = (tags['name'] ?? '').toString().trim();
      if (name.isEmpty) {
        final street = (tags['addr:street'] ?? '').toString().trim();
        name = street.isNotEmpty ? 'Masjid di $street' : 'Masjid';
      }
      result.add(
        Mosque(
          name: name,
          latitude: lat,
          longitude: lng,
          distanceMeters: distance,
        ),
      );
    }

    result.sort((a, b) => a.distanceMeters.compareTo(b.distanceMeters));
    final seen = <String>{};
    final distinct = <Mosque>[];
    for (final mosque in result) {
      final key = '${mosque.name.toLowerCase()}|'
          '${mosque.latitude.toStringAsFixed(4)}|'
          '${mosque.longitude.toStringAsFixed(4)}';
      if (seen.add(key)) distinct.add(mosque);
    }
    return distinct;
  }

  static double haversineMeters(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    const earthRadiusMeters = 6371000.0;
    final dLat = (lat2 - lat1) * math.pi / 180.0;
    final dLng = (lng2 - lng1) * math.pi / 180.0;
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1 * math.pi / 180.0) *
            math.cos(lat2 * math.pi / 180.0) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadiusMeters * c;
  }

  // ------------------------------------------------------------------ cache

  static _MosqueCache? _readCache(SharedPreferences prefs) {
    final text = prefs.getString(_cacheKey);
    if (text == null) return null;
    try {
      final root = jsonDecode(text);
      if (root is! Map) return null;
      final mosques = <Mosque>[];
      final array = root['mosques'];
      if (array is List) {
        for (final item in array) {
          if (item is! Map) continue;
          mosques.add(
            Mosque(
              name: (item['name'] ?? 'Masjid').toString(),
              latitude: _toDouble(item['lat']) ?? 0,
              longitude: _toDouble(item['lng']) ?? 0,
              distanceMeters: 0,
            ),
          );
        }
      }
      return _MosqueCache(
        centerLat: _toDouble(root['lat']) ?? 0,
        centerLng: _toDouble(root['lng']) ?? 0,
        fetchedAt: (root['at'] as num?)?.toInt() ?? 0,
        mosques: mosques,
      );
    } catch (_) {
      return null;
    }
  }

  static Future<void> _saveCache(
    SharedPreferences prefs,
    double lat,
    double lng,
    int at,
    List<Mosque> mosques,
  ) async {
    final root = <String, dynamic>{
      'lat': lat,
      'lng': lng,
      'at': at,
      'mosques': mosques
          .map((m) => <String, dynamic>{
                'name': m.name,
                'lat': m.latitude,
                'lng': m.longitude,
              })
          .toList(),
    };
    await prefs.setString(_cacheKey, jsonEncode(root));
  }

  static double? _toDouble(Object? value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }

  /// Menampilkan jarak secara manusiawi (m atau km, desimal koma ala Indonesia).
  static String formatDistance(double meters) {
    if (meters < 950) return '${meters.toInt()} m';
    return '${(meters / 1000).toStringAsFixed(1).replaceAll('.', ',')} km';
  }
}

class _MosqueCache {
  const _MosqueCache({
    required this.centerLat,
    required this.centerLng,
    required this.fetchedAt,
    required this.mosques,
  });

  final double centerLat;
  final double centerLng;
  final int fetchedAt;
  final List<Mosque> mosques;
}

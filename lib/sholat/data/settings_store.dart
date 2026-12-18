import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

import 'cities.dart';
import 'location_details.dart';
import 'prayer_calculator.dart';
import 'prayer_models.dart';
import 'sunnah_data.dart';

/// Seluruh pengaturan disimpan lokal di SharedPreferences (offline, tanpa akun).
/// [SettingsStore] adalah [ChangeNotifier] agar UI langsung reaktif terhadap
/// perubahan.
class SettingsStore extends ChangeNotifier {
  SettingsStore._(this._prefs) {
    _readFromPrefs();
  }

  void _readFromPrefs() {
    cityName = _prefs.getString('city') ?? 'Jakarta';
    latitude = _readDouble('lat', -6.2088);
    longitude = _readDouble('lng', 106.8456);
    timeZoneId = _prefs.getString('tz') ?? 'Asia/Jakarta';
    isGps = _prefs.getBool('gps') ?? false;

    // Detail wilayah hasil GPS. Untuk pengguna lama yang memilih kota manual,
    // nilai awal diambil dari daftar kota agar kode negara/provinsi langsung terisi.
    final seedCity = isGps ? null : Cities.find(cityName);
    countryCode =
        _prefs.getString('loc_country_code') ?? seedCity?.countryCode ?? '';
    countryName =
        _prefs.getString('loc_country_name') ?? seedCity?.countryName ?? '';
    province = _prefs.getString('loc_province') ?? seedCity?.province ?? '';
    cityDetail = _prefs.getString('loc_city') ?? seedCity?.name ?? '';
    district = _prefs.getString('loc_district') ?? '';
    locationResolvedAt = _prefs.getInt('loc_resolved_at') ?? 0;

    autoLocation = _prefs.containsKey('autoLocation')
        ? (_prefs.getBool('autoLocation') ?? true)
        // Migrasi v1.2.0: pengguna yang sudah memilih kota manual tidak
        // langsung ditimpa GPS; pengguna baru memakai mode otomatis.
        : (!_prefs.containsKey('city') || isGps);

    lastLocationAttemptAt = _prefs.getInt('lastLocationAttempt') ?? 0;
    mosqueCheckEnabled = _prefs.getBool('mosqueCheck') ?? false;

    method = CalculationMethod.values.firstWhere(
      (m) => m.name == (_prefs.getString('method') ?? ''),
      orElse: () => CalculationMethod.kemenag,
    );
    madhab = Madhab.values.firstWhere(
      (m) => m.name == (_prefs.getString('madhab') ?? ''),
      orElse: () => Madhab.shafii,
    );
    ikhtiyatMinutes = _prefs.getInt('ikhtiyat') ?? 2;
    preReminderMinutes = _prefs.getInt('preReminder') ?? 10;
    tahajjudOffsetMinutes = _prefs.getInt('tahajjudOffset') ?? 0;
    soundEnabled = _prefs.getBool('sound') ?? true;
    vibrateEnabled = _prefs.getBool('vibrate') ?? true;

    _wajibState.clear();
    for (final kind in _wajibKinds) {
      _wajibState[kind] = _prefs.getBool('wajib_${kind.name}') ?? true;
    }
    _sunnahState.clear();
    for (final info in SunnahInfo.allScheduled) {
      _sunnahState[info.id] =
          _prefs.getBool('sunnah_${info.id}') ?? defaultSunnah(info.id);
    }
  }

  /// Baca ulang dari disk (mis. setelah tugas latar mengubah data) lalu
  /// bangunkan pendengar.
  Future<void> reload() async {
    await _prefs.reload();
    _readFromPrefs();
    notifyListeners();
  }

  static Future<SettingsStore> create() async =>
      SettingsStore._(await SharedPreferences.getInstance());

  final SharedPreferences _prefs;

  late String cityName;
  late double latitude;
  late double longitude;
  late String timeZoneId;
  late bool isGps;
  late String countryCode;
  late String countryName;
  late String province;
  late String cityDetail;
  late String district;
  late int locationResolvedAt;

  /// Mode lokasi otomatis: saat aplikasi dibuka, lokasi GPS disegarkan dengan
  /// jeda aman. Memilih kota secara manual akan mematikan mode ini.
  late bool autoLocation;
  late int lastLocationAttemptAt;

  /// Deteksi masjid pada waktu shalat wajib (opt-in, bawaan mati).
  late bool mosqueCheckEnabled;

  late CalculationMethod method;
  late Madhab madhab;
  late int ikhtiyatMinutes;
  late int preReminderMinutes;
  late int tahajjudOffsetMinutes;
  late bool soundEnabled;
  late bool vibrateEnabled;

  final Map<PrayerKind, bool> _wajibState = <PrayerKind, bool>{};
  final Map<String, bool> _sunnahState = <String, bool>{};

  static const List<PrayerKind> _wajibKinds = <PrayerKind>[
    PrayerKind.fajr,
    PrayerKind.dhuhr,
    PrayerKind.asr,
    PrayerKind.maghrib,
    PrayerKind.isha,
  ];

  bool isWajibEnabled(PrayerKind kind) => _wajibState[kind] ?? true;

  bool isSunnahEnabled(String id) => _sunnahState[id] ?? defaultSunnah(id);

  double _readDouble(String key, double fallback) {
    final value = _prefs.get(key);
    if (value is num) return value.toDouble();
    return fallback;
  }

  tz.Location get timeZone {
    try {
      return tz.getLocation(timeZoneId);
    } catch (_) {
      return tz.UTC;
    }
  }

  PrayerTimes prayerTimesFor(int dateMillis) => PrayerCalculator.compute(
        date: DateTime.fromMillisecondsSinceEpoch(dateMillis),
        latitude: latitude,
        longitude: longitude,
        timeZone: timeZone,
        method: method,
        madhab: madhab,
        ikhtiyatMinutes: ikhtiyatMinutes,
      );

  void setCity(City city) {
    cityName = city.name;
    latitude = city.latitude;
    longitude = city.longitude;
    timeZoneId = city.timeZoneId;
    isGps = false;
    autoLocation = false;
    final details = LocationDetails.forCity(city);
    _applyDetailsToState(details);
    _prefs
      ..setString('city', city.name)
      ..setDouble('lat', city.latitude)
      ..setDouble('lng', city.longitude)
      ..setString('tz', city.timeZoneId)
      ..setBool('gps', false)
      ..setBool('autoLocation', false);
    _putDetails(details);
    notifyListeners();
  }

  /// Menyimpan koordinat GPS. Bila [details] tersedia (hasil reverse
  /// geocoding), nama kota, provinsi, dan negara langsung diisi; bila tidak,
  /// label netral dipakai sampai pembacaan wilayah berhasil.
  void setGpsLocation(
    double lat,
    double lng,
    tz.Location zone, {
    LocationDetails? details,
  }) {
    latitude = lat;
    longitude = lng;
    timeZoneId = zone.name;
    isGps = true;
    autoLocation = true;
    final resolved = (details != null && details.hasArea) ? details : null;
    if (resolved != null) {
      cityName = resolved.city.trim().isNotEmpty
          ? resolved.city
          : resolved.province.trim().isNotEmpty
              ? resolved.province
              : resolved.countryName.trim().isNotEmpty
                  ? resolved.countryName
                  : 'Lokasi saya (GPS)';
      _applyDetailsToState(resolved);
    } else {
      cityName = 'Lokasi saya (GPS)';
      _clearDetailsState();
    }
    _prefs
      ..setString('city', cityName)
      ..setDouble('lat', lat)
      ..setDouble('lng', lng)
      ..setString('tz', zone.name)
      ..setBool('gps', true)
      ..setBool('autoLocation', true);
    if (resolved != null) {
      _putDetails(resolved);
    } else {
      _removeDetails();
    }
    notifyListeners();
  }

  /// Dipakai saat wilayah berhasil dibaca tanpa perlu mengubah koordinat.
  void setLocationDetails(LocationDetails details) {
    if (!details.hasArea) return;
    _applyDetailsToState(details);
    if (isGps && details.city.trim().isNotEmpty) cityName = details.city;
    _prefs.setString('city', cityName);
    _putDetails(details);
    notifyListeners();
  }

  void updateAutoLocation(bool enabled) {
    autoLocation = enabled;
    _prefs.setBool('autoLocation', enabled);
    notifyListeners();
  }

  void updateMosqueCheckEnabled(bool enabled) {
    mosqueCheckEnabled = enabled;
    _prefs.setBool('mosqueCheck', enabled);
    notifyListeners();
  }

  LocationDetails locationDetails() => LocationDetails(
        countryCode: countryCode,
        countryName: countryName,
        province: province,
        city: cityDetail,
        district: district,
        resolvedAt: locationResolvedAt,
      );

  /// Baris ringkas untuk header: "Kota Bandung, Jawa Barat, Indonesia".
  String areaLine({bool includeDistrict = false}) {
    final line = locationDetails().areaLine(includeDistrict: includeDistrict);
    return line.isNotEmpty ? line : cityName;
  }

  String countryLabel() {
    final label = locationDetails().countryLabel();
    return label.isNotEmpty ? label : countryName;
  }

  void _applyDetailsToState(LocationDetails details) {
    countryCode = details.countryCode;
    countryName = details.countryName;
    province = details.province;
    cityDetail = details.city;
    district = details.district;
    locationResolvedAt = details.resolvedAt;
  }

  void _clearDetailsState() {
    countryCode = '';
    countryName = '';
    province = '';
    cityDetail = '';
    district = '';
    locationResolvedAt = 0;
  }

  void _putDetails(LocationDetails details) {
    _prefs
      ..setString('loc_country_code', details.countryCode)
      ..setString('loc_country_name', details.countryName)
      ..setString('loc_province', details.province)
      ..setString('loc_city', details.city)
      ..setString('loc_district', details.district)
      ..setInt('loc_resolved_at', details.resolvedAt);
  }

  void _removeDetails() {
    _prefs
      ..remove('loc_country_code')
      ..remove('loc_country_name')
      ..remove('loc_province')
      ..remove('loc_city')
      ..remove('loc_district')
      ..remove('loc_resolved_at');
  }

  void markLocationAttempt(int at) {
    lastLocationAttemptAt = at;
    _prefs.setInt('lastLocationAttempt', at);
  }

  void updateMethod(CalculationMethod m) {
    method = m;
    // Ikhtiyat 2 menit adalah kelaziman jadwal Kemenag; metode lain bawaan 0.
    ikhtiyatMinutes = m == CalculationMethod.kemenag ? 2 : 0;
    _prefs
      ..setString('method', m.name)
      ..setInt('ikhtiyat', ikhtiyatMinutes);
    notifyListeners();
  }

  void updateMadhab(Madhab m) {
    madhab = m;
    _prefs.setString('madhab', m.name);
    notifyListeners();
  }

  void setIkhtiyat(int minutes) {
    ikhtiyatMinutes = minutes;
    _prefs.setInt('ikhtiyat', minutes);
    notifyListeners();
  }

  void setPreReminder(int minutes) {
    preReminderMinutes = minutes;
    _prefs.setInt('preReminder', minutes);
    notifyListeners();
  }

  void updateTahajjudOffset(int minutes) {
    tahajjudOffsetMinutes = minutes;
    _prefs.setInt('tahajjudOffset', minutes);
    notifyListeners();
  }

  void setSound(bool enabled) {
    soundEnabled = enabled;
    _prefs.setBool('sound', enabled);
    notifyListeners();
  }

  void setVibrate(bool enabled) {
    vibrateEnabled = enabled;
    _prefs.setBool('vibrate', enabled);
    notifyListeners();
  }

  void setWajibEnabled(PrayerKind kind, bool enabled) {
    _wajibState[kind] = enabled;
    _prefs.setBool('wajib_${kind.name}', enabled);
    notifyListeners();
  }

  void setSunnahEnabled(String id, bool enabled) {
    _sunnahState[id] = enabled;
    _prefs.setBool('sunnah_$id', enabled);
    notifyListeners();
  }

  static bool defaultSunnah(String id) => switch (id) {
        // Rawatib mu'akkad + Dhuha + Witir: aktif secara bawaan.
        'qabliyah_subuh' ||
        'qabliyah_dhuhr' ||
        'badiyah_dhuhr' ||
        'badiyah_jumat' ||
        'badiyah_maghrib' ||
        'badiyah_isya' ||
        'dhuha' ||
        'witir' =>
          true,
        // Ghairu mu'akkad & yang membutuhkan kesiapan khusus: bawaan mati.
        _ => false,
      };
}

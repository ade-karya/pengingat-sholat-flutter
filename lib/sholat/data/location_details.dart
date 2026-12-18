import '../data/cities.dart';

/// Hasil pembacaan lokasi terbalik (reverse geocoding) dalam bentuk yang
/// ringkas dan netral bahasa. Nama negara/provinsi/kota mengikuti bahasa
/// perangkat, sedangkan kode negara selalu ISO 3166-1 alpha-2.
class LocationDetails {
  const LocationDetails({
    this.countryCode = '',
    this.countryName = '',
    this.province = '',
    this.city = '',
    this.district = '',
    this.fullAddress = '',
    this.resolvedAt = 0,
  });

  final String countryCode;
  final String countryName;
  final String province;
  final String city;
  final String district;
  final String fullAddress;
  final int resolvedAt;

  bool get hasArea =>
      countryName.trim().isNotEmpty ||
      province.trim().isNotEmpty ||
      city.trim().isNotEmpty;

  /// Contoh: "Kec. Coblong, Kota Bandung, Jawa Barat, Indonesia".
  String areaLine({bool includeDistrict = true}) {
    final parts = <String>[
      if (includeDistrict) district,
      city,
      province,
      countryName,
    ];
    return _distinct(parts).join(', ');
  }

  String countryLabel() {
    final code = countryCode.trim().toUpperCase();
    final name = countryName.trim();
    if (code.isEmpty) return name;
    if (name.isEmpty) return code;
    return '$code · $name';
  }

  List<String> _distinct(List<String> values) {
    final seen = <String>{};
    final result = <String>[];
    for (final value in values) {
      final trimmed = value.trim();
      if (trimmed.isEmpty) continue;
      if (seen.add(trimmed.toLowerCase())) result.add(trimmed);
    }
    return result;
  }

  factory LocationDetails.forCity(City city, {int? now}) => LocationDetails(
        countryCode: city.countryCode,
        countryName: city.countryName,
        province: city.province,
        city: city.name,
        resolvedAt: now ?? DateTime.now().millisecondsSinceEpoch,
      );

  LocationDetails copyWith({
    String? countryCode,
    String? countryName,
    String? province,
    String? city,
    String? district,
    String? fullAddress,
    int? resolvedAt,
  }) =>
      LocationDetails(
        countryCode: countryCode ?? this.countryCode,
        countryName: countryName ?? this.countryName,
        province: province ?? this.province,
        city: city ?? this.city,
        district: district ?? this.district,
        fullAddress: fullAddress ?? this.fullAddress,
        resolvedAt: resolvedAt ?? this.resolvedAt,
      );
}

/// Bendera dari kode ISO alpha-2; aman bila emoji tidak didukung font.
String countryFlag(String code) {
  final normalized = code.trim().toUpperCase();
  if (normalized.length != 2) return '';
  final units = <int>[];
  for (final rune in normalized.runes) {
    if (rune < 0x41 || rune > 0x5A) return '';
    units.add(0x1F1E6 + (rune - 0x41));
  }
  return String.fromCharCodes(units);
}

/// Kota-kota Indonesia (koordinat pusat kota, perkiraan) dan beberapa kota
/// besar dunia sebagai pintu darurat bila GPS tidak dapat dipakai. Zona waktu
/// mengikuti wilayah masing-masing.
class City {
  const City(
    this.name,
    this.province,
    this.latitude,
    this.longitude,
    this.timeZoneId, {
    this.countryCode = 'ID',
    this.countryName = 'Indonesia',
  });

  final String name;
  final String province;
  final double latitude;
  final double longitude;
  final String timeZoneId;
  final String countryCode;
  final String countryName;
}

class Cities {
  Cities._();

  static const String _wib = 'Asia/Jakarta';
  static const String _wita = 'Asia/Makassar';
  static const String _wit = 'Asia/Jayapura';

  static const List<City> all = <City>[
    City('Jakarta', 'DKI Jakarta', -6.2088, 106.8456, _wib),
    City('Bogor', 'Jawa Barat', -6.5971, 106.8060, _wib),
    City('Bandung', 'Jawa Barat', -6.9175, 107.6191, _wib),
    City('Bekasi', 'Jawa Barat', -6.2383, 106.9756, _wib),
    City('Cirebon', 'Jawa Barat', -6.7063, 108.5570, _wib),
    City('Serang', 'Banten', -6.1201, 106.1503, _wib),
    City('Semarang', 'Jawa Tengah', -6.9667, 110.4167, _wib),
    City('Solo (Surakarta)', 'Jawa Tengah', -7.5755, 110.8243, _wib),
    City('Yogyakarta', 'DI Yogyakarta', -7.7956, 110.3695, _wib),
    City('Purwokerto', 'Jawa Tengah', -7.4214, 109.2323, _wib),
    City('Surabaya', 'Jawa Timur', -7.2575, 112.7521, _wib),
    City('Malang', 'Jawa Timur', -7.9666, 112.6326, _wib),
    City('Kediri', 'Jawa Timur', -7.8166, 112.0118, _wib),
    City('Madiun', 'Jawa Timur', -7.6298, 111.5239, _wib),
    City('Banyuwangi', 'Jawa Timur', -8.2192, 114.3691, _wib),
    City('Banda Aceh', 'Aceh', 5.5483, 95.3238, _wib),
    City('Medan', 'Sumatera Utara', 3.5897, 98.6739, _wib),
    City('Padang', 'Sumatera Barat', -0.9492, 100.3543, _wib),
    City('Pekanbaru', 'Riau', 0.5333, 101.4500, _wib),
    City('Batam', 'Kepulauan Riau', 1.1300, 104.0529, _wib),
    City('Jambi', 'Jambi', -1.6118, 103.6070, _wib),
    City('Palembang', 'Sumatera Selatan', -2.9167, 104.7500, _wib),
    City('Bengkulu', 'Bengkulu', -3.8004, 102.2655, _wib),
    City('Bandar Lampung', 'Lampung', -5.4294, 105.2617, _wib),
    City('Pangkalpinang', 'Kep. Bangka Belitung', -2.1333, 106.1333, _wib),
    City('Pontianak', 'Kalimantan Barat', -0.0227, 109.3359, _wib),
    City('Palangka Raya', 'Kalimantan Tengah', -2.2146, 113.9213, _wib),
    City('Banjarmasin', 'Kalimantan Selatan', -3.3167, 114.5833, _wita),
    City('Balikpapan', 'Kalimantan Timur', -1.2654, 116.8272, _wita),
    City('Samarinda', 'Kalimantan Timur', -0.4948, 117.1536, _wita),
    City('Tanjung Selor', 'Kalimantan Utara', 2.8500, 117.3667, _wita),
    City('Denpasar', 'Bali', -8.6500, 115.2167, _wita),
    City('Mataram', 'NTB', -8.5833, 116.1167, _wita),
    City('Kupang', 'NTT', -10.1633, 123.5883, _wita),
    City('Makassar', 'Sulawesi Selatan', -5.1477, 119.4327, _wita),
    City('Palopo', 'Sulawesi Selatan', -2.9966, 120.1970, _wita),
    City('Kendari', 'Sulawesi Tenggara', -3.9989, 122.5124, _wita),
    City('Palu', 'Sulawesi Tengah', -0.8917, 119.8707, _wita),
    City('Gorontalo', 'Gorontalo', 0.5434, 123.0587, _wita),
    City('Manado', 'Sulawesi Utara', 1.4748, 124.8421, _wita),
    City('Mamuju', 'Sulawesi Barat', -2.6765, 118.8750, _wita),
    City('Ternate', 'Maluku Utara', 0.7833, 127.3667, _wit),
    City('Ambon', 'Maluku', -3.6964, 128.1814, _wit),
    City('Sorong', 'Papua Barat Daya', -0.8800, 131.2921, _wit),
    City('Jayapura', 'Papua', -2.5916, 140.6691, _wit),
    City('Merauke', 'Papua Selatan', -8.4711, 140.4041, _wit),
    // Beberapa kota dunia — hanya untuk pemilihan manual saat GPS tidak tersedia.
    City('Kuala Lumpur', 'Wilayah Federal', 3.1390, 101.6869,
        'Asia/Kuala_Lumpur',
        countryCode: 'MY', countryName: 'Malaysia'),
    City('Singapura', 'Singapura', 1.3521, 103.8198, 'Asia/Singapore',
        countryCode: 'SG', countryName: 'Singapura'),
    City('Mekkah', 'Makkah', 21.4225, 39.8262, 'Asia/Riyadh',
        countryCode: 'SA', countryName: 'Arab Saudi'),
    City('Madinah', 'Madinah', 24.4672, 39.6111, 'Asia/Riyadh',
        countryCode: 'SA', countryName: 'Arab Saudi'),
    City('Kairo', 'Kairo', 30.0444, 31.2357, 'Africa/Cairo',
        countryCode: 'EG', countryName: 'Mesir'),
    City('Istanbul', 'Istanbul', 41.0082, 28.9784, 'Europe/Istanbul',
        countryCode: 'TR', countryName: 'Türkiye'),
    City('Dubai', 'Dubai', 25.2048, 55.2708, 'Asia/Dubai',
        countryCode: 'AE', countryName: 'Uni Emirat Arab'),
    City('London', 'Inggris', 51.5074, -0.1278, 'Europe/London',
        countryCode: 'GB', countryName: 'Inggris Raya'),
    City('New York', 'New York', 40.7128, -74.0060, 'America/New_York',
        countryCode: 'US', countryName: 'Amerika Serikat'),
    City('Tokyo', 'Tokyo', 35.6762, 139.6503, 'Asia/Tokyo',
        countryCode: 'JP', countryName: 'Jepang'),
    City('Sydney', 'New South Wales', -33.8688, 151.2093,
        'Australia/Sydney',
        countryCode: 'AU', countryName: 'Australia'),
  ];

  static City? find(String name) {
    for (final city in all) {
      if (city.name == name) return city;
    }
    return null;
  }

  static List<City> search(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return all;
    return all
        .where((city) =>
            city.name.toLowerCase().contains(q) ||
            city.province.toLowerCase().contains(q) ||
            city.countryName.toLowerCase().contains(q) ||
            city.countryCode.toLowerCase() == q)
        .toList();
  }
}

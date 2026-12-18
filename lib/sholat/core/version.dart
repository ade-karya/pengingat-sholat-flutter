/// Perbandingan versi sederhana: 1.10.0 lebih baru dari 1.9.9.
class Version {
  Version._();

  static bool isNewer(String candidate, String current) =>
      compare(candidate, current) > 0;

  static int compare(String a, String b) {
    final left = _parts(a);
    final right = _parts(b);
    final size = left.length > right.length ? left.length : right.length;
    for (var i = 0; i < size; i++) {
      final l = i < left.length ? left[i] : 0;
      final r = i < right.length ? right[i] : 0;
      if (l != r) return l.compareTo(r);
    }
    return 0;
  }

  static List<int> _parts(String version) {
    var core = version.trim();
    if (core.startsWith('v') || core.startsWith('V')) {
      core = core.substring(1);
    }
    core = core.split('-').first.split('+').first;
    if (core.isEmpty) return const <int>[];
    return core.split('.').map((part) {
      final digits = StringBuffer();
      for (final unit in part.codeUnits) {
        if (unit < 0x30 || unit > 0x39) break;
        digits.writeCharCode(unit);
      }
      return int.tryParse(digits.toString()) ?? 0;
    }).toList();
  }
}

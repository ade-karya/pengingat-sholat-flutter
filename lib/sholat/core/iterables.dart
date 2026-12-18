/// Ekstensi kecil pengganti `collection` agar proyek tetap tanpa dependensi
/// tambahan.
extension IterableX<T> on Iterable<T> {
  T? firstOrNullWhere(bool Function(T) test) {
    for (final item in this) {
      if (test(item)) return item;
    }
    return null;
  }

  T? lastOrNullWhere(bool Function(T) test) {
    T? result;
    for (final item in this) {
      if (test(item)) result = item;
    }
    return result;
  }
}

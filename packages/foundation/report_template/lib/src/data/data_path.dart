/// データ(JSON の形の `Map`・`List`)の中の値を、パスで引く。
///
/// パスは `.` で区切り、配列は `[番号]` で指す(`customer.name`・`items[0].price`)。
/// 途中が無い・型が違うときは null(失敗させない)。
class DataPath {
  const DataPath._();

  static final _token = RegExp(r'^([^\[\]]*)((?:\[\d+\])*)$');
  static final _index = RegExp(r'\[(\d+)\]');

  static Object? resolve(Object? data, String path) {
    final p = path.trim();
    if (p.isEmpty) return null;
    Object? cur = data;
    for (final part in p.split('.')) {
      final m = _token.firstMatch(part.trim());
      if (m == null) return null;
      final key = m.group(1)!;
      if (key.isNotEmpty) {
        if (cur is! Map || !cur.containsKey(key)) return null;
        cur = cur[key];
      }
      for (final i in _index.allMatches(m.group(2)!)) {
        final n = int.parse(i.group(1)!);
        if (cur is! List || n >= cur.length) return null;
        cur = cur[n];
      }
    }
    return cur;
  }

  /// 配列の値(配列でなければ空)。
  static List<Object?> list(Object? data, String path) {
    final v = resolve(data, path);
    return v is List ? v : const [];
  }

  /// パスにあたる値があるか(値が null でもキーがあれば true)。
  static bool exists(Object? data, String path) {
    final p = path.trim();
    if (p.isEmpty) return false;
    final parent = p.contains('.') ? p.substring(0, p.lastIndexOf('.')) : '';
    final last = p.contains('.') ? p.substring(p.lastIndexOf('.') + 1) : p;
    final holder = parent.isEmpty ? data : resolve(data, parent);
    final m = _token.firstMatch(last);
    if (m == null || holder == null) return false;
    final key = m.group(1)!;
    if (m.group(2)!.isEmpty) {
      return holder is Map && holder.containsKey(key);
    }
    return resolve(data, p) != null;
  }
}

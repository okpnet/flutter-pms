/// 利用者が変えた列の幅と、非表示にした列。保存・復元のために JSON にできる。
///
/// 列の標準の幅・表示は [ColumnDefinition] が持ち、これは利用者が変えた分だけを持つ
/// (Memento)。列のキーが無くなったときは、その分を無視する。
class ColumnLayout {
  const ColumnLayout({this.widths = const {}, this.hidden = const {}});

  /// 列のキー → 利用者が決めた幅。
  final Map<String, double> widths;

  /// 利用者が非表示にした列のキー。
  final Set<String> hidden;

  bool get isEmpty => widths.isEmpty && hidden.isEmpty;

  /// 欠けた値・不正な値は無視する。
  factory ColumnLayout.fromJson(Object? json) {
    if (json is! Map) return const ColumnLayout();
    final w = json['widths'];
    final h = json['hidden'];
    return ColumnLayout(
      widths: {
        if (w is Map)
          for (final e in w.entries)
            if (e.key is String && e.value is num && (e.value as num) > 0)
              e.key as String: (e.value as num).toDouble(),
      },
      hidden: {
        if (h is List)
          for (final k in h)
            if (k is String) k,
      },
    );
  }

  Map<String, dynamic> toJson() => {
    'widths': widths,
    'hidden': hidden.toList(),
  };

  @override
  bool operator ==(Object other) =>
      other is ColumnLayout &&
      other.hidden.length == hidden.length &&
      other.hidden.containsAll(hidden) &&
      other.widths.length == widths.length &&
      widths.entries.every((e) => other.widths[e.key] == e.value);

  @override
  int get hashCode => Object.hash(widths.length, hidden.length);
}

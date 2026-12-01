import 'localized_values.dart';

/// 固定のラベル(画面・帳票の項目名など)の一覧。キー → 言語別の値([LocalizedValues])。
/// 値オブジェクト(Value Object)。外から差し込んで(注入して)、言語ごとに引く。
///
/// 表示は、指定の言語(`en-US` のように地域つきは、そのまま → `en`)→ 基準の言語([baseLanguage]) → 入っている言語の先頭、
/// の順で最初の未入力でない値を使う(代替は [LocalizedValues.resolve])。キーが無いときは、キーそのものを返す(画面が壊れない)。
/// 文中の `{名前}` は、`args` の値に置き換える(`{{` は `{`)。JSON は `{"base":"ja","labels":{"キー":{"ja":"…","en":"…"}}}`。
class LabelCatalog {
  LabelCatalog(Map<String, LocalizedValues> labels, {this.baseLanguage = 'ja'})
    : _labels = Map.unmodifiable(labels);

  static final LabelCatalog empty = LabelCatalog(const {});

  /// JSON から作る。形が違う項目は読み飛ばす(失敗させない)。
  factory LabelCatalog.fromJson(Map<String, Object?> json) {
    final raw = json['labels'];
    final labels = <String, LocalizedValues>{};
    if (raw is Map) {
      for (final e in raw.entries) {
        final v = e.value;
        if (e.key is! String || v is! Map) continue;
        labels[e.key as String] = LocalizedValues({
          for (final t in v.entries)
            if (t.key is String) t.key as String: t.value?.toString(),
        });
      }
    }
    final base = json['base'];
    return LabelCatalog(
      labels,
      baseLanguage: base is String && base.isNotEmpty ? base : 'ja',
    );
  }

  final Map<String, LocalizedValues> _labels;

  /// 代替の言語(小文字にそろえて使う)。
  final String baseLanguage;

  /// キーの一覧(追加した順)。
  Iterable<String> get keys => _labels.keys;

  /// 入っている言語の一覧(小文字。重複なし)。
  Set<String> get languages => {
    for (final v in _labels.values) ...v.values.keys,
  };

  bool contains(String key) => _labels.containsKey(key);

  /// 言語の値(その言語だけ。代替しない)。未入力は null。
  String? exact(String key, String language) => _labels[key]?.exact(language);

  /// 表示用の値。キーが無いときはキーそのもの。
  String resolve(
    String key,
    String language, {
    Map<String, Object?> args = const {},
  }) {
    final v = _labels[key];
    if (v == null) return key;
    final tag = language.toLowerCase().replaceAll('_', '-');
    final primary = tag.split('-').first;
    final text =
        v.exact(tag) ??
        v.exact(primary) ??
        v.resolve(baseLanguage, fallbackLanguage: baseLanguage);
    return text.isEmpty ? key : _expand(text, args);
  }

  /// 言語の値が無い(未入力の)キーの一覧。翻訳の漏れの確認に使う。
  List<String> missingFor(String language) => [
    for (final e in _labels.entries)
      if (e.value.exact(language) == null) e.key,
  ];

  /// 値を 1 つ足す・変えた新しい一覧(元は変えない)。[text] が空なら、その言語の値は未入力になる。
  LabelCatalog withValue(String key, String language, String text) {
    final current = Map<String, String?>.of(_labels[key]?.values ?? const {});
    current[language.toLowerCase()] = text;
    return LabelCatalog({
      ..._labels,
      key: LocalizedValues(current),
    }, baseLanguage: baseLanguage);
  }

  /// キーを消した新しい一覧。
  LabelCatalog without(String key) =>
      LabelCatalog({..._labels}..remove(key), baseLanguage: baseLanguage);

  /// キーの名前を変えた新しい一覧(値は引き継ぐ。新しい名前が既にあれば変えない)。
  LabelCatalog renamed(String from, String to) {
    if (from == to || !_labels.containsKey(from) || _labels.containsKey(to)) {
      return this;
    }
    return LabelCatalog({
      for (final e in _labels.entries) e.key == from ? to : e.key: e.value,
    }, baseLanguage: baseLanguage);
  }

  /// [overrides] の値で上書きした新しい一覧(キーごと・言語ごとに、未入力でない値だけ上書き)。外から注入するときに使う。
  LabelCatalog merge(LabelCatalog overrides) {
    final out = {..._labels};
    for (final e in overrides._labels.entries) {
      final mine = Map<String, String?>.of(out[e.key]?.values ?? const {});
      for (final t in e.value.values.entries) {
        if (!LocalizedValues.isBlank(t.value)) mine[t.key] = t.value;
      }
      out[e.key] = LocalizedValues(mine);
    }
    return LabelCatalog(out, baseLanguage: baseLanguage);
  }

  Map<String, Object?> toJson() => {
    'base': baseLanguage,
    'labels': {for (final e in _labels.entries) e.key: e.value.values},
  };

  static String _expand(String text, Map<String, Object?> args) {
    if (!text.contains('{')) return text;
    final out = StringBuffer();
    var i = 0;
    while (i < text.length) {
      final c = text[i];
      if (c == '{' && i + 1 < text.length && text[i + 1] == '{') {
        out.write('{');
        i += 2;
        continue;
      }
      if (c == '{') {
        final end = text.indexOf('}', i + 1);
        if (end > 0) {
          final name = text.substring(i + 1, end).trim();
          if (args.containsKey(name)) {
            out.write(args[name] ?? '');
            i = end + 1;
            continue;
          }
        }
      }
      out.write(c);
      i++;
    }
    return out.toString();
  }
}

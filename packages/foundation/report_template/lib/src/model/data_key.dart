/// データのキー(JSON のキー)の種類。
enum DataKeyKind {
  /// 文字・日付など(値 1 つ)。
  text,

  /// 数値(右寄せ・桁区切りの書式を付けられる値)。
  number,

  /// 配列(子の行。表の `rowsBinding` になる。子のキーは [DataKey.children])。
  list,
}

/// 帳票に差し込める**データのキー**(画面が渡す変数名)1 件。値オブジェクト(Value Object)。
///
/// 帳票を作る人は、キーの一覧から選んで、要素の値のパス・表の行・列に割り当てる(キーの打ち間違いを防ぐ)。
/// [path] は共通値の中のパス(`supplier`・`purdetail`)、[children] は配列([DataKeyKind.list])の行の中のキー。
class DataKey {
  const DataKey({
    required this.path,
    this.label = '',
    this.kind = DataKeyKind.text,
    this.children = const [],
  });

  factory DataKey.fromJson(Map<String, Object?> json) => DataKey(
    path: json['path'] as String? ?? '',
    label: json['label'] as String? ?? '',
    kind: DataKeyKind.values.firstWhere(
      (k) => k.name == json['kind'],
      orElse: () => DataKeyKind.text,
    ),
    children: listFromJson(json['children']),
  );

  /// JSON の配列から読む(形の違う項目は読み飛ばす)。
  static List<DataKey> listFromJson(Object? json) => [
    for (final e in (json is List ? json : const []))
      if (e is Map) DataKey.fromJson(Map<String, Object?>.from(e)),
  ];

  final String path;

  /// 画面の表示名(帳票を作る人が、キーを選ぶときの手がかり)。
  final String label;
  final DataKeyKind kind;
  final List<DataKey> children;

  bool get isList => kind == DataKeyKind.list;

  Map<String, Object?> toJson() => {
    'path': path,
    if (label.isNotEmpty) 'label': label,
    'kind': kind.name,
    if (children.isNotEmpty) 'children': [for (final c in children) c.toJson()],
  };

  /// 値のパスに使えるキー(配列以外)の一覧。
  static List<DataKey> scalars(List<DataKey> keys) => [
    for (final k in keys)
      if (!k.isList) k,
  ];

  /// 表の行に使えるキー(配列)の一覧。
  static List<DataKey> lists(List<DataKey> keys) => [
    for (final k in keys)
      if (k.isList) k,
  ];

  /// [rowsPath] の配列の、列に使えるキー。配列が無いときは空。
  static List<DataKey> columnsOf(List<DataKey> keys, String rowsPath) {
    for (final k in keys) {
      if (k.isList && k.path == rowsPath) return k.children;
    }
    return const [];
  }
}

/// 「利用できるキー」のファイル(画面が書き出し、帳票作成アプリが取り込む)。キーの一覧と、確認用のデータ(サンプルの値)。
///
/// JSON: `{"version":1,"dataKeys":[…],"sampleData":{…}}`。確認用のデータは、キーに合わせた値(画面の 1 行ぶんなど)。
class DataKeyCatalog {
  const DataKeyCatalog({this.keys = const [], this.sampleData = const {}});

  factory DataKeyCatalog.fromJson(Map<String, Object?> json) => DataKeyCatalog(
    keys: DataKey.listFromJson(json['dataKeys']),
    sampleData: json['sampleData'] is Map
        ? Map<String, Object?>.from(json['sampleData'] as Map)
        : const {},
  );

  static const currentVersion = 1;

  final List<DataKey> keys;
  final Map<String, Object?> sampleData;

  Map<String, Object?> toJson() => {
    'version': currentVersion,
    'dataKeys': [for (final k in keys) k.toJson()],
    'sampleData': sampleData,
  };
}

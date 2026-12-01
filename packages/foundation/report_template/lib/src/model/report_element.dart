/// 要素の種類。
enum ElementKind {
  /// 固定の文字(`{変数}` を含められる。`{page}`・`{pages}`・`{today}` も使える)。
  text,

  /// 固定のラベル(キーで、言語別の一覧から引く)。
  label,

  /// データの値(パスで引く。書式つき)。
  field,

  /// 四角(枠・塗り)。
  rect,

  /// 線(幅 > 高さなら横線、そうでなければ縦線)。
  line,

  /// 表(データの配列を、行として並べる。入りきらない行は次のページへ)。
  table,
}

/// 文字の位置。
enum TextAlignment { left, center, right }

/// 表の列。
class TableColumn {
  const TableColumn({
    this.labelKey = '',
    this.field = '',
    this.widthMm = 30,
    this.align = TextAlignment.left,
    this.format = '',
  });

  factory TableColumn.fromJson(Map<String, Object?> json) => TableColumn(
    labelKey: json['labelKey'] as String? ?? '',
    field: json['field'] as String? ?? '',
    widthMm: (json['widthMm'] as num?)?.toDouble() ?? 30,
    align: _align(json['align']),
    format: json['format'] as String? ?? '',
  );

  /// 見出しのラベルのキー。
  final String labelKey;

  /// 行のデータの中のパス(`name`・`price.amount`)。
  final String field;
  final double widthMm;
  final TextAlignment align;

  /// 値の書式(`number:2`・`date:yyyy/MM/dd`。空は文字のまま)。
  final String format;

  TableColumn copyWith({
    String? labelKey,
    String? field,
    double? widthMm,
    TextAlignment? align,
    String? format,
  }) => TableColumn(
    labelKey: labelKey ?? this.labelKey,
    field: field ?? this.field,
    widthMm: widthMm ?? this.widthMm,
    align: align ?? this.align,
    format: format ?? this.format,
  );

  Map<String, Object?> toJson() => {
    'labelKey': labelKey,
    'field': field,
    'widthMm': widthMm,
    'align': align.name,
    'format': format,
  };
}

TextAlignment _align(Object? v) => TextAlignment.values.firstWhere(
  (a) => a.name == v,
  orElse: () => TextAlignment.left,
);

/// 帳票の要素(用紙の上の 1 つの部品)。値オブジェクト(Value Object)。更新は [copyWith] で新しく作る。
///
/// 位置・大きさは mm(用紙の左上が原点)。種類によって使う項目が違い、使わない項目は既定のまま持つ
/// (デザイナーの項目の編集を 1 つの型でできるようにするため)。色は `#RRGGBB`、塗りが空なら塗らない。
class ReportElement {
  const ReportElement({
    required this.id,
    required this.kind,
    this.x = 10,
    this.y = 10,
    this.w = 40,
    this.h = 8,
    this.text = '',
    this.labelKey = '',
    this.binding = '',
    this.format = '',
    this.fontSize = 10,
    this.bold = false,
    this.align = TextAlignment.left,
    this.color = '#000000',
    this.fill = '',
    this.borderWidth = 0,
    this.rowHeight = 7,
    this.columns = const [],
    this.rowsBinding = '',
    this.headerFill = '#EEEEEE',
  });

  factory ReportElement.fromJson(Map<String, Object?> json) => ReportElement(
    id: json['id'] as String? ?? '',
    kind: ElementKind.values.firstWhere(
      (k) => k.name == json['kind'],
      orElse: () => ElementKind.text,
    ),
    x: (json['x'] as num?)?.toDouble() ?? 10,
    y: (json['y'] as num?)?.toDouble() ?? 10,
    w: (json['w'] as num?)?.toDouble() ?? 40,
    h: (json['h'] as num?)?.toDouble() ?? 8,
    text: json['text'] as String? ?? '',
    labelKey: json['labelKey'] as String? ?? '',
    binding: json['binding'] as String? ?? '',
    format: json['format'] as String? ?? '',
    fontSize: (json['fontSize'] as num?)?.toDouble() ?? 10,
    bold: json['bold'] == true,
    align: _align(json['align']),
    color: json['color'] as String? ?? '#000000',
    fill: json['fill'] as String? ?? '',
    borderWidth: (json['borderWidth'] as num?)?.toDouble() ?? 0,
    rowHeight: (json['rowHeight'] as num?)?.toDouble() ?? 7,
    columns: [
      for (final c in (json['columns'] as List? ?? const []))
        if (c is Map) TableColumn.fromJson(Map<String, Object?>.from(c)),
    ],
    rowsBinding: json['rowsBinding'] as String? ?? '',
    headerFill: json['headerFill'] as String? ?? '#EEEEEE',
  );

  final String id;
  final ElementKind kind;
  final double x;
  final double y;
  final double w;
  final double h;

  /// 固定の文字(`text`)。
  final String text;

  /// ラベルのキー(`label`)。
  final String labelKey;

  /// データのパス(`field`)。
  final String binding;

  /// 値の書式(`field`)。
  final String format;
  final double fontSize;
  final bool bold;
  final TextAlignment align;
  final String color;

  /// 塗りの色(空は塗らない)。
  final String fill;

  /// 枠線の幅(mm。0 は枠なし。`line` は線の太さ)。
  final double borderWidth;

  /// 表の 1 行の高さ(mm。見出しも同じ)。
  final double rowHeight;
  final List<TableColumn> columns;

  /// 表の行になるデータの配列のパス(`table`)。
  final String rowsBinding;
  final String headerFill;

  ReportElement copyWith({
    String? id,
    ElementKind? kind,
    double? x,
    double? y,
    double? w,
    double? h,
    String? text,
    String? labelKey,
    String? binding,
    String? format,
    double? fontSize,
    bool? bold,
    TextAlignment? align,
    String? color,
    String? fill,
    double? borderWidth,
    double? rowHeight,
    List<TableColumn>? columns,
    String? rowsBinding,
    String? headerFill,
  }) => ReportElement(
    id: id ?? this.id,
    kind: kind ?? this.kind,
    x: x ?? this.x,
    y: y ?? this.y,
    w: w ?? this.w,
    h: h ?? this.h,
    text: text ?? this.text,
    labelKey: labelKey ?? this.labelKey,
    binding: binding ?? this.binding,
    format: format ?? this.format,
    fontSize: fontSize ?? this.fontSize,
    bold: bold ?? this.bold,
    align: align ?? this.align,
    color: color ?? this.color,
    fill: fill ?? this.fill,
    borderWidth: borderWidth ?? this.borderWidth,
    rowHeight: rowHeight ?? this.rowHeight,
    columns: columns ?? this.columns,
    rowsBinding: rowsBinding ?? this.rowsBinding,
    headerFill: headerFill ?? this.headerFill,
  );

  /// 表の 1 ページに入る本体の行数(見出しの 1 行を除く)。表以外は 0。
  int get rowsPerPage {
    if (kind != ElementKind.table || rowHeight <= 0) return 0;
    final n = (h / rowHeight).floor() - 1;
    return n < 1 ? 1 : n;
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'kind': kind.name,
    'x': x,
    'y': y,
    'w': w,
    'h': h,
    'text': text,
    'labelKey': labelKey,
    'binding': binding,
    'format': format,
    'fontSize': fontSize,
    'bold': bold,
    'align': align.name,
    'color': color,
    'fill': fill,
    'borderWidth': borderWidth,
    'rowHeight': rowHeight,
    'columns': [for (final c in columns) c.toJson()],
    'rowsBinding': rowsBinding,
    'headerFill': headerFill,
  };
}

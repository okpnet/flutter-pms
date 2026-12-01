import '../barcode/barcode_kind.dart';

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

  /// バーコード(`text` の内容を書き込む。`{変数}` を使える)。
  barcode,
}

/// 要素が属する部。ヘッダー部・フッター部は全ページに同じものを出し、データ部(本体)は先頭ページだけ(表は行がページをまたいで流れる)。
enum ReportSection { header, body, footer }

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
    this.section = ReportSection.body,
    this.barcodeType = 'code128',
    this.maxLength = 20,
    this.moduleWidthMm = 0.33,
    this.barcodeFit = false,
    this.showText = true,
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
    section: ReportSection.values.firstWhere(
      (x) => x.name == json['section'],
      orElse: () => ReportSection.body,
    ),
    barcodeType: json['barcodeType'] as String? ?? 'code128',
    maxLength: (json['maxLength'] as num?)?.toInt() ?? 20,
    moduleWidthMm: (json['moduleWidthMm'] as num?)?.toDouble() ?? 0.33,
    barcodeFit: json['barcodeFit'] == true,
    showText: json['showText'] != false,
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

  /// 属する部(ヘッダー部・データ部・フッター部)。表とバーコード以外のデータ部の要素は先頭ページだけ。
  final ReportSection section;

  /// バーコードの種類(`BarcodeKind` の名前。`barcode`)。
  final String barcodeType;

  /// バーコードの最大文字数(固定の大きさの計算に使う)。
  final int maxLength;

  /// 1 モジュール(いちばん細い線)の幅(mm)。最大文字数で固定するときの大きさを決める。
  final double moduleWidthMm;

  /// true = 要素の箱に合わせて、バーコード側を拡縮する。false = 最大文字数で大きさを固定する。
  final bool barcodeFit;

  /// バーコードの下に、データの文字を出すか。
  final bool showText;

  /// 種類(未知の名前は code128)。
  BarcodeKind get barcodeKind => BarcodeKind.values.firstWhere(
    (k) => k.name == barcodeType,
    orElse: () => BarcodeKind.code128,
  );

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
    ReportSection? section,
    String? barcodeType,
    int? maxLength,
    double? moduleWidthMm,
    bool? barcodeFit,
    bool? showText,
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
    section: section ?? this.section,
    barcodeType: barcodeType ?? this.barcodeType,
    maxLength: maxLength ?? this.maxLength,
    moduleWidthMm: moduleWidthMm ?? this.moduleWidthMm,
    barcodeFit: barcodeFit ?? this.barcodeFit,
    showText: showText ?? this.showText,
  );

  /// 表の 1 ページに入る本体の行数(見出しの 1 行を除く)。表以外は 0。
  int get rowsPerPage => rowsFor(h);

  /// 高さ [height] の表に入る本体の行数(見出しの 1 行を除く)。表以外は 0。
  int rowsFor(double height) {
    if (kind != ElementKind.table || rowHeight <= 0) return 0;
    final n = (height / rowHeight).floor() - 1;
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
    'section': section.name,
    'barcodeType': barcodeType,
    'maxLength': maxLength,
    'moduleWidthMm': moduleWidthMm,
    'barcodeFit': barcodeFit,
    'showText': showText,
  };
}

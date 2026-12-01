import 'dart:convert';

import 'package:approval_stamp/approval_stamp.dart' show TemplateFormatter;
import 'package:localized_values/localized_values.dart';

import '../barcode/barcode_layout.dart';
import '../data/data_path.dart';
import '../data/report_input.dart';
import '../data/value_format.dart';
import '../model/report_element.dart';
import '../model/report_template.dart';

/// 帳票の中身(文字・表の行・ページ割り・各ページの要素)を、データ・言語・固定ラベルから決める。
///
/// PDF の出力([ReportPdfRenderer])と画面の表示(`report_view`)が同じ結果になるように、この型だけが決める
/// (画面と PDF で別々に作らない)。固定ラベルは、帳票に埋め込んだ一覧に、[injectedLabels](外から注入した一覧)を上書きして使う。
///
/// **ページ**: ヘッダー部・フッター部は全ページに同じものを出す。データ部の表は、行がページをまたいで流れる
/// (1 ページ目は表の高さ、2 ページ目からはデータ部の全体の高さ)。データ部の表以外の要素は、先頭ページだけ。
/// **ページ番号**はライブラリが決める: 呼び出し側が渡すのは [startPage](開始番号)だけ。文字の中の
/// `{page}` = そのページの番号、`{pages}` = 最後のページの番号(開始番号 + ページ数 - 1)、`{count}` = ページ数。
class ReportResolver {
  ReportResolver({
    required this.template,
    this.data = const {},
    this.language = 'ja',
    LabelCatalog? injectedLabels,
    DateTime? now,
    this.startPage = 1,
    List<List<String>>? dataRows,
    this.badLines = const [],
  }) : labels = injectedLabels == null
           ? template.labelCatalog
           : template.labelCatalog.merge(injectedLabels),
       now = now ?? DateTime.now(),
       // ignore: prefer_initializing_formals
       _dataRows = dataRows;

  /// 入力([ReportInput])から作る。明細がテキストのストリームのときは、1 行ずつ読んで、データ部の表の列の文字にして持つ。
  static Future<ReportResolver> fromInput(
    ReportTemplate template,
    ReportInput input, {
    String language = 'ja',
    LabelCatalog? injectedLabels,
    DateTime? now,
    int startPage = 1,
    int maxBadLines = 100,
  }) async {
    final table = template.dataTable;
    List<List<String>>? rows;
    final bad = <int>[];
    if (table != null) {
      final lines = input.jsonLines;
      if (lines != null) {
        rows = [];
        var n = 0;
        await for (final line in lines.transform(const LineSplitter())) {
          n++;
          if (line.trim().isEmpty) continue;
          try {
            rows.add(_formatRow(table, jsonDecode(line)));
          } on FormatException {
            if (bad.length < maxBadLines) bad.add(n);
          }
        }
      } else if (input.rows != null) {
        rows = [for (final r in input.rows!) _formatRow(table, r)];
      }
    }
    return ReportResolver(
      template: template,
      data: input.common,
      language: language,
      injectedLabels: injectedLabels,
      now: now,
      startPage: startPage,
      dataRows: rows,
      badLines: bad,
    );
  }

  /// 言語・開始番号だけを変えた同じ内容(読んだ明細は、読み直さず引き継ぐ)。
  ReportResolver copyWith({String? language, int? startPage}) => ReportResolver(
    template: template,
    data: data,
    language: language ?? this.language,
    injectedLabels: labels,
    now: now,
    startPage: startPage ?? this.startPage,
    dataRows: _dataRows,
    badLines: badLines,
  );

  final ReportTemplate template;

  /// 共通値(JSON の形)。
  final Map<String, Object?> data;
  final String language;

  /// 帳票のラベルに、注入した一覧を上書きしたもの。
  final LabelCatalog labels;
  final DateTime now;

  /// 開始のページ番号(呼び出し側が渡す唯一のページ番号の指定)。
  final int startPage;

  /// 読めなかった明細の行番号(1 始まり。最大数まで)。
  final List<int> badLines;

  final List<List<String>>? _dataRows;

  static const _formatter = TemplateFormatter();

  static List<String> _formatRow(ReportElement table, Object? row) => [
    for (final c in table.columns)
      ValueFormat.format(DataPath.resolve(row, c.field), c.format),
  ];

  /// ラベルを引く(キーが無いときはキー)。
  String label(String key) => labels.resolve(key, language);

  // ---- ページ割り ----
  double get _areaHeight => template.dataBottomMm - template.dataTopMm;

  bool _isDataTable(ReportElement e) =>
      _dataRows != null && e.id == template.dataTable?.id;

  /// 表の本体の行の数。
  int rowCountOf(ReportElement e) {
    if (e.kind != ElementKind.table) return 0;
    if (_isDataTable(e)) return _dataRows!.length;
    return DataPath.list(data, e.rowsBinding).length;
  }

  /// 表のページ数(最小 1)。
  int pagesOfTable(ReportElement e) {
    final n = rowCountOf(e);
    final first = e.rowsPerPage;
    if (first <= 0 || n <= first) return 1;
    final cont = e.rowsFor(_areaHeight);
    return 1 + ((n - first) / cont).ceil();
  }

  /// 全体のページ数(データ部の表のうち、いちばん多いものに合わせる。最小 1)。
  int get pageCount {
    var pages = 1;
    for (final e in template.elements) {
      if (e.kind != ElementKind.table || e.section != ReportSection.body) {
        continue;
      }
      final n = pagesOfTable(e);
      if (n > pages) pages = n;
    }
    return pages;
  }

  /// そのページ(1 始まりの通し)の、表示するページ番号(開始番号から)。
  int pageNumber(int page) => startPage + page - 1;

  /// 最後のページの番号。
  int get lastPageNumber => startPage + pageCount - 1;

  /// そのページに出す要素(重なり順のまま)。ヘッダー部・フッター部は全ページ、データ部の表は行が残るページ
  /// (2 ページ目からは、データ部の全体の高さに伸ばす)、データ部のそれ以外の要素は先頭ページだけ。
  List<ReportElement> placedElements(int page) {
    final out = <ReportElement>[];
    for (final e in template.elements) {
      switch (e.section) {
        case ReportSection.header:
        case ReportSection.footer:
          out.add(e);
        case ReportSection.body:
          if (e.kind == ElementKind.table) {
            if (page == 1) {
              out.add(e);
            } else if (page <= pagesOfTable(e)) {
              out.add(e.copyWith(y: template.dataTopMm, h: _areaHeight));
            }
          } else if (page == 1) {
            out.add(e);
          }
      }
    }
    return out;
  }

  // ---- 文字・表・バーコード ----
  /// 要素の文字(`text`・`label`・`field`・バーコードのデータ)。それ以外は空。ページは 1 始まりの通し。
  String textOf(ReportElement e, {int page = 1}) {
    switch (e.kind) {
      case ElementKind.text:
      case ElementKind.barcode:
        return _expand(e.text, page);
      case ElementKind.label:
        return label(e.labelKey);
      case ElementKind.field:
        return ValueFormat.format(DataPath.resolve(data, e.binding), e.format);
      case ElementKind.rect:
      case ElementKind.line:
      case ElementKind.table:
        return '';
    }
  }

  /// バーコードの描画(データは [textOf] = `text` の `{変数}` を展開したもの)。バーコード以外は使わない。
  BarcodeDrawing barcodeOf(ReportElement e, {int page = 1}) =>
      BarcodeLayout.layout(e, textOf(e, page: page));

  /// 表の見出し(列のラベル)。
  List<String> headerOf(ReportElement e) => [
    for (final c in e.columns) c.labelKey.isEmpty ? '' : label(c.labelKey),
  ];

  /// 表のページの本体の行(列の値を、書式で文字にしたもの)。ページは 1 始まりの通し。
  List<List<String>> rowsOnPage(ReportElement e, int page) {
    final first = e.rowsPerPage;
    if (first <= 0) return const [];
    final cont = e.rowsFor(_areaHeight);
    final start = page == 1 ? 0 : first + (page - 2) * cont;
    final end = start + (page == 1 ? first : cont);
    final n = rowCountOf(e);
    if (start >= n) return const [];
    final stop = end < n ? end : n;
    if (_isDataTable(e)) return _dataRows!.sublist(start, stop);
    final all = DataPath.list(data, e.rowsBinding);
    return [for (final row in all.sublist(start, stop)) _formatRow(e, row)];
  }

  String _expand(String text, int page) {
    if (!text.contains('{')) return text;
    final names = _formatter.variablesIn(text);
    final vars = <String, Object?>{};
    for (final n in names) {
      vars[n] = switch (n) {
        'page' => pageNumber(page),
        'pages' => lastPageNumber,
        'count' => pageCount,
        'today' => now,
        'now' => now,
        _ => DataPath.resolve(data, n),
      };
    }
    return _formatter.expand(text, vars);
  }
}

import 'package:approval_stamp/approval_stamp.dart' show TemplateFormatter;
import 'package:localized_values/localized_values.dart';

import '../barcode/barcode_layout.dart';
import '../data/data_path.dart';
import '../data/value_format.dart';
import '../model/report_element.dart';
import '../model/report_template.dart';

/// 帳票の要素の中身(文字・表の行)を、データ・言語・固定ラベルから決める。
///
/// PDF の出力([ReportPdfRenderer])とデザイナーの画面が同じ結果になるように、この型だけが文字を決める
/// (画面と PDF で別々に文字を作らない)。
/// 固定ラベルは、帳票に埋め込んだ一覧に、[injectedLabels](外から注入した一覧)を上書きして使う。
class ReportResolver {
  ReportResolver({
    required this.template,
    this.data = const {},
    this.language = 'ja',
    LabelCatalog? injectedLabels,
    DateTime? now,
  }) : labels = injectedLabels == null
           ? template.labelCatalog
           : template.labelCatalog.merge(injectedLabels),
       now = now ?? DateTime.now();

  final ReportTemplate template;

  /// 差し込むデータ(JSON の形)。
  final Map<String, Object?> data;
  final String language;

  /// 帳票のラベルに、注入した一覧を上書きしたもの。
  final LabelCatalog labels;
  final DateTime now;

  static const _formatter = TemplateFormatter();

  /// ラベルを引く(キーが無いときはキー)。
  String label(String key) => labels.resolve(key, language);

  /// 表の行(本体)の全部。表以外は空。
  List<Object?> rowsOf(ReportElement e) =>
      e.kind == ElementKind.table ? DataPath.list(data, e.rowsBinding) : const [];

  /// 表を含めた全体のページ数(表の行が最も多いものに合わせる。最小 1)。
  int get pageCount {
    var pages = 1;
    for (final e in template.elements) {
      if (e.kind != ElementKind.table) continue;
      final per = e.rowsPerPage;
      if (per <= 0) continue;
      final n = (rowsOf(e).length / per).ceil();
      if (n > pages) pages = n;
    }
    return pages;
  }

  /// 要素の文字(`text`・`label`・`field`)。それ以外は空。ページは 1 始まり。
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

  /// 表のページの本体の行(列の値を、書式で文字にしたもの)。ページは 1 始まり。
  List<List<String>> rowsOnPage(ReportElement e, int page) {
    final per = e.rowsPerPage;
    if (per <= 0) return const [];
    final all = rowsOf(e);
    final start = (page - 1) * per;
    if (start >= all.length) return const [];
    final end = start + per < all.length ? start + per : all.length;
    return [
      for (final row in all.sublist(start, end))
        [
          for (final c in e.columns)
            ValueFormat.format(DataPath.resolve(row, c.field), c.format),
        ],
    ];
  }

  String _expand(String text, int page) {
    if (!text.contains('{')) return text;
    final names = _formatter.variablesIn(text);
    final vars = <String, Object?>{};
    for (final n in names) {
      vars[n] = switch (n) {
        'page' => page,
        'pages' => pageCount,
        'today' => now,
        'now' => now,
        _ => DataPath.resolve(data, n),
      };
    }
    return _formatter.expand(text, vars);
  }
}

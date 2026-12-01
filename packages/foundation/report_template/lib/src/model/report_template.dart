import 'package:localized_values/localized_values.dart';

import 'paper.dart';
import 'report_element.dart';

/// 帳票の定義(用紙・要素・固定ラベル・確認用のサンプルデータ)。値オブジェクト(Value Object)。
///
/// JSON(`version: 1`)で保存・読み込みする。要素は、後ろにあるものほど手前に描く。
/// すべての要素は、各ページに繰り返し描く(見出し・フッターは、用紙の上下に置けばよい)。
/// 表は、入りきらない行を次のページへ送り、ページ数は表の行数で決まる(`{page}`・`{pages}` で出せる)。
/// 固定ラベルは [labels] に持ち、印刷のときに別の一覧を注入して差し替えられる([LabelCatalog.merge])。
class ReportTemplate {
  const ReportTemplate({
    this.name = '',
    this.page = const PageSetup(),
    this.elements = const [],
    this.labels,
    this.sampleData = const {},
  });

  factory ReportTemplate.fromJson(Map<String, Object?> json) => ReportTemplate(
    name: json['name'] as String? ?? '',
    page: json['page'] is Map
        ? PageSetup.fromJson(Map<String, Object?>.from(json['page'] as Map))
        : const PageSetup(),
    elements: [
      for (final e in (json['elements'] as List? ?? const []))
        if (e is Map) ReportElement.fromJson(Map<String, Object?>.from(e)),
    ],
    labels: json['labels'] is Map
        ? LabelCatalog.fromJson(Map<String, Object?>.from(json['labels'] as Map))
        : null,
    sampleData: json['sampleData'] is Map
        ? Map<String, Object?>.from(json['sampleData'] as Map)
        : const {},
  );

  /// 保存の形式の版。
  static const currentVersion = 1;

  final String name;
  final PageSetup page;
  final List<ReportElement> elements;

  /// 固定ラベル(無いときは空の一覧として扱う)。
  final LabelCatalog? labels;

  /// デザイナーの確認用のデータ(印刷では使わない。印刷のデータは呼び出し側が渡す)。
  final Map<String, Object?> sampleData;

  LabelCatalog get labelCatalog => labels ?? LabelCatalog.empty;

  ReportTemplate copyWith({
    String? name,
    PageSetup? page,
    List<ReportElement>? elements,
    LabelCatalog? labels,
    Map<String, Object?>? sampleData,
  }) => ReportTemplate(
    name: name ?? this.name,
    page: page ?? this.page,
    elements: elements ?? this.elements,
    labels: labels ?? this.labels,
    sampleData: sampleData ?? this.sampleData,
  );

  ReportElement? elementById(String id) {
    for (final e in elements) {
      if (e.id == id) return e;
    }
    return null;
  }

  /// 次の要素の id(`e1`・`e2`…のうち、まだ使っていない最小のもの)。
  String nextElementId() {
    var n = 1;
    final used = {for (final e in elements) e.id};
    while (used.contains('e$n')) {
      n++;
    }
    return 'e$n';
  }

  Map<String, Object?> toJson() => {
    'version': currentVersion,
    'name': name,
    'page': page.toJson(),
    'elements': [for (final e in elements) e.toJson()],
    'labels': labelCatalog.toJson(),
    'sampleData': sampleData,
  };
}

import 'package:localized_values/localized_values.dart';

import 'data_key.dart';
import 'paper.dart';
import 'report_element.dart';

/// 帳票の定義。値オブジェクト(Value Object)。JSON(`version: 1`)で保存・読み込みする。
///
/// 構成は 4 つの部:
/// - **共通部**: 用紙([page])・ヘッダー部の高さ([headerHeightMm])・フッター部の高さ([footerHeightMm])・
///   ダイレクト印刷のプリンタ([printerName])・固定ラベル([labels])。帳票全体の設定。
/// - **ヘッダー部**(`section: header`): 全ページに同じものを出す。用紙の上端の余白の内側から [headerHeightMm] の帯。
/// - **フッター部**(`section: footer`): 全ページに同じものを出す。用紙の下端の余白の内側から [footerHeightMm] の帯。
/// - **データ部**(`section: body`): ヘッダーとフッターの間。表(明細)は、行がページをまたいで流れる(2 ページ目からは、データ部の全体を使う)。
///   表以外の要素(宛先など)は、先頭ページだけ。
///
/// 要素は、後ろにあるものほど手前に描く。ページ番号は、ライブラリが決める(呼び出し側が渡すのは開始番号だけ)。
class ReportTemplate {
  const ReportTemplate({
    this.name = '',
    this.page = const PageSetup(),
    this.headerHeightMm = 0,
    this.footerHeightMm = 0,
    this.printerName = '',
    this.directPrint = false,
    this.elements = const [],
    this.labels,
    this.sampleData = const {},
    this.dataKeys = const [],
  });

  factory ReportTemplate.fromJson(Map<String, Object?> json) => ReportTemplate(
    name: json['name'] as String? ?? '',
    page: json['page'] is Map
        ? PageSetup.fromJson(Map<String, Object?>.from(json['page'] as Map))
        : const PageSetup(),
    headerHeightMm: (json['headerHeightMm'] as num?)?.toDouble() ?? 0,
    footerHeightMm: (json['footerHeightMm'] as num?)?.toDouble() ?? 0,
    printerName: json['printer'] as String? ?? '',
    directPrint: json['directPrint'] as bool? ?? false,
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
    dataKeys: DataKey.listFromJson(json['dataKeys']),
  );

  /// 保存の形式の版。
  static const currentVersion = 1;

  final String name;
  final PageSetup page;

  /// ヘッダー部の高さ(mm。余白の内側。0 は無し)。
  final double headerHeightMm;

  /// フッター部の高さ(mm。余白の内側。0 は無し)。
  final double footerHeightMm;

  /// ダイレクト印刷のプリンタの名前(空は指定なし = 既定のプリンタ)。アプリの指定があれば、そちらが優先する。
  final String printerName;

  /// 即時印刷(true のとき、台帳の「印刷」ボタンは、プレビュー・ダイアログを出さず、決まったプリンタへすぐ送る。
  /// プリンタは、アプリの指定 > [printerName] > 既定)。false は、印刷ダイアログを出す。
  final bool directPrint;
  final List<ReportElement> elements;

  /// 固定ラベル(無いときは空の一覧として扱う)。
  final LabelCatalog? labels;

  /// デザイナーの確認用のデータ(印刷では使わない。印刷のデータは呼び出し側が渡す)。
  final Map<String, Object?> sampleData;

  /// この帳票に差し込めるデータのキー(画面が渡す変数名)。空のときは、キーを決めない(自由に書く)。
  /// 持つときは、値のパス・表の行・列を、このキーの中から選ぶ(検査 `unknownKey` が、一覧に無いものを知らせる)。
  final List<DataKey> dataKeys;

  LabelCatalog get labelCatalog => labels ?? LabelCatalog.empty;

  /// データ部の上端(mm)。
  double get dataTopMm => page.marginMm + headerHeightMm;

  /// データ部の下端(mm)。
  double get dataBottomMm => page.heightMm - page.marginMm - footerHeightMm;

  /// ヘッダー部の下端(mm)。
  double get headerBottomMm => page.marginMm + headerHeightMm;

  /// フッター部の上端(mm)。
  double get footerTopMm => page.heightMm - page.marginMm - footerHeightMm;

  /// **データ部の表**(明細)。データ部の最初の表。ストリームで受け取った明細は、この表に流す。無ければ null。
  ReportElement? get dataTable {
    for (final e in elements) {
      if (e.kind == ElementKind.table && e.section == ReportSection.body) {
        return e;
      }
    }
    return null;
  }

  ReportTemplate copyWith({
    String? name,
    PageSetup? page,
    double? headerHeightMm,
    double? footerHeightMm,
    String? printerName,
    bool? directPrint,
    List<ReportElement>? elements,
    LabelCatalog? labels,
    Map<String, Object?>? sampleData,
    List<DataKey>? dataKeys,
  }) => ReportTemplate(
    name: name ?? this.name,
    page: page ?? this.page,
    headerHeightMm: headerHeightMm ?? this.headerHeightMm,
    footerHeightMm: footerHeightMm ?? this.footerHeightMm,
    printerName: printerName ?? this.printerName,
    directPrint: directPrint ?? this.directPrint,
    elements: elements ?? this.elements,
    labels: labels ?? this.labels,
    sampleData: sampleData ?? this.sampleData,
    dataKeys: dataKeys ?? this.dataKeys,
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
    'headerHeightMm': headerHeightMm,
    'footerHeightMm': footerHeightMm,
    'printer': printerName,
    'directPrint': directPrint,
    'elements': [for (final e in elements) e.toJson()],
    'labels': labelCatalog.toJson(),
    'sampleData': sampleData,
    if (dataKeys.isNotEmpty) 'dataKeys': [for (final k in dataKeys) k.toJson()],
  };
}

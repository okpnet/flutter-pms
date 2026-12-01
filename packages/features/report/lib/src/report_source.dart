import 'dart:convert';

import 'package:localized_values/localized_values.dart';
import 'package:report_template/report_template.dart';

/// 出力できる帳票の 1 件(一覧の表示用)。
class ReportSummary {
  const ReportSummary({
    required this.id,
    required this.name,
    this.isStandard = false,
    this.isBundled = false,
    this.revision = 0,
  });

  final String id;

  /// 帳票の名前(言語別)。
  final LocalizedValues name;

  /// その画面の標準か(DB の標準。DB に標準が無いときは、同梱の標準)。
  final bool isStandard;

  /// 同梱(コードで持つ)の帳票か。
  final bool isBundled;

  /// DB のレポートの版(0 は版を持たない)。
  final int revision;
}

/// 帳票の定義と、差し込むデータ([ReportInput]。共通値 + 明細。明細はテキストのストリームでもよい)。
class ReportBundle {
  const ReportBundle({required this.template, required this.input, this.catalog});

  final ReportTemplate template;
  final ReportInput input;

  /// この帳票に差し込めるキーと確認用のデータ(提供元が教えるとき。無いときは null)。「キーを書き出す」に使う。
  final DataKeyCatalog? catalog;
}

/// 帳票の取得元(定義とデータ)。画面は取得元を知らない(アプリが Provider で差し込む)。
///
/// 既定は組み込みの見本([BundledReportSource])。DB・ファイルから取る実装は、帳票の運用を決めるときに足す。
/// パターン: Strategy(取得元の差し替え)。
abstract interface class IReportSource {
  Future<List<ReportSummary>> list();

  /// 帳票の定義とデータを読む。無いときは [StateError]。
  Future<ReportBundle> load(String id);
}

/// 組み込みの見本の取得元(メモリ上)。請求書と、バーコードの票。
class BundledReportSource implements IReportSource {
  const BundledReportSource();

  static const invoiceId = 'sample_invoice';
  static const barcodeId = 'sample_barcode';

  /// 明細 5,000 行を、JSON Lines のストリームで差す見本(大容量の流し込みの確認用)。
  static const largeId = 'sample_invoice_large';
  static const largeRows = 5000;

  @override
  Future<List<ReportSummary>> list() async => [
    ReportSummary(
      id: invoiceId,
      name: LocalizedValues({'ja': '請求書(見本)', 'en': 'Invoice (sample)'}),
    ),
    ReportSummary(
      id: largeId,
      name: LocalizedValues({
        'ja': '請求書(明細 5,000 行・ストリーム)',
        'en': 'Invoice (5,000 rows, streamed)',
      }),
    ),
    ReportSummary(
      id: barcodeId,
      name: LocalizedValues({'ja': 'バーコードの票(見本)', 'en': 'Barcode sheet (sample)'}),
    ),
  ];

  @override
  Future<ReportBundle> load(String id) async {
    switch (id) {
      case invoiceId:
        final t = sampleInvoiceTemplate();
        return ReportBundle(template: t, input: ReportInput(common: t.sampleData));
      case largeId:
        final t = sampleInvoiceTemplate();
        return ReportBundle(
          template: t,
          input: ReportInput(common: t.sampleData, jsonLines: _largeRows()),
        );
      case barcodeId:
        final t = _barcodeSheet();
        return ReportBundle(template: t, input: ReportInput(common: t.sampleData));
    }
    throw StateError('帳票が見つかりません: $id');
  }

  /// 明細を 1 行ずつ作る(メモリに全部は持たない)。
  static Stream<String> _largeRows() async* {
    for (var i = 1; i <= largeRows; i++) {
      final row = {
        'name': '部品 $i',
        'quantity': i % 20 + 1,
        'price': 1000 + i % 50 * 10,
        'amount': (i % 20 + 1) * (1000 + i % 50 * 10),
      };
      yield '${jsonEncode(row)}\n';
      if (i % 500 == 0) await Future<void>.delayed(Duration.zero);
    }
  }

  /// バーコードの体系(コード + シンボル)の見本。1 次元は最大文字数で固定、QR は箱に合わせて拡縮。
  static ReportTemplate _barcodeSheet() => ReportTemplate(
    name: barcodeId,
    page: const PageSetup(),
    elements: [for (final e in _barcodeElements) BarcodeLayout.normalize(e)],
    labels: _barcodeLabels,
    sampleData: const {
      'order': {'name': '部品 A の組立', 'code': 'WP', 'symbol': '0001234'},
    },
  );

  static const _barcodeElements = [
      ReportElement(
        id: 'e1',
        kind: ElementKind.label,
        labelKey: 'sheet.title',
        x: 15,
        y: 15,
        w: 120,
        h: 12,
        fontSize: 18,
        bold: true,
      ),
      ReportElement(
        id: 'e2',
        kind: ElementKind.label,
        labelKey: 'sheet.order',
        x: 15,
        y: 35,
        w: 30,
        h: 8,
        bold: true,
      ),
      ReportElement(
        id: 'e3',
        kind: ElementKind.field,
        binding: 'order.name',
        x: 45,
        y: 35,
        w: 90,
        h: 8,
        borderWidth: 0.2,
      ),
      ReportElement(
        id: 'e4',
        kind: ElementKind.barcode,
        barcodeType: 'code128',
        text: '{order.code}{order.symbol}',
        maxLength: 16,
        x: 15,
        y: 55,
        h: 22,
        fontSize: 9,
      ),
      ReportElement(
        id: 'e5',
        kind: ElementKind.barcode,
        barcodeType: 'qrCode',
        text: '{order.code}{order.symbol}',
        barcodeFit: true,
        x: 15,
        y: 90,
        w: 45,
        h: 52,
        fontSize: 9,
      ),
  ];

  static final _barcodeLabels = LabelCatalog.fromJson({
    'base': 'ja',
    'labels': {
      'sheet.title': {'ja': '作業指示書のバーコード', 'en': 'Work order barcodes'},
      'sheet.order': {'ja': '作業指示', 'en': 'Work order'},
    },
  });
}

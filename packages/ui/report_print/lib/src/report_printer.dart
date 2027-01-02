import 'dart:typed_data';

import 'package:printing/printing.dart';

/// プリンタ 1 台(`printing` の型を、外へ出さない)。
class PrinterInfo {
  const PrinterInfo({
    required this.name,
    this.url = '',
    this.isDefault = false,
    this.isAvailable = true,
  });

  /// 表示名・指定に使う名前(Windows ではプリンタ名)。
  final String name;

  /// OS が使う識別子(`printing` の `Printer.url`)。
  final String url;

  /// 既定のプリンタか。
  final bool isDefault;
  final bool isAvailable;

  Map<String, Object?> toJson() => {
    'name': name,
    'url': url,
    'isDefault': isDefault,
    'isAvailable': isAvailable,
  };
}

/// 帳票(PDF)を印刷する窓口。画面・ViewModel はこの型だけを知る(テストでは代役に差し替える)。
///
/// パターン: Facade / Gateway(`printing` の窓口)。
abstract interface class IReportPrinter {
  /// 使えるプリンタの一覧。取得できない環境では空。
  Future<List<PrinterInfo>> listPrinters();

  /// システムの印刷ダイアログを出して、印刷する(取り消しは false)。
  Future<bool> printWithDialog(Uint8List pdf, {String name});

  /// **ダイレクト印刷**: ダイアログもプレビューも出さずに、[printer] へ送る。
  Future<bool> directPrint(Uint8List pdf, PrinterInfo printer, {String name});
}

/// 本番の実装(`printing` ライブラリ)。
class PrintingReportPrinter implements IReportPrinter {
  const PrintingReportPrinter();

  @override
  Future<List<PrinterInfo>> listPrinters() async {
    try {
      final info = await Printing.info();
      if (!info.canListPrinters) return const [];
      return [
        for (final p in await Printing.listPrinters())
          PrinterInfo(
            name: p.name,
            url: p.url,
            isDefault: p.isDefault,
            isAvailable: p.isAvailable,
          ),
      ];
    } on Object {
      return const [];
    }
  }

  @override
  Future<bool> printWithDialog(Uint8List pdf, {String name = 'Document'}) =>
      Printing.layoutPdf(onLayout: (_) async => pdf, name: name);

  @override
  Future<bool> directPrint(
    Uint8List pdf,
    PrinterInfo printer, {
    String name = 'Document',
  }) async => await Printing.directPrintPdf(
    printer: Printer(
      url: printer.url.isEmpty ? printer.name : printer.url,
      name: printer.name,
    ),
    onLayout: (_) async => pdf,
    name: name,
  );
}

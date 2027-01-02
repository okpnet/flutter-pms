import 'report_printer.dart';

/// ダイレクト印刷のプリンタを、何で決めたか。
enum PrinterSource {
  /// アプリ(pms_app・pms_app_example)の指定。
  app,

  /// 帳票の共通部の指定。
  report,

  /// 既定のプリンタ。
  defaultPrinter,
}

/// ダイレクト印刷のプリンタが決まらない理由(画面が文字にする)。
enum PrinterProblem {
  /// 指定(アプリまたは帳票の共通部)の名前のプリンタが、見つからない・使えない。
  specifiedNotFound,

  /// 指定が無く、既定のプリンタも無い。
  noPrinterAvailable,
}

/// [PrinterResolver.resolve] の結果。決まったとき [printer]、決まらないとき [problem]。
class PrinterResolution {
  const PrinterResolution.chosen(
    PrinterInfo this.printer,
    PrinterSource this.source,
  ) : problem = null,
      specifiedName = '';

  const PrinterResolution.failed(
    PrinterProblem this.problem, {
    this.specifiedName = '',
  }) : printer = null,
       source = null;

  final PrinterInfo? printer;
  final PrinterSource? source;
  final PrinterProblem? problem;

  /// 見つからなかった指定の名前([PrinterProblem.specifiedNotFound] のとき)。
  final String specifiedName;

  bool get isChosen => printer != null;
}

/// ダイレクト印刷のプリンタの決め方。
///
/// 優先順位: **アプリの指定 > 帳票の共通部の指定 > 既定のプリンタ**。
/// 指定した名前のプリンタが無いときは、別のプリンタへ回さず、[PrinterProblem.specifiedNotFound] にする
/// (意図しないプリンタに出さないため)。指定が無く、既定のプリンタも無いときは [PrinterProblem.noPrinterAvailable]
/// (プレビューには切り替えない)。名前の比較は、前後の空白と大文字小文字を無視する。
class PrinterResolver {
  const PrinterResolver();

  PrinterResolution resolve({
    String appPrinter = '',
    String reportPrinter = '',
    required List<PrinterInfo> printers,
  }) {
    final usable = [
      for (final p in printers)
        if (p.isAvailable) p,
    ];
    PrinterResolution? byName(String name, PrinterSource source) {
      final n = name.trim().toLowerCase();
      if (n.isEmpty) return null;
      for (final p in usable) {
        if (p.name.trim().toLowerCase() == n ||
            p.url.trim().toLowerCase() == n) {
          return PrinterResolution.chosen(p, source);
        }
      }
      return PrinterResolution.failed(
        PrinterProblem.specifiedNotFound,
        specifiedName: name.trim(),
      );
    }

    final app = byName(appPrinter, PrinterSource.app);
    if (app != null) return app;
    final report = byName(reportPrinter, PrinterSource.report);
    if (report != null) return report;
    for (final p in usable) {
      if (p.isDefault)
        return PrinterResolution.chosen(p, PrinterSource.defaultPrinter);
    }
    return const PrinterResolution.failed(PrinterProblem.noPrinterAvailable);
  }
}

/// 帳票(PDF)の印刷・印刷プレビュー・ダイレクト印刷(`printing` ライブラリ)と、ダイレクト印刷のプリンタの決め方。
///
/// 窓口は [IReportPrinter](本番は [PrintingReportPrinter])、プリンタの決定は [PrinterResolver]
/// (アプリの指定 > 帳票の共通部 > 既定)、プレビューは [ReportPdfPreview]。使い方は `doc/contents/usage.md`。
library;

export 'src/printer_resolver.dart';
export 'src/report_pdf_preview.dart';
export 'src/report_printer.dart';

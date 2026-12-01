# report_print の使い方

## ダイレクト印刷のプリンタを決める
```dart
final printer = const PrintingReportPrinter();
final printers = await printer.listPrinters();
final r = const PrinterResolver().resolve(
  appPrinter: 'Label-Zebra',          // アプリの指定(空は指定なし)
  reportPrinter: template.printerName, // 帳票の共通部の指定
  printers: printers,
);
if (r.isChosen) {
  await printer.directPrint(pdfBytes, r.printer!, name: 'invoice');
} else {
  // r.problem: specifiedNotFound(r.specifiedName)・noPrinterAvailable。印刷せず、通知する
}
```

## 印刷プレビュー・印刷ダイアログ
```dart
ReportPdfPreview(pdf: pdfBytes, documentName: 'invoice'); // PdfPreview(印刷ボタンつき)
await printer.printWithDialog(pdfBytes, name: 'invoice');   // システムの印刷ダイアログ
```

## テスト
`IReportPrinter` を実装した代役を渡す(`listPrinters` が返す一覧・`directPrint` の送り先を記録する)。`packages/features/report/test/report_test.dart` が例。

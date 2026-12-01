# report_template の使い方

## 帳票の定義(JSON)

```json
{
  "version": 1,
  "name": "invoice",
  "page": { "paper": "a4", "landscape": false, "marginMm": 10 },
  "elements": [
    { "id": "e1", "kind": "label", "labelKey": "invoice.title", "x": 60, "y": 12, "w": 90, "h": 12, "fontSize": 20, "bold": true, "align": "center" },
    { "id": "e2", "kind": "field", "binding": "customer.name", "x": 36, "y": 32, "w": 80, "h": 8 },
    { "id": "e3", "kind": "table", "rowsBinding": "items", "x": 12, "y": 48, "w": 186, "h": 120, "rowHeight": 8,
      "columns": [ { "labelKey": "invoice.item", "field": "name", "widthMm": 96 },
                   { "labelKey": "invoice.amount", "field": "amount", "widthMm": 35, "align": "right", "format": "number:0" } ] },
    { "id": "e4", "kind": "text", "text": "{page} / {pages}", "x": 90, "y": 280, "w": 30, "h": 6 }
  ],
  "labels": { "base": "ja", "labels": { "invoice.title": { "ja": "請求書", "en": "Invoice" } } }
}
```

要素の種類: `text`(固定の文字。`{変数}`・`{page}`・`{pages}`・`{today}`)・`label`(固定ラベル)・`field`(データの値)・`rect`・`line`・`table`・`barcode`。

バーコード: `{"kind":"barcode","barcodeType":"qrCode","text":"{order.symbol}","maxLength":30,"moduleWidthMm":0.4,"barcodeFit":false,"showText":true,"x":15,"y":20}`。`barcodeType` は `code128`・`code39`・`ean13`・`ean8`・`upcA`・`itf`・`qrCode`・`dataMatrix`。`barcodeFit` が偽なら、`maxLength` と `moduleWidthMm` で大きさが決まる(`BarcodeLayout.naturalSize(element)` が、箱の幅・高さを返す)。真なら、`w` × `h` の箱に合わせて拡縮する。

データの渡し方(共通値・明細のストリーム)・ページ番号・部の構成・印刷までの流れは、[data_flow.md](data_flow.md)。

## PDF にする

```dart
final template = ReportTemplate.fromJson(jsonDecode(text) as Map<String, Object?>);
final fonts = await loadBundledPdfFonts(); // markdown_pdf
final bytes = await const ReportPdfRenderer().render(
  template,
  fonts: ReportFonts(regular: fonts.regular, bold: fonts.bold),
  data: {'customer': {'name': '株式会社サンプル'}, 'items': [...]},
  language: 'en',                                  // 固定ラベルの言語
  injectedLabels: LabelCatalog.fromJson(overrides), // 外から注入(帳票のラベルを上書き)
);
```

## 検査

```dart
final problems = const ReportValidator().validate(template, languages: ['ja', 'en']);
```
問題の種類は `ReportProblemKind`。文にするのは画面側(多言語)。

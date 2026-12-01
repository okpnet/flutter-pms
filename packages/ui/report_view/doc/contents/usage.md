# report_view の使い方

## 帳票を表示する(プレビュー)
```dart
final template = ReportTemplate.fromJson(json);
final resolver = ReportResolver(template: template, data: data, language: 'en');
ReportPageView(template: template, resolver: resolver, zoom: 2, page: 1);
```
表の行が多いとき、ページは `resolver.pageCount` まで。`page` を変えて切り替える。

## 要素ごとの操作を差し込む(デザイナー)
```dart
ReportPageView(
  template: template,
  resolver: resolver,
  showMarginGuide: true,
  onBackgroundTap: () => select(null),
  elementBuilder: (context, element, content) => Positioned(
    left: element.x * zoom,
    top: element.y * zoom,
    child: GestureDetector(onTap: () => select(element.id), child: content),
  ),
);
```
`content`(要素の表示)は `ReportElementView`。選択の枠・ドラッグの当たり判定は、呼び出し側が足す。

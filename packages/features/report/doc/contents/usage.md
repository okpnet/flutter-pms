# report の使い方

## アプリに載せる
`apps/pms_app/lib/services/features/feature_modules.dart` の一覧に `ReportModule()` を足す(済み)。メニューは「帳票」のグループ、パスは `/report`。他の機能から開くときは `report_api.dart` の `reportDestination`。

## 帳票の取得元を差し替える
```dart
class MyReportSource implements IReportSource {
  @override
  Future<List<ReportSummary>> list() async => [...];
  @override
  Future<ReportBundle> load(String id) async => ReportBundle(template: ..., data: ...);
}

ProviderScope(overrides: [reportSourceProvider.overrideWithValue(MyReportSource())], child: ...);
```
帳票の定義(JSON)は `tools/report_designer` で作る(`ReportTemplate.fromJson`)。

## 画面の文字を足す・差し替える
```dart
class MyReportModule extends ReportModule {
  const MyReportModule();
  @override
  LabelCatalog appLabels(WidgetRef ref) => LabelCatalog.fromJson({...}); // 共通のラベル
}
```
機能の固定ラベルは `reportLabels()`。同じキーを、後から `LabelCatalog.merge` で上書きできる。

## MVVM の機能を足すとき(この機能が手本)
1.  `ViewModel`(画面の部品を知らない)と `ScreenView`(状態・処理を持たない)を書く(`screen_mvvm`)。
1.  `ScreenFeature`(id・パス・題名のキー・メニューのグループ・固定ラベル・画面)を宣言し、`ScreenFeatureModule` のサブクラスで返す(`feature_shared`)。
1.  アプリの `featureModules` に足し、メニューのグループの並び・アイコン(`app_main_frame.dart`)・アクセスパス(`access_paths.csv`)を足す。

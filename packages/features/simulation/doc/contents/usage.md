# 使い方

アプリが取得元を差し込み、`SimulationModule` を登録する(`pms_app` は `simulationOverrides()` と `feature_modules.dart`)。

```dart
// pms_app: GraphQL に接続するときは DB の関数、しないときは見本の条件
simulationGatewayProvider.overrideWith((ref) => GraphqlSimulationGateway(client));
```

1. 画面を開くと条件を読み込み、候補なしの結果が出る。
1. 「候補を追加」で、品目・数量・希望納期(yyyy-MM-dd)・特急を入れ、「計算する」。
1. 結果の表で、完了日・余裕日数・候補による変化を見る。負荷のグラフで、粒度・設備を切り替える。
1. 設定(移動時間・段取り替え・残業・作業者・仕入先の遅れ・不良率)を入れて、「計算する」で比べる。
1. 「MRP の事前検証」のタブで、顧客と希望納期を入れた候補を MRP にかける(運用のデータは変わらない)。

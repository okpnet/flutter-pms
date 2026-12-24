# entity_operation の使い方

受注と発注の両方に現れる「追記のみの操作」(返品・支給など)を、機能として足すときの手順。

## 1. 操作の入力画面の定義(手書き)
```dart
EntityDefinition returnOperationDefinition(TradeSide side) => EntityDefinition(
  key: side.operationKey('return'), // actorderreturn / actpurreturn
  inMenu: false,       // メニューには出さない(行の操作から開く)
  confirmSave: true,   // 追記のみ: 保存の前に確認
  fields: [ /* target(hidden)・item(読み取り専用)・数量・理由 など */ ],
);
```
`target` に明細の id、`item` に行の品目が、行の操作から渡る(`TradeSide.rowAction`)。

## 2. 取得元(DB の関数を 1 回呼ぶ)
```dart
class ReturnRegisterRepository extends AppendOnlyOperationRepository {
  @override
  Future<EntityRecord> execute(EntityRecord record) async {
    final ctx = await contextSource.read(side, detailId); // 伝票・品目・相手先(TradeContextSource)
    final r = await client.mutate$ReturnRegisterPageCall(...);
    checkOperation(r.exception); // GraphQL の失敗 → OperationFailure(errcode)
    return EntityRecord(id: newId, values: record.values);
  }
}
```
`OperationFailure` は土台が変換する(`OPR02` → 数量の項目のエラー、`OPR01` 対象なし、`OPR00`・`OPR03` 実行できない、`NETWORK` 接続できない。知らない errcode はそのまま)。

## 3. 相手の台帳へ行の操作を足す(機能の追加・削除)
```dart
class TradeReturnModule extends EntityFeatureModule {
  @override
  Map<String, List<RowAction>> get rowActionContributions => {
    for (final side in TradeSide.values)
      side.detailEntityKey: [
        side.rowAction(operation: 'return', actionKey: 'do_${side.keyInfix}_return',
            whenNone: ['cancel_closed'], labels: {'ja': '返品', 'en': 'Return'}),
      ],
  };
}
```
受注・発注の機能は、この機能を知らない。アプリの `featureModules` から外せば、操作は出ない。名称(`labels`)は、操作自身が持つ(相手の機能の言語ファイルには無いため)。

## 4. アプリへ組み込む
`featureModules` にモジュール、`graphql_overrides.dart` に取得元(`...tradeReturnRepositories(client)`)を足す。

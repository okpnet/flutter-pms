# trade_shipping ソフトウェア設計記述(SDD)

> このファイルは `tools/doc_gen`(`dart run tools/doc_gen/bin/doc_gen.dart`)が、ソース・pubspec・CLAUDE.md・テストから生成した。手で足す内容は、末尾の「補足(手書き)」の枠の中に書く(再生成しても残る)。

## 1. 概要

trade_shipping: 出荷実績 機能の実装(出荷オーダー明細の行の操作「出荷実績を登録」)。アプリだけがこのパッケージに依存する。入っていなければ、出荷オーダーの台帳に操作は出ない。

- 層: features(1 機能 = 1 パッケージの画面・ルート・ハンドラ)
- 要求は `doc/SRS.md`(同じフォルダ)に書く。システム全体の設計は、ルートの `doc/SDD.md`。

## 2. 構成

| 項目 | 内容 |
|---|---|
| 場所 | `packages/features/trade_shipping` |
| Dart ファイル(生成物を除く) | 9 |
| `lib/src` の分け方 | `entities(3)`、`graphql(2)`、`i18n(1)` |
| 多言語(slang) | あり |
| example(単体で画面を確認するアプリ) | なし |
| 使い方・画面イメージ(`doc/contents`) | なし |

## 3. 公開面と主要な型

### 3.1 手書きの公開面

| 名前 | 種類 | 責務 | 定義 |
|---|---|---|---|
| `tradeShippingRepositories` | 関数 | 出荷実績の取得元(GraphQL 版)。アプリ(`pms_app` の `graphql_overrides.dart`)が | `lib/src/graphql/shipping_operation_repositories.dart` |
| `TradeShippingModule` | クラス | 出荷実績をアプリへ組み込むための口。 | `lib/src/trade_shipping_module.dart` |
| `shipRecordKey` | 定数・その他 |  | `lib/src/entities/trade_shipping_definitions.dart` |

## 4. デザインパターン

| 型 | パターン(コメントの記述) | 定義 |
|---|---|---|
| `ShippingHistoryRepository` | Adapter(ビューの行 → 画面の [EntityRecord]) | `lib/src/graphql/shipping_history_repository.dart` |
| `ShippingRecordRepository` | Adapter(画面の入力と DB の関数の呼び出しを変換する) | `lib/src/graphql/shipping_operation_repositories.dart` |

## 5. 依存関係

- 依存先(ワークスペース内): `feature_shared`、`entity_operation`、`entity_screens`、`data_strategist`、`sales_model`
- 利用元: `pms_app`(アプリ)
- 外部パッケージ: `flutter_riverpod`、`slang`、`graphql`

## 6. 設計上の決定(`CLAUDE.md` より)

- **画面**: 出荷オーダー明細(`shipline`。出荷予定の子の台帳)の「操作」メニューに「出荷実績を登録」を足す。選んだ行の id が入力画面へ渡り、予定の数量が出荷数量の初期値になる。
- **入れる・外す(機能の追加・削除)**: `pms_app` の `featureModules` に `TradeShippingModule`、`graphql_overrides.dart` に `tradeShippingRepositories(client)` を足すと有効、外すと無効。出荷予定の機能(`sales`)は、この機能を知らない(`rowActionContributions…
- **参照するモデル**: `packages/model_providers/sales_model`(`ShippingRecordRegisterPageCall`。同じモデルを `sales` も使う)。
- **実装の指針**: `TradeShippingModule`(`lib/src/trade_shipping_module.dart`。`EntityFeatureModule`)。公開は `lib/trade_shipping.dart`、契約は `lib/trade_shipping_api.dart`(実体のキー)。

## 7. エラー処理・ログ

- このライブラリは、ログを直接出さない(エラーは例外・結果の型で呼び出し側へ返す)。
- エラーは、文字列ではなく種類(列挙型・例外の型)で持ち、画面が表示するときに文字にする。

## 8. テスト方針

テストファイル: `test/trade_shipping_test.dart`(8)

データの取得元は `IDataRepository`(`data_strategist`)で受け、テストは `data_test_harness`(`dev_dependencies` だけ)の代役を使う。サーバーを使うテストは `serverTest`(接続できなければ中止)で、サーバーのデータは変えない。

## 補足(手書き)

<!-- manual:begin -->
<!-- manual:end -->

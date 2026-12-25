# trade_return ソフトウェア設計記述(SDD)

> このファイルは `tools/doc_gen`(`dart run tools/doc_gen/bin/doc_gen.dart`)が、ソース・pubspec・CLAUDE.md・テストから生成した。手で足す内容は、末尾の「補足(手書き)」の枠の中に書く(再生成しても残る)。

## 1. 概要

trade_return: 返品 機能の実装(受注明細・発注明細の行の操作「返品」。顧客からの返品・仕入先への返品)。アプリだけがこのパッケージに依存する。入っていなければ、受注・発注の台帳に操作は出ない。

- 層: features(1 機能 = 1 パッケージの画面・ルート・ハンドラ)
- 要求は `doc/SRS.md`(同じフォルダ)に書く。システム全体の設計は、ルートの `doc/SDD.md`。

## 2. 構成

| 項目 | 内容 |
|---|---|
| 場所 | `packages/features/trade_return` |
| Dart ファイル(生成物を除く) | 9 |
| `lib/src` の分け方 | `entities(3)`、`graphql(2)`、`i18n(1)` |
| 多言語(slang) | あり |
| example(単体で画面を確認するアプリ) | なし |
| 使い方・画面イメージ(`doc/contents`) | なし |

## 3. 公開面と主要な型

### 3.1 手書きの公開面

| 名前 | 種類 | 責務 | 定義 |
|---|---|---|---|
| `tradeReturnRepositories` | 関数 | 返品の取得元(GraphQL 版)。返品の入力画面(受注側・発注側)と、返品区分の選択肢。 | `lib/src/graphql/return_operation_repositories.dart` |
| `TradeReturnModule` | クラス | 返品をアプリへ組み込むための口。 | `lib/src/trade_return_module.dart` |
| `returnOperationKeyOf` | 関数 | 返品の入力画面の実体のキー(`actorderreturn`・`actpurreturn`)。 | `lib/src/entities/trade_return_definitions.dart` |
| `returnKindReceiveKey` | 定数・その他 |  | `lib/src/entities/trade_return_definitions.dart` |
| `returnKindSendKey` | 定数・その他 |  | `lib/src/entities/trade_return_definitions.dart` |

## 4. デザインパターン

| 型 | パターン(コメントの記述) | 定義 |
|---|---|---|
| `ReturnHistoryRepository` | Adapter(ビューの行 → 画面の [EntityRecord]) | `lib/src/graphql/return_history_repository.dart` |
| `ReturnRegisterRepository` | Adapter(画面の入力と DB の関数の呼び出しを変換する) | `lib/src/graphql/return_operation_repositories.dart` |

## 5. 依存関係

- 依存先(ワークスペース内): `feature_shared`、`entity_operation`、`entity_screens`、`data_strategist`、`return_model`
- 利用元: `pms_app`(アプリ)
- 外部パッケージ: `flutter_riverpod`、`slang`、`graphql`

## 6. 設計上の決定(`CLAUDE.md` より)

- **画面**: 受注明細の台帳の上部の「操作」メニューに「返品」、発注明細の台帳に「仕入先へ返品」を足す(全部キャンセル済み = `cancel_closed` の行には出さない)。選んだ行の明細・品目が入力画面へ渡る。
- **入れる・外す(機能の追加・削除)**: アプリ(`pms_app`)の `featureModules` に 1 行(モジュール)と、`graphql_overrides.dart` に 1 行(取得元)を足すと有効になり、外すと無効になる(アプリの購入で、機能を足す・外す)。
- **参照するモデル**: `packages/model_providers/return_model`(`ReturnRegisterPageCall`・`ReturnKindPage`・明細・伝票の文脈の読み込み `Return*ContextPage`)。
- **実装の指針**: `TradeReturnModule`(`lib/src/trade_return_module.dart`。`EntityFeatureModule`)。公開は `lib/trade_return.dart`(モジュールと取得元の入口 `tradeReturnRepositories`)・契約は `lib/trade_return_api.dart`(実体…

## 7. エラー処理・ログ

- このライブラリは、ログを直接出さない(エラーは例外・結果の型で呼び出し側へ返す)。
- エラーは、文字列ではなく種類(列挙型・例外の型)で持ち、画面が表示するときに文字にする。

## 8. テスト方針

テストファイル: `test/trade_return_test.dart`(9)

データの取得元は `IDataRepository`(`data_strategist`)で受け、テストは `data_test_harness`(`dev_dependencies` だけ)の代役を使う。サーバーを使うテストは `serverTest`(接続できなければ中止)で、サーバーのデータは変えない。

## 補足(手書き)

<!-- manual:begin -->
<!-- manual:end -->

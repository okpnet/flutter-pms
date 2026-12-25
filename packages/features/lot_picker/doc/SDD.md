# lot_picker ソフトウェア設計記述(SDD)

> このファイルは `tools/doc_gen`(`dart run tools/doc_gen/bin/doc_gen.dart`)が、ソース・pubspec・CLAUDE.md・テストから生成した。手で足す内容は、末尾の「補足(手書き)」の枠の中に書く(再生成しても残る)。

## 1. 概要

lot_picker: ロットの選択(在庫のあるロットを選ぶ選択画面専用の台帳)。支給・返品など、ロットを選ぶ機能が、実体のキー(lotvalpick)だけで使う。アプリだけがこのパッケージに依存する。

- 層: features(1 機能 = 1 パッケージの画面・ルート・ハンドラ)
- 要求は `doc/SRS.md`(同じフォルダ)に書く。システム全体の設計は、ルートの `doc/SDD.md`。

## 2. 構成

| 項目 | 内容 |
|---|---|
| 場所 | `packages/features/lot_picker` |
| Dart ファイル(生成物を除く) | 7 |
| `lib/src` の分け方 | `entities(2)`、`graphql(1)`、`i18n(1)` |
| 多言語(slang) | あり |
| example(単体で画面を確認するアプリ) | なし |
| 使い方・画面イメージ(`doc/contents`) | なし |

## 3. 公開面と主要な型

### 3.1 手書きの公開面

| 名前 | 種類 | 責務 | 定義 |
|---|---|---|---|
| `lotPickerRepositories` | 関数 | ロットの選択の取得元(GraphQL 版。読み取り専用)。アプリ(`pms_app` の `graphql_overrides.dart`)が | `lib/src/graphql/lot_pick_repository.dart` |
| `LotPickerModule` | クラス | ロットの選択をアプリへ組み込むための口。 | `lib/src/lot_picker_module.dart` |
| `lotValPickKey` | 定数・その他 |  | `lib/src/entities/lot_picker_definitions.dart` |

## 4. デザインパターン

| 型 | パターン(コメントの記述) | 定義 |
|---|---|---|
| `LotPickRepository` | Adapter(ビューの行 → 画面の [EntityRecord]) | `lib/src/graphql/lot_pick_repository.dart` |

## 5. 依存関係

- 依存先(ワークスペース内): `feature_shared`、`entity_screens`、`data_strategist`、`cost_model`
- 利用元: `pms_app`(アプリ)
- 外部パッケージ: `flutter_riverpod`、`slang`、`graphql`

## 6. 設計上の決定(`CLAUDE.md` より)

- **役割**: 他の機能(`trade_supply`・`trade_return` など)は、この機能に依存せず、実体のキー `'lotvalpick'` の文字列で選択画面を開く(`FieldDefinition(reference: 'lotvalpick', picker: true)`)。この機能が無いアプリでは、ロットの選択ボタンの先が無い(機能の有無はアプリの…
- **入れる・外す**: `pms_app` の `featureModules` に `LotPickerModule()`、`graphql_overrides.dart` に `...lotPickerRepositories(client)` の各 1 行。
- **実装の指針**: 公開は `lib/lot_picker.dart`(モジュールと取得元の入口)と `lib/lot_picker_api.dart`(契約 = キー `lotValPickKey` だけ)。

## 7. エラー処理・ログ

- このライブラリは、ログを直接出さない(エラーは例外・結果の型で呼び出し側へ返す)。
- エラーは、文字列ではなく種類(列挙型・例外の型)で持ち、画面が表示するときに文字にする。

## 8. テスト方針

テストファイル: `test/lot_picker_test.dart`(5)

データの取得元は `IDataRepository`(`data_strategist`)で受け、テストは `data_test_harness`(`dev_dependencies` だけ)の代役を使う。サーバーを使うテストは `serverTest`(接続できなければ中止)で、サーバーのデータは変えない。

## 補足(手書き)

<!-- manual:begin -->
<!-- manual:end -->

# return_model ソフトウェア設計記述(SDD)

> このファイルは `tools/doc_gen`(`dart run tools/doc_gen/bin/doc_gen.dart`)が、ソース・pubspec・CLAUDE.md・テストから生成した。手で足す内容は、末尾の「補足(手書き)」の枠の中に書く(再生成しても残る)。

## 1. 概要

return_model: 「返品」機能の GraphQL モデル(gql/*.yaml から生成。手で編集しない)。

- 層: model_providers(機能ごとの GraphQL モデル)
- 要求は `doc/SRS.md`(同じフォルダ)に書く。システム全体の設計は、ルートの `doc/SDD.md`。

## 2. 構成

| 項目 | 内容 |
|---|---|
| 場所 | `packages/model_providers/return_model` |
| Dart ファイル(生成物を除く) | 6 |
| `lib/src` の分け方 | `contents(5)`、`graphql(0)` |
| 多言語(slang) | なし |
| example(単体で画面を確認するアプリ) | なし |
| 使い方・画面イメージ(`doc/contents`) | なし |

## 3. 公開面と主要な型

### 3.1 モデル(`gql/*.yaml` が入口。型は graphql_codegen が生成する)

| 名前 | 種類 | 対象(テーブル・ビュー・関数) | 定義 |
|---|---|---|---|
| `ReturnPage` | 読み込み | `trans_return` | `gql/return.yaml` |
| `ReturnDetailPage` | 読み込み | `trans_return_detail` | `gql/return.yaml` |
| `ReturnVisiterPage` | 読み込み | `trans_return_visiter` | `gql/return.yaml` |
| `ReturnPageEdit` | 更新 | `trans_return` | `gql/return.yaml` |
| `ReturnDetailPageEdit` | 更新 | `trans_return_detail` | `gql/return.yaml` |
| `ReturnVisiterPageEdit` | 更新 | `trans_return_visiter` | `gql/return.yaml` |
| `ReturnRegisterPageCall` | DB 関数の呼び出し | `returnRegister` | `gql/return.yaml` |
| `ReturnOrderDetailContextPage` | 読み込み | `trans_order_detail` | `gql/return.yaml` |
| `ReturnOrderContextPage` | 読み込み | `trans_order` | `gql/return.yaml` |
| `ReturnPurchaseDetailContextPage` | 読み込み | `trans_purchase_detail` | `gql/return.yaml` |
| `ReturnPurchaseContextPage` | 読み込み | `trans_purchase` | `gql/return.yaml` |
| `ReturnHistoryPage` | 読み込み | `v_return_history` | `gql/return.yaml` |
| `ReturnKindPage` | 読み込み | `mstr_return_kind` | `gql/return_kind.yaml` |

生成の流れ: `gql/*.yaml` → `.graphql`(`tools/gql_yaml2graphql`)→ 画面用 `schema.graphql`(`tools/gql_schema_pruner`)→ `*.graphql.dart`(build_runner)。生成物の型は、対応する機能の外へ出さない。

### 3.2 手書きの公開面

| 名前 | 種類 | 責務 | 定義 |
|---|---|---|---|
| `ReturnDetailPageFilterSpec` | 抽象クラス |  | `lib/src/contents/return_detail_page_filter_spec.dart` |
| `ReturnHistoryPageFilterSpec` | 抽象クラス |  | `lib/src/contents/return_history_page_filter_spec.dart` |
| `ReturnKindPageFilterSpec` | 抽象クラス |  | `lib/src/contents/return_kind_page_filter_spec.dart` |
| `ReturnPageFilterSpec` | 抽象クラス |  | `lib/src/contents/return_page_filter_spec.dart` |
| `ReturnVisiterPageFilterSpec` | 抽象クラス |  | `lib/src/contents/return_visiter_page_filter_spec.dart` |

## 4. デザインパターン

ソースのコメントに明記したパターンは無い。

## 5. 依存関係

- 依存先(ワークスペース内): `pms_graphql`
- テスト用: `data_test_harness`
- 利用元: `trade_return`(パッケージ)
- 外部パッケージ: `graphql`、`gql`

## 6. 設計上の決定(`CLAUDE.md` より)

パッケージの `CLAUDE.md` に、個別の決定は書かれていない(ルート・層の `CLAUDE.md` に従う)。

## 7. エラー処理・ログ

- このライブラリは、ログを直接出さない(エラーは例外・結果の型で呼び出し側へ返す)。
- エラーは、文字列ではなく種類(列挙型・例外の型)で持ち、画面が表示するときに文字にする。

## 8. テスト方針

テストファイル: `test/operation_call_test.dart`(1)、`test/server_read_test.dart`(9)

データの取得元は `IDataRepository`(`data_strategist`)で受け、テストは `data_test_harness`(`dev_dependencies` だけ)の代役を使う。サーバーを使うテストは `serverTest`(接続できなければ中止)で、サーバーのデータは変えない。

## 補足(手書き)

<!-- manual:begin -->
<!-- manual:end -->

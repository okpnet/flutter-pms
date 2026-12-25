# supply_model ソフトウェア要求仕様(SRS)

> このファイルは `tools/doc_gen`(`dart run tools/doc_gen/bin/doc_gen.dart`)が、ソース・pubspec・CLAUDE.md・テストから生成した。手で足す内容は、末尾の「補足(手書き)」の枠の中に書く(再生成しても残る)。

## 1. はじめに

### 1.1 目的

supply_model: 「支給」機能の GraphQL モデル(gql/*.yaml から生成。手で編集しない)。

### 1.2 範囲

- 場所: `packages/model_providers/supply_model`(model_providers(機能ごとの GraphQL モデル))
- 種類: Flutter パッケージ
- 参照: ワークスペースのルート `CLAUDE.md`(アーキテクチャ・規則)、`doc/SRS.md`(システム全体)、このライブラリの `doc/SDD.md`(設計)。

## 2. 全体説明

### 2.1 利用元(このライブラリを使うもの)

`trade_supply`(パッケージ)

### 2.2 依存先(ワークスペース内)

`pms_graphql`

テスト用: `data_test_harness`

依存は上から下への一方向だけ(`apps → features → core → ui / model_providers / infra → foundation`)。逆向き・同じ層どうし(features どうしなど)の依存を持たない。

### 2.3 制約

- 規則は `CLAUDE.md`(ルート・層・パッケージ)に従う。名前は Flutter の慣習、クラス名は意味が通る英語の名詞。
- 生成物(`*.g.dart`・`*.graphql.dart`・`strings*.g.dart` ほか)は手で編集しない。
- GraphQL へ通信する前に、メンテナンス中・セッション切れを確認する(アプリ側。`GraphqlAccessGuard`)。

## 3. 機能要件

このライブラリは、画面ごとの GraphQL の読み込み・登録・更新・関数の呼び出しを、次のとおり提供する(`gql/*.yaml` が定義。型は生成する)。

| ID | 名前 | 種類 | 対象 | 要求 |
|---|---|---|---|---|
| FR-01 | `SupplyPage` | 読み込み | `trans_supply` | 支給(trans_supply)。receive / counterpart_owns / company_owns の組は boolean のまま扱う(場面ごとの定数にしない)。 |
| FR-02 | `SupplyDetailPage` | 読み込み | `trans_supply_detail` | 支給明細(予定を含む) |
| FR-03 | `SupplyVisiterPage` | 読み込み | `trans_supply_visiter` | 支給とロット(棚ビジター)のつなぎ。数量は棚ビジターの行が持つ |
| FR-04 | `SupplyDetailBalancePage` | 読み込み | `v_supply_detail_balance` | 支給明細ごとの予定・つないだ数量・未受入・今の数量(v_supply_detail_balance)。画面の表示は、この列の boolean で決める |
| FR-05 | `SupplyLotPage` | 読み込み | `v_visiter_valuation` | 支給で選ぶロット(v_visiter_valuation。1 行 = 在庫のあるロット)。品目・数量・仮止め・社外の所有・譲渡の判定は boolean の列 |
| FR-06 | `SupplyPageEdit` | 更新 | `trans_supply` | 支給の取り消し(remove だけを書く。~PageRemove を生成する) |
| FR-07 | `SupplyDetailPageEdit` | 更新 | `trans_supply_detail` | 支給明細の取り消し。自社手配へ切り替えるときは、その品目の支給明細を取り消して再MRP する |
| FR-08 | `SupplyVisiterPageEdit` | 更新 | `trans_supply_visiter` | 支給のつなぎの取り消し |
| FR-09 | `SupplyRegisterPageCall` | DB 関数の呼び出し | `supplyRegister` | 支給の登録(伝票・明細・ロットのつなぎ)。場面(receive・counterpart_owns・company_owns の組)は画面の選択肢から決める |
| FR-10 | `SupplyReceivePageCall` | DB 関数の呼び出し | `supplyReceive` | 顧客支給の受入・検品(合格は入庫、不合格は支給異常を登録して仮止めで入庫。入庫したロットは支給明細につなぐ) |
| FR-11 | `SupplyReceiveHoldPageCall` | DB 関数の呼び出し | `supplyReceiveHold` | 顧客支給の受入(検品の前)。仮止めで入庫し、支給明細につなぐ |
| FR-12 | `SupplyInspectPageCall` | DB 関数の呼び出し | `supplyInspect` | 顧客支給の検品。合格の数量だけ仮止めを外し、残りは支給異常を登録して仮止めのまま |
| FR-13 | `SupplyInspectablePage` | 読み込み | `v_supply_inspectable` | 検品待ちのロット(v_supply_inspectable。1 行 = 仮止めで受け入れたロット) |
| FR-14 | `SupplyOrderDetailContextPage` | 読み込み | `trans_order_detail` | 受注明細(明細の id から、受注・品目を引く) |
| FR-15 | `SupplyOrderContextPage` | 読み込み | `trans_order` | 受注(受注の id から、顧客を引く) |
| FR-16 | `SupplyPurchaseDetailContextPage` | 読み込み | `trans_purchase_detail` | 発注明細(明細の id から、発注・品目を引く) |
| FR-17 | `SupplyPurchaseContextPage` | 読み込み | `trans_purchase` | 発注(発注の id から、仕入先・外注先を引く) |

手書きの公開面は次のとおり。

| ID | 名前 | 種類 | 要求(ドキュメントコメントより) |
|---|---|---|---|
| FA-01 | `SupplyDetailBalancePageFilterSpec` | 抽象クラス |  |
| FA-02 | `SupplyDetailPageFilterSpec` | 抽象クラス |  |
| FA-03 | `SupplyInspectablePageFilterSpec` | 抽象クラス |  |
| FA-04 | `SupplyLotPageFilterSpec` | 抽象クラス |  |
| FA-05 | `SupplyOrderContextPageFilterSpec` | 抽象クラス |  |
| FA-06 | `SupplyOrderDetailContextPageFilterSpec` | 抽象クラス |  |
| FA-07 | `SupplyPageFilterSpec` | 抽象クラス |  |
| FA-08 | `SupplyPurchaseContextPageFilterSpec` | 抽象クラス |  |
| FA-09 | `SupplyPurchaseDetailContextPageFilterSpec` | 抽象クラス |  |
| FA-10 | `SupplyVisiterPageFilterSpec` | 抽象クラス |  |

## 4. 非機能要件

| ID | 要求 | このライブラリでの状態 |
|---|---|---|
| NFR-01 | ログ: 実行したときの、このライブラリが発生元のエラーだけを残す。ロガーは Riverpod(`loggerProvider`)から受ける | 該当の処理が無い、または呼び出し側が受け持つ |
| NFR-02 | 多言語: 表示する文字列は言語ファイル(slang)に置き、`localeProvider` で選ぶ | 画面の文字列を持たない、または対象外 |
| NFR-03 | バレルファイル: 使う側は 1 行の import で解決できる | `lib/supply_model.dart` ほか |
| NFR-04 | JSON 化: 公開するクラスのインスタンスを、エラー追跡のために JSON にできる(復元の目的では使わない) | 必要な型だけ(各型の `toJson`) |
| NFR-05 | テスト: 通常のテストを持つ。サーバーを使うテストは `--exclude-tags server` で除外できる | 10 件(5 節) |
| NFR-06 | 依存の向き: 上から下への一方向だけ | 2.2 のとおり |
| NFR-07 | 生成物は手で編集しない | 生成の入口(`gql/*.yaml`・`tools/entity_gen`・`dart run slang`)から再生成する |

## 5. 検証(テストが確かめている要求)

テストファイル 2 件、テストケース 10 件。

- `test/operation_call_test.dart`
  - 存在しない相手先の支給の登録は OPR00(JSON の明細が送れる)
- `test/server_read_test.dart`
  - SupplyDetailBalancePageRead
  - SupplyDetailPageRead
  - SupplyPageRead
  - SupplyVisiterPageRead
  - 遅延が制限時間を超えるとタイムアウトで終わる
  - 応答の途中・前の切断は Err(NetworkError)
  - 認証エラー(401/403)は Err(ServerError) でステータスを持つ
  - 認証ヘッダーが要求に付く
  - 切断のあと、サーバーが戻れば次の問い合わせは成功する

## 補足(手書き)

<!-- manual:begin -->
<!-- manual:end -->

# return_model ソフトウェア要求仕様(SRS)

> このファイルは `tools/doc_gen`(`dart run tools/doc_gen/bin/doc_gen.dart`)が、ソース・pubspec・CLAUDE.md・テストから生成した。手で足す内容は、末尾の「補足(手書き)」の枠の中に書く(再生成しても残る)。

## 1. はじめに

### 1.1 目的

return_model: 「返品」機能の GraphQL モデル(gql/*.yaml から生成。手で編集しない)。

### 1.2 範囲

- 場所: `packages/model_providers/return_model`(model_providers(機能ごとの GraphQL モデル))
- 種類: Flutter パッケージ
- 参照: ワークスペースのルート `CLAUDE.md`(アーキテクチャ・規則)、`doc/SRS.md`(システム全体)、このライブラリの `doc/SDD.md`(設計)。

## 2. 全体説明

### 2.1 利用元(このライブラリを使うもの)

`trade_return`(パッケージ)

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
| FR-01 | `ReturnPage` | 読み込み | `trans_return` | 返品(trans_return)。顧客からの返品は receive = true の種別、仕入先・外注先への返品は false の種別。 |
| FR-02 | `ReturnDetailPage` | 読み込み | `trans_return_detail` | 返品明細。replacement が true なら受注残・発注残に戻す(代品あり) |
| FR-03 | `ReturnVisiterPage` | 読み込み | `trans_return_visiter` | 返品とロット(棚ビジター)のつなぎ。数量は棚ビジターの行が持つ |
| FR-04 | `ReturnPageEdit` | 更新 | `trans_return` | 返品の取り消し(remove だけを書く。~PageRemove を生成する) |
| FR-05 | `ReturnDetailPageEdit` | 更新 | `trans_return_detail` | 返品明細の取り消し |
| FR-06 | `ReturnVisiterPageEdit` | 更新 | `trans_return_visiter` | 返品のつなぎの取り消し |
| FR-07 | `ReturnRegisterPageCall` | DB 関数の呼び出し | `returnRegister` | 返品の登録(伝票・明細・ロットのつなぎ)。顧客からの返品は受注側、仕入先・外注先への返品は発注側。仕入先への返品はロットから払い出す |
| FR-08 | `ReturnOrderDetailContextPage` | 読み込み | `trans_order_detail` | 受注明細(明細の id から、受注・品目を引く) |
| FR-09 | `ReturnOrderContextPage` | 読み込み | `trans_order` | 受注(受注の id から、顧客を引く) |
| FR-10 | `ReturnPurchaseDetailContextPage` | 読み込み | `trans_purchase_detail` | 発注明細(明細の id から、発注・品目を引く) |
| FR-11 | `ReturnPurchaseContextPage` | 読み込み | `trans_purchase` | 発注(発注の id から、仕入先・外注先を引く) |
| FR-12 | `ReturnHistoryPage` | 読み込み | `v_return_history` | 返品日の並べ替え・ページ分け・絞り込みを DB で行う。取り消した伝票・明細は含まれない。 |
| FR-13 | `ReturnKindPage` | 読み込み | `mstr_return_kind` | 返品区分(mstr_return_kind)。receive が true なら顧客からの返品、false なら仕入先・外注先への返品(判定は boolean。コードで分岐しない) |

手書きの公開面は次のとおり。

| ID | 名前 | 種類 | 要求(ドキュメントコメントより) |
|---|---|---|---|
| FA-01 | `ReturnDetailPageFilterSpec` | 抽象クラス |  |
| FA-02 | `ReturnHistoryPageFilterSpec` | 抽象クラス |  |
| FA-03 | `ReturnKindPageFilterSpec` | 抽象クラス |  |
| FA-04 | `ReturnPageFilterSpec` | 抽象クラス |  |
| FA-05 | `ReturnVisiterPageFilterSpec` | 抽象クラス |  |

## 4. 非機能要件

| ID | 要求 | このライブラリでの状態 |
|---|---|---|
| NFR-01 | ログ: 実行したときの、このライブラリが発生元のエラーだけを残す。ロガーは Riverpod(`loggerProvider`)から受ける | 該当の処理が無い、または呼び出し側が受け持つ |
| NFR-02 | 多言語: 表示する文字列は言語ファイル(slang)に置き、`localeProvider` で選ぶ | 画面の文字列を持たない、または対象外 |
| NFR-03 | バレルファイル: 使う側は 1 行の import で解決できる | `lib/return_model.dart` ほか |
| NFR-04 | JSON 化: 公開するクラスのインスタンスを、エラー追跡のために JSON にできる(復元の目的では使わない) | 必要な型だけ(各型の `toJson`) |
| NFR-05 | テスト: 通常のテストを持つ。サーバーを使うテストは `--exclude-tags server` で除外できる | 10 件(5 節) |
| NFR-06 | 依存の向き: 上から下への一方向だけ | 2.2 のとおり |
| NFR-07 | 生成物は手で編集しない | 生成の入口(`gql/*.yaml`・`tools/entity_gen`・`dart run slang`)から再生成する |

## 5. 検証(テストが確かめている要求)

テストファイル 2 件、テストケース 10 件。

- `test/operation_call_test.dart`
  - 存在しない返品区分の登録は OPR00
- `test/server_read_test.dart`
  - ReturnDetailPageRead
  - ReturnKindPageRead
  - ReturnPageRead
  - ReturnVisiterPageRead
  - 遅延が制限時間を超えるとタイムアウトで終わる
  - 応答の途中・前の切断は Err(NetworkError)
  - 認証エラー(401/403)は Err(ServerError) でステータスを持つ
  - 認証ヘッダーが要求に付く
  - 切断のあと、サーバーが戻れば次の問い合わせは成功する

## 補足(手書き)

<!-- manual:begin -->
<!-- manual:end -->

# trade_shipping ソフトウェア要求仕様(SRS)

> このファイルは `tools/doc_gen`(`dart run tools/doc_gen/bin/doc_gen.dart`)が、ソース・pubspec・CLAUDE.md・テストから生成した。手で足す内容は、末尾の「補足(手書き)」の枠の中に書く(再生成しても残る)。

## 1. はじめに

### 1.1 目的

trade_shipping: 出荷実績 機能の実装(出荷オーダー明細の行の操作「出荷実績を登録」)。アプリだけがこのパッケージに依存する。入っていなければ、出荷オーダーの台帳に操作は出ない。

出荷実績 機能の実装(出荷オーダー明細の行の操作「出荷実績を登録」。受注側だけ)。返品・支給と同じ分離型(`packages/core/entity_operation` を使う)。 `packages/features/CLAUDE.md` の[規則/仕様]を必ず適用する。

### 1.2 範囲

- 場所: `packages/features/trade_shipping`(features(1 機能 = 1 パッケージの画面・ルート・ハンドラ))
- 種類: Flutter パッケージ
- 参照: ワークスペースのルート `CLAUDE.md`(アーキテクチャ・規則)、`doc/SRS.md`(システム全体)、このライブラリの `doc/SDD.md`(設計)、`CLAUDE.md`(規則・仕様)。

## 2. 全体説明

### 2.1 利用元(このライブラリを使うもの)

`pms_app`(アプリ)

### 2.2 依存先(ワークスペース内)

`feature_shared`、`entity_operation`、`entity_screens`、`data_strategist`、`sales_model`

依存は上から下への一方向だけ(`apps → features → core → ui / model_providers / infra → foundation`)。逆向き・同じ層どうし(features どうしなど)の依存を持たない。

### 2.3 制約

- 規則は `CLAUDE.md`(ルート・層・パッケージ)に従う。名前は Flutter の慣習、クラス名は意味が通る英語の名詞。
- 生成物(`*.g.dart`・`*.graphql.dart`・`strings*.g.dart` ほか)は手で編集しない。
- GraphQL へ通信する前に、メンテナンス中・セッション切れを確認する(アプリ側。`GraphqlAccessGuard`)。

## 3. 機能要件

このライブラリは、次の公開面(型・関数)を提供する。

| ID | 名前 | 種類 | 要求(ドキュメントコメントより) |
|---|---|---|---|
| FR-01 | `tradeShippingRepositories` | 関数 | 出荷実績の取得元(GraphQL 版)。アプリ(`pms_app` の `graphql_overrides.dart`)が |
| FR-02 | `TradeShippingModule` | クラス | 出荷実績をアプリへ組み込むための口。 |
| FR-03 | `shipRecordKey` | 定数・その他 |  |

### 3.1 仕様の要点(`CLAUDE.md` より)

- **画面**: 出荷オーダー明細(`shipline`。出荷予定の子の台帳)の「操作」メニューに「出荷実績を登録」を足す。選んだ行の id が入力画面へ渡り、予定の数量が出荷数量の初期値になる。
- **入れる・外す(機能の追加・削除)**: `pms_app` の `featureModules` に `TradeShippingModule`、`graphql_overrides.dart` に `tradeShippingRepositories(client)` を足すと有効、外すと無効。出荷予定の機能(`sales`)は、この機能を知らない(`rowActionContributions…
- **参照するモデル**: `packages/model_providers/sales_model`(`ShippingRecordRegisterPageCall`。同じモデルを `sales` も使う)。
- **実装の指針**: `TradeShippingModule`(`lib/src/trade_shipping_module.dart`。`EntityFeatureModule`)。公開は `lib/trade_shipping.dart`、契約は `lib/trade_shipping_api.dart`(実体のキー)。

## 4. 非機能要件

| ID | 要求 | このライブラリでの状態 |
|---|---|---|
| NFR-01 | ログ: 実行したときの、このライブラリが発生元のエラーだけを残す。ロガーは Riverpod(`loggerProvider`)から受ける | 該当の処理が無い、または呼び出し側が受け持つ |
| NFR-02 | 多言語: 表示する文字列は言語ファイル(slang)に置き、`localeProvider` で選ぶ | `slang.yaml` あり(`lib/src/i18n`) |
| NFR-03 | バレルファイル: 使う側は 1 行の import で解決できる | `lib/trade_shipping.dart` ほか |
| NFR-04 | JSON 化: 公開するクラスのインスタンスを、エラー追跡のために JSON にできる(復元の目的では使わない) | 必要な型だけ(各型の `toJson`) |
| NFR-05 | テスト: 通常のテストを持つ。サーバーを使うテストは `--exclude-tags server` で除外できる | 8 件(5 節) |
| NFR-06 | 依存の向き: 上から下への一方向だけ | 2.2 のとおり |
| NFR-07 | 生成物は手で編集しない | 生成の入口(`gql/*.yaml`・`tools/entity_gen`・`dart run slang`)から再生成する |

## 5. 検証(テストが確かめている要求)

テストファイル 1 件、テストケース 8 件。

- `test/trade_shipping_test.dart`
  - 読み取り専用・メニューに出る。金額は顧客の通貨の記号つき、基準通貨の金額は仮のレートの行に「(仮)」
  - 取得元: ビューの列をそのまま写す(日付は年月日、数量の小数の 0 は省く)。書き込みは無い
  - 出荷オーダー明細の台帳に、名称(日本語・英語)つきの行の操作が足される
  - 入力画面は追記のみ: メニューに出さず、確認つき
  - 数量・日付・備考を DB の関数へ渡し、作られた実績の id を返す
  - 日付・備考が空のときは送らない
  - 更新・削除はできない(追記のみ)
  - DB の errcode: OPR02 は数量の項目のエラー、OPR03 は実行できない

## 補足(手書き)

<!-- manual:begin -->
<!-- manual:end -->

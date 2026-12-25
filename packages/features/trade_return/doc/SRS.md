# trade_return ソフトウェア要求仕様(SRS)

> このファイルは `tools/doc_gen`(`dart run tools/doc_gen/bin/doc_gen.dart`)が、ソース・pubspec・CLAUDE.md・テストから生成した。手で足す内容は、末尾の「補足(手書き)」の枠の中に書く(再生成しても残る)。

## 1. はじめに

### 1.1 目的

trade_return: 返品 機能の実装(受注明細・発注明細の行の操作「返品」。顧客からの返品・仕入先への返品)。アプリだけがこのパッケージに依存する。入っていなければ、受注・発注の台帳に操作は出ない。

返品 機能の実装(受注明細・発注明細の行の操作「返品」)。顧客からの返品(受注側)と、仕入先・外注先への返品(発注側)を、同じ作りで出す。受注と発注の違いは `entity_operation` の `TradeSide` に閉じ込める。 `packages/features/CLAUDE.md` の[規則/仕様]を必ず適用する。

### 1.2 範囲

- 場所: `packages/features/trade_return`(features(1 機能 = 1 パッケージの画面・ルート・ハンドラ))
- 種類: Flutter パッケージ
- 参照: ワークスペースのルート `CLAUDE.md`(アーキテクチャ・規則)、`doc/SRS.md`(システム全体)、このライブラリの `doc/SDD.md`(設計)、`CLAUDE.md`(規則・仕様)。

## 2. 全体説明

### 2.1 利用元(このライブラリを使うもの)

`pms_app`(アプリ)

### 2.2 依存先(ワークスペース内)

`feature_shared`、`entity_operation`、`entity_screens`、`data_strategist`、`return_model`

依存は上から下への一方向だけ(`apps → features → core → ui / model_providers / infra → foundation`)。逆向き・同じ層どうし(features どうしなど)の依存を持たない。

### 2.3 制約

- 規則は `CLAUDE.md`(ルート・層・パッケージ)に従う。名前は Flutter の慣習、クラス名は意味が通る英語の名詞。
- 生成物(`*.g.dart`・`*.graphql.dart`・`strings*.g.dart` ほか)は手で編集しない。
- GraphQL へ通信する前に、メンテナンス中・セッション切れを確認する(アプリ側。`GraphqlAccessGuard`)。

## 3. 機能要件

このライブラリは、次の公開面(型・関数)を提供する。

| ID | 名前 | 種類 | 要求(ドキュメントコメントより) |
|---|---|---|---|
| FR-01 | `tradeReturnRepositories` | 関数 | 返品の取得元(GraphQL 版)。返品の入力画面(受注側・発注側)と、返品区分の選択肢。 |
| FR-02 | `TradeReturnModule` | クラス | 返品をアプリへ組み込むための口。 |
| FR-03 | `returnOperationKeyOf` | 関数 | 返品の入力画面の実体のキー(`actorderreturn`・`actpurreturn`)。 |
| FR-04 | `returnKindReceiveKey` | 定数・その他 |  |
| FR-05 | `returnKindSendKey` | 定数・その他 |  |

### 3.1 仕様の要点(`CLAUDE.md` より)

- **画面**: 受注明細の台帳の上部の「操作」メニューに「返品」、発注明細の台帳に「仕入先へ返品」を足す(全部キャンセル済み = `cancel_closed` の行には出さない)。選んだ行の明細・品目が入力画面へ渡る。
- **入れる・外す(機能の追加・削除)**: アプリ(`pms_app`)の `featureModules` に 1 行(モジュール)と、`graphql_overrides.dart` に 1 行(取得元)を足すと有効になり、外すと無効になる(アプリの購入で、機能を足す・外す)。
- **参照するモデル**: `packages/model_providers/return_model`(`ReturnRegisterPageCall`・`ReturnKindPage`・明細・伝票の文脈の読み込み `Return*ContextPage`)。
- **実装の指針**: `TradeReturnModule`(`lib/src/trade_return_module.dart`。`EntityFeatureModule`)。公開は `lib/trade_return.dart`(モジュールと取得元の入口 `tradeReturnRepositories`)・契約は `lib/trade_return_api.dart`(実体…

## 4. 非機能要件

| ID | 要求 | このライブラリでの状態 |
|---|---|---|
| NFR-01 | ログ: 実行したときの、このライブラリが発生元のエラーだけを残す。ロガーは Riverpod(`loggerProvider`)から受ける | 該当の処理が無い、または呼び出し側が受け持つ |
| NFR-02 | 多言語: 表示する文字列は言語ファイル(slang)に置き、`localeProvider` で選ぶ | `slang.yaml` あり(`lib/src/i18n`) |
| NFR-03 | バレルファイル: 使う側は 1 行の import で解決できる | `lib/trade_return.dart` ほか |
| NFR-04 | JSON 化: 公開するクラスのインスタンスを、エラー追跡のために JSON にできる(復元の目的では使わない) | 必要な型だけ(各型の `toJson`) |
| NFR-05 | テスト: 通常のテストを持つ。サーバーを使うテストは `--exclude-tags server` で除外できる | 9 件(5 節) |
| NFR-06 | 依存の向き: 上から下への一方向だけ | 2.2 のとおり |
| NFR-07 | 生成物は手で編集しない | 生成の入口(`gql/*.yaml`・`tools/entity_gen`・`dart run slang`)から再生成する |

## 5. 検証(テストが確かめている要求)

テストファイル 1 件、テストケース 9 件。

- `test/trade_return_test.dart`
  - 操作の実体は側ごとに 1 つ。返品区分の選択肢は向きごと
  - 機能が登録簿へ足す行の操作: 受注明細・発注明細に、名称(日本語・英語)つきで出る。全部キャンセル済みの行には出さない
  - 受注側: 顧客・受注・品目を明細から引き、受注側の明細で 1 回だけ呼ぶ
  - 発注側: ロットを選ぶと、そのロットから払い出す(lot_id)。受注側はロットを送らない
  - 発注側: 仕入先・発注を引き、発注側の明細で呼ぶ。代品なしは false
  - 明細が見つからない: 種類つきの失敗(対象なし)。登録は呼ばない
  - DB の errcode: OPR02(数量・向きの誤り)は数量の項目のエラー、OPR03 は実行できない
  - ビューの行を 1 行ずつ出す。返品日の新しい順・ページ分け・絞り込みは DB へ渡す。書き込みは無い
  - 向き(receive)の boolean で絞り、日本語の名称を取り出す

## 補足(手書き)

<!-- manual:begin -->
<!-- manual:end -->

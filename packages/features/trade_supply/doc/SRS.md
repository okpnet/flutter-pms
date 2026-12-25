# trade_supply ソフトウェア要求仕様(SRS)

> このファイルは `tools/doc_gen`(`dart run tools/doc_gen/bin/doc_gen.dart`)が、ソース・pubspec・CLAUDE.md・テストから生成した。手で足す内容は、末尾の「補足(手書き)」の枠の中に書く(再生成しても残る)。

## 1. はじめに

### 1.1 目的

trade_supply: 支給 機能の実装(受注明細・発注明細の行の操作「支給」。顧客からの支給予定・発注先への支給予定)。アプリだけがこのパッケージに依存する。入っていなければ、受注・発注の台帳に操作は出ない。

支給 機能の実装(受注明細・発注明細の行の操作「支給」)。顧客からの支給予定(受注側)と、発注先への支給予定(発注側)を、同じ作りで出す。 `packages/features/CLAUDE.md` の[規則/仕様]を必ず適用する。

### 1.2 範囲

- 場所: `packages/features/trade_supply`(features(1 機能 = 1 パッケージの画面・ルート・ハンドラ))
- 種類: Flutter パッケージ
- 参照: ワークスペースのルート `CLAUDE.md`(アーキテクチャ・規則)、`doc/SRS.md`(システム全体)、このライブラリの `doc/SDD.md`(設計)、`CLAUDE.md`(規則・仕様)。

## 2. 全体説明

### 2.1 利用元(このライブラリを使うもの)

`pms_app`(アプリ)

### 2.2 依存先(ワークスペース内)

`feature_shared`、`entity_operation`、`entity_screens`、`data_strategist`、`supply_model`

依存は上から下への一方向だけ(`apps → features → core → ui / model_providers / infra → foundation`)。逆向き・同じ層どうし(features どうしなど)の依存を持たない。

### 2.3 制約

- 規則は `CLAUDE.md`(ルート・層・パッケージ)に従う。名前は Flutter の慣習、クラス名は意味が通る英語の名詞。
- 生成物(`*.g.dart`・`*.graphql.dart`・`strings*.g.dart` ほか)は手で編集しない。
- GraphQL へ通信する前に、メンテナンス中・セッション切れを確認する(アプリ側。`GraphqlAccessGuard`)。

## 3. 機能要件

このライブラリは、次の公開面(型・関数)を提供する。

| ID | 名前 | 種類 | 要求(ドキュメントコメントより) |
|---|---|---|---|
| FR-01 | `tradeSupplyRepositories` | 関数 | 支給の取得元(GraphQL 版)。支給の入力画面(受注側・発注側)。 |
| FR-02 | `TradeSupplyModule` | クラス | 支給をアプリへ組み込むための口。 |
| FR-03 | `SupplyScene` | 列挙型 | 支給の「場面」。入力画面の選択肢にだけ使い、DB・ほかの機能には持ち込まない(DB へ送るのは 3 つの boolean)。 |
| FR-04 | `supplyOperationKeyOf` | 関数 | 支給の入力画面の実体のキー(`actordersupply`・`actpursupply`)。 |

### 3.1 仕様の要点(`CLAUDE.md` より)

- **画面**: 受注明細の台帳に「支給予定」、発注明細の台帳に「支給(発注先へ)」を足す(全部キャンセル済みの行には出さない)。
- **入れる・外す(機能の追加・削除)**: アプリ(`pms_app`)の `featureModules` に 1 行(モジュール)と、`graphql_overrides.dart` に 1 行(取得元)を足すと有効になり、外すと無効になる(アプリの購入で、機能を足す・外す)。
- **参照するモデル**: `packages/model_providers/supply_model`(`SupplyRegisterPageCall`・`SupplyReceivePageCall`・ロット `SupplyLotPage`・支給明細の残 `SupplyDetailBalancePage`・明細・伝票の文脈の読み込み `Supply*ContextPage`)。
- **実装の指針**: `TradeSupplyModule`(`lib/src/trade_supply_module.dart`)。公開は `lib/trade_supply.dart`・契約は `lib/trade_supply_api.dart`(実体のキー・場面)。

## 4. 非機能要件

| ID | 要求 | このライブラリでの状態 |
|---|---|---|
| NFR-01 | ログ: 実行したときの、このライブラリが発生元のエラーだけを残す。ロガーは Riverpod(`loggerProvider`)から受ける | 該当の処理が無い、または呼び出し側が受け持つ |
| NFR-02 | 多言語: 表示する文字列は言語ファイル(slang)に置き、`localeProvider` で選ぶ | `slang.yaml` あり(`lib/src/i18n`) |
| NFR-03 | バレルファイル: 使う側は 1 行の import で解決できる | `lib/trade_supply.dart` ほか |
| NFR-04 | JSON 化: 公開するクラスのインスタンスを、エラー追跡のために JSON にできる(復元の目的では使わない) | 必要な型だけ(各型の `toJson`) |
| NFR-05 | テスト: 通常のテストを持つ。サーバーを使うテストは `--exclude-tags server` で除外できる | 18 件(5 節) |
| NFR-06 | 依存の向き: 上から下への一方向だけ | 2.2 のとおり |
| NFR-07 | 生成物は手で編集しない | 生成の入口(`gql/*.yaml`・`tools/entity_gen`・`dart run slang`)から再生成する |

## 5. 検証(テストが確かめている要求)

テストファイル 1 件、テストケース 18 件。

- `test/trade_supply_test.dart`
  - 定義: 受注明細の行の操作に「受入(検品の前)」「検品」が足される。入力画面はメニューに出さない
  - 受入: 数量・入庫先を DB の関数へ渡す(仮止めの入庫)。不正な入力は DB へ送らない
  - 検品: ロットの数量(検品待ちのビュー)と合格の数量から、不合格の理由の要否を決める
  - 検品待ちのロットの取得元: ビューの列を写す。書き込みは無い
  - 支給の履歴の台帳: ビューの列を写す(boolean・数量・請求額)。読み取り専用でメニューに出る
  - 側ごとに選べる場面が決まり、boolean の組になる(両方の所有は無い)
  - 操作の実体は側ごとに 1 つ。場面の選択肢は側ごと
  - 機能が登録簿へ足す行の操作: 受注明細・発注明細に、名称(日本語・英語)つきで出る
  - 受注側: 顧客から受ける予定。受け取り・相手先の所有の boolean と、受注側の明細で送る
  - 発注側: 有償で渡す予定は、単価つき。相手先の所有が true。無償は false
  - ロットを選ぶ場面: 選んだロットを lot_id で送る(顧客へ返す)
  - 返却不要(譲渡)は company_owns、発注先から戻るは receive で、ロットをつなぐ
  - 発注先へ実際に渡す: ロットと、移すコンテナ(container_id)を送る。コンテナが無いとエラー
  - 無償 → 有償の切り替えは、起因の異常(pComplaintId)を送る
  - ロット・異常が要る場面で選んでいないと、その項目のエラー。DB は呼ばない
  - 別の側の場面・知らない場面は、場面の項目のエラー。DB は呼ばない
  - DB の errcode: OPR03 は実行できない。明細が無いときは対象なし
  - 場面の選択肢は、言語ごとの表示の文(日本語・英語)を持つ。値は日本語のまま

## 補足(手書き)

<!-- manual:begin -->
<!-- manual:end -->

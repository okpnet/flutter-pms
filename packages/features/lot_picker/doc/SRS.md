# lot_picker ソフトウェア要求仕様(SRS)

> このファイルは `tools/doc_gen`(`dart run tools/doc_gen/bin/doc_gen.dart`)が、ソース・pubspec・CLAUDE.md・テストから生成した。手で足す内容は、末尾の「補足(手書き)」の枠の中に書く(再生成しても残る)。

## 1. はじめに

### 1.1 目的

lot_picker: ロットの選択(在庫のあるロットを選ぶ選択画面専用の台帳)。支給・返品など、ロットを選ぶ機能が、実体のキー(lotvalpick)だけで使う。アプリだけがこのパッケージに依存する。

ロットの選択の共通の機能。ロットの台帳(実体のキー `lotvalpick`。選択専用・メニューには出さない)と、その取得元だけを持つ。 `packages/features/CLAUDE.md` の[規則/仕様]を必ず適用する。

### 1.2 範囲

- 場所: `packages/features/lot_picker`(features(1 機能 = 1 パッケージの画面・ルート・ハンドラ))
- 種類: Flutter パッケージ
- 参照: ワークスペースのルート `CLAUDE.md`(アーキテクチャ・規則)、`doc/SRS.md`(システム全体)、このライブラリの `doc/SDD.md`(設計)、`CLAUDE.md`(規則・仕様)。

## 2. 全体説明

### 2.1 利用元(このライブラリを使うもの)

`pms_app`(アプリ)

### 2.2 依存先(ワークスペース内)

`feature_shared`、`entity_screens`、`data_strategist`、`cost_model`

依存は上から下への一方向だけ(`apps → features → core → ui / model_providers / infra → foundation`)。逆向き・同じ層どうし(features どうしなど)の依存を持たない。

### 2.3 制約

- 規則は `CLAUDE.md`(ルート・層・パッケージ)に従う。名前は Flutter の慣習、クラス名は意味が通る英語の名詞。
- 生成物(`*.g.dart`・`*.graphql.dart`・`strings*.g.dart` ほか)は手で編集しない。
- GraphQL へ通信する前に、メンテナンス中・セッション切れを確認する(アプリ側。`GraphqlAccessGuard`)。

## 3. 機能要件

このライブラリは、次の公開面(型・関数)を提供する。

| ID | 名前 | 種類 | 要求(ドキュメントコメントより) |
|---|---|---|---|
| FR-01 | `lotPickerRepositories` | 関数 | ロットの選択の取得元(GraphQL 版。読み取り専用)。アプリ(`pms_app` の `graphql_overrides.dart`)が |
| FR-02 | `LotPickerModule` | クラス | ロットの選択をアプリへ組み込むための口。 |
| FR-03 | `lotValPickKey` | 定数・その他 |  |

### 3.1 仕様の要点(`CLAUDE.md` より)

- **役割**: 他の機能(`trade_supply`・`trade_return` など)は、この機能に依存せず、実体のキー `'lotvalpick'` の文字列で選択画面を開く(`FieldDefinition(reference: 'lotvalpick', picker: true)`)。この機能が無いアプリでは、ロットの選択ボタンの先が無い(機能の有無はアプリの…
- **入れる・外す**: `pms_app` の `featureModules` に `LotPickerModule()`、`graphql_overrides.dart` に `...lotPickerRepositories(client)` の各 1 行。
- **実装の指針**: 公開は `lib/lot_picker.dart`(モジュールと取得元の入口)と `lib/lot_picker_api.dart`(契約 = キー `lotValPickKey` だけ)。

## 4. 非機能要件

| ID | 要求 | このライブラリでの状態 |
|---|---|---|
| NFR-01 | ログ: 実行したときの、このライブラリが発生元のエラーだけを残す。ロガーは Riverpod(`loggerProvider`)から受ける | 該当の処理が無い、または呼び出し側が受け持つ |
| NFR-02 | 多言語: 表示する文字列は言語ファイル(slang)に置き、`localeProvider` で選ぶ | `slang.yaml` あり(`lib/src/i18n`) |
| NFR-03 | バレルファイル: 使う側は 1 行の import で解決できる | `lib/lot_picker.dart` ほか |
| NFR-04 | JSON 化: 公開するクラスのインスタンスを、エラー追跡のために JSON にできる(復元の目的では使わない) | 必要な型だけ(各型の `toJson`) |
| NFR-05 | テスト: 通常のテストを持つ。サーバーを使うテストは `--exclude-tags server` で除外できる | 5 件(5 節) |
| NFR-06 | 依存の向き: 上から下への一方向だけ | 2.2 のとおり |
| NFR-07 | 生成物は手で編集しない | 生成の入口(`gql/*.yaml`・`tools/entity_gen`・`dart run slang`)から再生成する |

## 5. 検証(テストが確かめている要求)

テストファイル 1 件、テストケース 5 件。

- `test/lot_picker_test.dart`
  - 契約: 実体のキーは lotvalpick。選択画面専用(メニューに出さない・読み取り専用)
  - モジュールは、ロットの実体だけを持つ
  - 取得元: 品目・数量・仮止め・社外の所有を、ビューの列のまま写す。書き込みは無い
  - 品目の絞り込みは DB へ渡す(itemId)。ほかの項目の条件は取得後に絞る
  - 検索窓の文字(シンボル)・列の並べ替え・続きの行・全件数は DB へ渡す/DB から受ける

## 補足(手書き)

<!-- manual:begin -->
<!-- manual:end -->

# entity_operation ソフトウェア要求仕様(SRS)

> このファイルは `tools/doc_gen`(`dart run tools/doc_gen/bin/doc_gen.dart`)が、ソース・pubspec・CLAUDE.md・テストから生成した。手で足す内容は、末尾の「補足(手書き)」の枠の中に書く(再生成しても残る)。

## 1. はじめに

### 1.1 目的

entity_operation: 追記のみの操作(DB の関数を呼ぶ操作)を、実体の入力画面として出す共通の部品。受注側・発注側(TradeSide)の違いと、操作の失敗の変換を持つ。

追記のみの操作(DB の関数を 1 回呼ぶ操作)を、実体の入力画面(`entity_screens`)として出すための共通の部品。返品・支給のように、受注側と発注側に同じ形で現れる操作を、側ごとに作り直さないためのライブラリ。

### 1.2 範囲

- 場所: `packages/core/entity_operation`(core(機能とアプリの仲介・コマンドバス・設定の保存など))
- 種類: Flutter パッケージ
- 参照: ワークスペースのルート `CLAUDE.md`(アーキテクチャ・規則)、`doc/SRS.md`(システム全体)、このライブラリの `doc/SDD.md`(設計)、`CLAUDE.md`(規則・仕様)。

## 2. 全体説明

### 2.1 利用元(このライブラリを使うもの)

`trade_return`(パッケージ)、`trade_shipping`(パッケージ)、`trade_supply`(パッケージ)

### 2.2 依存先(ワークスペース内)

`entity_screens`、`data_strategist`

依存は上から下への一方向だけ(`apps → features → core → ui / model_providers / infra → foundation`)。逆向き・同じ層どうし(features どうしなど)の依存を持たない。

### 2.3 制約

- 規則は `CLAUDE.md`(ルート・層・パッケージ)に従う。名前は Flutter の慣習、クラス名は意味が通る英語の名詞。
- 生成物(`*.g.dart`・`*.graphql.dart`・`strings*.g.dart` ほか)は手で編集しない。
- GraphQL へ通信する前に、メンテナンス中・セッション切れを確認する(アプリ側。`GraphqlAccessGuard`)。

## 3. 機能要件

このライブラリは、次の公開面(型・関数)を提供する。

| ID | 名前 | 種類 | 要求(ドキュメントコメントより) |
|---|---|---|---|
| FR-01 | `AppendOnlyOperationRepository` | 抽象クラス | 追記のみの操作の実体の取得元。保存すると、DB の関数を 1 回呼ぶ。一覧は常に空、1 件の取得は null。 |
| FR-02 | `LanguageCodeResolver` | クラス | 名称を引く言語(`ja`)の言語コード ID。最初の 1 回だけ問い合わせる。 |
| FR-03 | `dictionaryNameOf` | 関数 | 名称の読み込み(`labels`)の JSON から、名称の文字を取り出す。無いときは空。 |
| FR-04 | `OperationFailure` | クラス | 操作の DB の関数が失敗したときの例外。DB の errcode(`OPR00`〜`OPR03`・`VIS05` など)を持つ。 |
| FR-05 | `checkOperation` | 関数 | GraphQL の失敗を、errcode つきの [OperationFailure] にして投げる。失敗が無いときは何もしない。 |
| FR-06 | `translateOperationFailure` | 関数 | [OperationFailure] を、画面が扱える例外に変える。変えられない errcode は、そのまま投げ直す(画面は「保存に失敗しました」)。 |
| FR-07 | `TradeContext` | クラス | 明細の行から、操作の DB の関数に要る伝票・品目・相手先を引いた結果。 |
| FR-08 | `TradeContextSource` | 抽象クラス | 明細の id から [TradeContext] を引く取得元。受注側・発注側で、引き方(生成されたモデルの型)だけが違う。 |
| FR-09 | `TradeSide` | 列挙型 | 取引の側(受注側・発注側)。返品・支給など、受注と発注の両方に同じ形で現れる操作の違いを、1 か所に持つ。 |

### 3.1 仕様の要点(`CLAUDE.md` より)

- **内容**: `TradeSide`(受注側・発注側): 明細の実体のキー・操作の実体のキー(`act` + 側 + 操作名)・明細の行の操作(`rowAction`)を、側から決める。
- **使い方**: 操作の機能(`trade_return`・`trade_supply`)は、操作の実体の定義(手書き)と、`AppendOnlyOperationRepository` の `execute`(DB の関数の呼び出し)と、`EntityFeatureModule.rowActionContributions`(相手の台帳へ足す行の操作)を書く。詳しくは `d…

## 4. 非機能要件

| ID | 要求 | このライブラリでの状態 |
|---|---|---|
| NFR-01 | ログ: 実行したときの、このライブラリが発生元のエラーだけを残す。ロガーは Riverpod(`loggerProvider`)から受ける | 該当の処理が無い、または呼び出し側が受け持つ |
| NFR-02 | 多言語: 表示する文字列は言語ファイル(slang)に置き、`localeProvider` で選ぶ | 画面の文字列を持たない、または対象外 |
| NFR-03 | バレルファイル: 使う側は 1 行の import で解決できる | `lib/entity_operation.dart` ほか |
| NFR-04 | JSON 化: 公開するクラスのインスタンスを、エラー追跡のために JSON にできる(復元の目的では使わない) | 必要な型だけ(各型の `toJson`) |
| NFR-05 | テスト: 通常のテストを持つ。サーバーを使うテストは `--exclude-tags server` で除外できる | 7 件(5 節) |
| NFR-06 | 依存の向き: 上から下への一方向だけ | 2.2 のとおり |
| NFR-07 | 生成物は手で編集しない | 生成の入口(`gql/*.yaml`・`tools/entity_gen`・`dart run slang`)から再生成する |

## 5. 検証(テストが確かめている要求)

テストファイル 1 件、テストケース 7 件。

- `test/entity_operation_test.dart`
  - 操作の実体のキーと、明細の実体のキーが、側ごとに決まる
  - 行の操作: 対象に明細の id、品目を渡す。追加の初期値・出さない条件が入る
  - 保存すると、実行して結果を返す。一覧は空・取得は null
  - 更新・削除はできない
  - errcode: OPR02 は数量の項目のエラー、OPR03 などは種類つきの失敗、知らない errcode はそのまま
  - 失敗が無ければ何もしない。errcode つきの失敗は OperationFailure、無いものは NETWORK
  - 名称の JSON から文字を取り出す。無いときは空

## 補足(手書き)

<!-- manual:begin -->
<!-- manual:end -->

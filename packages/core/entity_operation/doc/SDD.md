# entity_operation ソフトウェア設計記述(SDD)

> このファイルは `tools/doc_gen`(`dart run tools/doc_gen/bin/doc_gen.dart`)が、ソース・pubspec・CLAUDE.md・テストから生成した。手で足す内容は、末尾の「補足(手書き)」の枠の中に書く(再生成しても残る)。

## 1. 概要

entity_operation: 追記のみの操作(DB の関数を呼ぶ操作)を、実体の入力画面として出す共通の部品。受注側・発注側(TradeSide)の違いと、操作の失敗の変換を持つ。

- 層: core(機能とアプリの仲介・コマンドバス・設定の保存など)
- 要求は `doc/SRS.md`(同じフォルダ)に書く。システム全体の設計は、ルートの `doc/SDD.md`。

## 2. 構成

| 項目 | 内容 |
|---|---|
| 場所 | `packages/core/entity_operation` |
| Dart ファイル(生成物を除く) | 6 |
| `lib/src` の分け方 | (分けていない、または `lib/src` が無い) |
| 多言語(slang) | なし |
| example(単体で画面を確認するアプリ) | なし |
| 使い方・画面イメージ(`doc/contents`) | 1 件 |

## 3. 公開面と主要な型

### 3.1 手書きの公開面

| 名前 | 種類 | 責務 | 定義 |
|---|---|---|---|
| `AppendOnlyOperationRepository` | 抽象クラス | 追記のみの操作の実体の取得元。保存すると、DB の関数を 1 回呼ぶ。一覧は常に空、1 件の取得は null。 | `lib/src/append_only_operation_repository.dart` |
| `LanguageCodeResolver` | クラス | 名称を引く言語(`ja`)の言語コード ID。最初の 1 回だけ問い合わせる。 | `lib/src/language_code.dart` |
| `dictionaryNameOf` | 関数 | 名称の読み込み(`labels`)の JSON から、名称の文字を取り出す。無いときは空。 | `lib/src/language_code.dart` |
| `OperationFailure` | クラス | 操作の DB の関数が失敗したときの例外。DB の errcode(`OPR00`〜`OPR03`・`VIS05` など)を持つ。 | `lib/src/operation_failure.dart` |
| `checkOperation` | 関数 | GraphQL の失敗を、errcode つきの [OperationFailure] にして投げる。失敗が無いときは何もしない。 | `lib/src/operation_failure.dart` |
| `translateOperationFailure` | 関数 | [OperationFailure] を、画面が扱える例外に変える。変えられない errcode は、そのまま投げ直す(画面は「保存に失敗しました」)。 | `lib/src/operation_failure.dart` |
| `TradeContext` | クラス | 明細の行から、操作の DB の関数に要る伝票・品目・相手先を引いた結果。 | `lib/src/trade_context.dart` |
| `TradeContextSource` | 抽象クラス | 明細の id から [TradeContext] を引く取得元。受注側・発注側で、引き方(生成されたモデルの型)だけが違う。 | `lib/src/trade_context.dart` |
| `TradeSide` | 列挙型 | 取引の側(受注側・発注側)。返品・支給など、受注と発注の両方に同じ形で現れる操作の違いを、1 か所に持つ。 | `lib/src/trade_side.dart` |

## 4. デザインパターン

| 型 | パターン(コメントの記述) | 定義 |
|---|---|---|
| `AppendOnlyOperationRepository` | Template Method(保存の流れは同じで、呼ぶ関数だけが違う)・Adapter(画面の入力と DB の関数の呼び出しを変換する) | `lib/src/append_only_operation_repository.dart` |
| `TradeContextSource` | Template Method([read] が側で振り分ける)・Strategy(側ごとの引き方) | `lib/src/trade_context.dart` |
| `TradeSide` | Strategy(側ごとの違いを値に閉じ込める) | `lib/src/trade_side.dart` |

## 5. 依存関係

- 依存先(ワークスペース内): `entity_screens`、`data_strategist`
- 利用元: `trade_return`(パッケージ)、`trade_shipping`(パッケージ)、`trade_supply`(パッケージ)
- 外部パッケージ: `graphql`

## 6. 設計上の決定(`CLAUDE.md` より)

- **内容**: `TradeSide`(受注側・発注側): 明細の実体のキー・操作の実体のキー(`act` + 側 + 操作名)・明細の行の操作(`rowAction`)を、側から決める。
- **使い方**: 操作の機能(`trade_return`・`trade_supply`)は、操作の実体の定義(手書き)と、`AppendOnlyOperationRepository` の `execute`(DB の関数の呼び出し)と、`EntityFeatureModule.rowActionContributions`(相手の台帳へ足す行の操作)を書く。詳しくは `d…

## 7. エラー処理・ログ

- このライブラリは、ログを直接出さない(エラーは例外・結果の型で呼び出し側へ返す)。
- エラーは、文字列ではなく種類(列挙型・例外の型)で持ち、画面が表示するときに文字にする。

## 8. テスト方針

テストファイル: `test/entity_operation_test.dart`(7)

データの取得元は `IDataRepository`(`data_strategist`)で受け、テストは `data_test_harness`(`dev_dependencies` だけ)の代役を使う。サーバーを使うテストは `serverTest`(接続できなければ中止)で、サーバーのデータは変えない。

## 補足(手書き)

<!-- manual:begin -->
<!-- manual:end -->

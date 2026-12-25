# report_view ソフトウェア設計記述(SDD)

> このファイルは `tools/doc_gen`(`dart run tools/doc_gen/bin/doc_gen.dart`)が、ソース・pubspec・CLAUDE.md・テストから生成した。手で足す内容は、末尾の「補足(手書き)」の枠の中に書く(再生成しても残る)。

## 1. 概要

report_view: 帳票(report_template の定義)の画面表示。用紙・要素(文字・ラベル・値・四角・線・表・バーコード)を、PDF と同じ文字・位置・大きさで描く。

- 層: ui(UI 基盤)
- 要求は `doc/SRS.md`(同じフォルダ)に書く。システム全体の設計は、ルートの `doc/SDD.md`。

## 2. 構成

| 項目 | 内容 |
|---|---|
| 場所 | `packages/ui/report_view` |
| Dart ファイル(生成物を除く) | 3 |
| `lib/src` の分け方 | (分けていない、または `lib/src` が無い) |
| 多言語(slang) | なし |
| example(単体で画面を確認するアプリ) | なし |
| 使い方・画面イメージ(`doc/contents`) | 1 件 |

## 3. 公開面と主要な型

### 3.1 手書きの公開面

| 名前 | 種類 | 責務 | 定義 |
|---|---|---|---|
| `parseHexColor` | 関数 | `#RRGGBB` を色にする(読めないときは黒)。 | `lib/src/report_element_view.dart` |
| `ReportElementView` | クラス | 帳票の 1 つの要素の表示(幅 × 高さ = 要素の大きさ × 拡大)。 | `lib/src/report_element_view.dart` |
| `ReportPageView` | クラス | 帳票の 1 ページの表示(用紙 + すべての要素)。用紙の大きさは、定義の用紙 × [zoom]。 | `lib/src/report_page_view.dart` |

## 4. デザインパターン

ソースのコメントに明記したパターンは無い。

## 5. 依存関係

- 依存先(ワークスペース内): `report_template`
- 利用元: `report`(パッケージ)、`report_designer`(パッケージ)
- 外部パッケージ: なし

## 6. 設計上の決定(`CLAUDE.md` より)

- **構成**: | 場所 | 内容 |
- **仕様**: 文字・表の行・バーコードの形は、`report_template` の `ReportResolver`・`BarcodeLayout`(PDF の出力と同じ計算)の結果を描く。画面で別に文字・形を作らない。

## 7. エラー処理・ログ

- このライブラリは、ログを直接出さない(エラーは例外・結果の型で呼び出し側へ返す)。
- エラーは、文字列ではなく種類(列挙型・例外の型)で持ち、画面が表示するときに文字にする。

## 8. テスト方針

テストファイル: `test/report_view_test.dart`(4)

データの取得元は `IDataRepository`(`data_strategist`)で受け、テストは `data_test_harness`(`dev_dependencies` だけ)の代役を使う。サーバーを使うテストは `serverTest`(接続できなければ中止)で、サーバーのデータは変えない。

## 補足(手書き)

<!-- manual:begin -->
<!-- manual:end -->

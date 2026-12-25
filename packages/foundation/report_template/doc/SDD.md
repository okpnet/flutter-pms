# report_template ソフトウェア設計記述(SDD)

> このファイルは `tools/doc_gen`(`dart run tools/doc_gen/bin/doc_gen.dart`)が、ソース・pubspec・CLAUDE.md・テストから生成した。手で足す内容は、末尾の「補足(手書き)」の枠の中に書く(再生成しても残る)。

## 1. 概要

report_template: 帳票の定義(用紙・要素・固定ラベルの多言語・表)と、データを差し込んだ PDF の出力。画面を持たない純 Dart。

- 層: foundation(画面を持たない汎用部品)
- 要求は `doc/SRS.md`(同じフォルダ)に書く。システム全体の設計は、ルートの `doc/SDD.md`。

## 2. 構成

| 項目 | 内容 |
|---|---|
| 場所 | `packages/foundation/report_template` |
| Dart ファイル(生成物を除く) | 14 |
| `lib/src` の分け方 | `barcode(2)`、`data(3)`、`model(4)`、`render(2)`、`sample(1)`、`validation(1)` |
| 多言語(slang) | なし |
| example(単体で画面を確認するアプリ) | なし |
| 使い方・画面イメージ(`doc/contents`) | 2 件 |

## 3. 公開面と主要な型

### 3.1 手書きの公開面

| 名前 | 種類 | 責務 | 定義 |
|---|---|---|---|
| `BarcodeKind` | 列挙型 | 帳票で選べる主なバーコード。 | `lib/src/barcode/barcode_kind.dart` |
| `BarRect` | クラス | バーコードの黒い 1 本(要素の左上からの位置と大きさ。mm)。 | `lib/src/barcode/barcode_layout.dart` |
| `BarcodeDrawing` | クラス | バーコードの描画結果(画面と PDF が同じ値で描く)。 | `lib/src/barcode/barcode_layout.dart` |
| `BarcodeLayout` | クラス | バーコードの大きさと描画の計算(画面と PDF で共通)。 | `lib/src/barcode/barcode_layout.dart` |
| `DataPath` | クラス | データ(JSON の形の `Map`・`List`)の中の値を、パスで引く。 | `lib/src/data/data_path.dart` |
| `ReportInput` | クラス | 帳票へ流し込むデータ。**共通値**(JSON の `Map`。ヘッダー部・フッター部・データ部の固定の値)と、 | `lib/src/data/report_input.dart` |
| `ValueFormat` | クラス | 値を、書式で文字にする。 | `lib/src/data/value_format.dart` |
| `DataKeyKind` | 列挙型 | データのキー(JSON のキー)の種類。 | `lib/src/model/data_key.dart` |
| `DataKey` | クラス | 帳票に差し込める**データのキー**(画面が渡す変数名)1 件。値オブジェクト(Value Object)。 | `lib/src/model/data_key.dart` |
| `DataKeyCatalog` | クラス | 「利用できるキー」のファイル(画面が書き出し、帳票作成アプリが取り込む)。キーの一覧と、確認用のデータ(サンプルの値)。 | `lib/src/model/data_key.dart` |
| `PaperSize` | 列挙型 | 用紙の大きさ(縦置きの幅 × 高さ。mm)。 | `lib/src/model/paper.dart` |
| `PageSetup` | クラス | 用紙の設定(用紙・向き・余白)。値オブジェクト(Value Object)。 | `lib/src/model/paper.dart` |
| `ElementKind` | 列挙型 | 要素の種類。 | `lib/src/model/report_element.dart` |
| `ReportSection` | 列挙型 | 要素が属する部。ヘッダー部・フッター部は全ページに同じものを出し、データ部(本体)は先頭ページだけ(表は行がページをまたいで流れる)。 | `lib/src/model/report_element.dart` |
| `TextAlignment` | 列挙型 | 文字の位置。 | `lib/src/model/report_element.dart` |
| `TableColumn` | クラス | 表の列。 | `lib/src/model/report_element.dart` |
| `ReportElement` | クラス | 帳票の要素(用紙の上の 1 つの部品)。値オブジェクト(Value Object)。更新は [copyWith] で新しく作る。 | `lib/src/model/report_element.dart` |
| `ReportTemplate` | クラス | 帳票の定義。値オブジェクト(Value Object)。JSON(`version: 1`)で保存・読み込みする。 | `lib/src/model/report_template.dart` |
| `ReportFonts` | クラス | PDF に埋め込むフォント(TrueType のバイト列)。日本語を出すには、日本語を含むフォントを渡す | `lib/src/render/report_pdf_renderer.dart` |
| `ReportRenderResult` | クラス | [ReportPdfRenderer.renderResult] の結果。 | `lib/src/render/report_pdf_renderer.dart` |
| `ReportPdfRenderer` | クラス | 帳票の定義とデータから、PDF(全ページ)を作る。画面を持たない(Flutter に依存しない)。 | `lib/src/render/report_pdf_renderer.dart` |
| `ReportResolver` | クラス | 帳票の中身(文字・表の行・ページ割り・各ページの要素)を、データ・言語・固定ラベルから決める。 | `lib/src/render/report_resolver.dart` |
| `sampleInvoiceTemplate` | 関数 | 見本の帳票(請求書の形)。デザイナーの「見本から作る」とテストに使う。 | `lib/src/sample/sample_templates.dart` |
| `ReportProblemKind` | 列挙型 | 帳票の定義の問題の種類(画面が文字にする。ここでは文字を持たない)。 | `lib/src/validation/report_validator.dart` |
| `ReportProblem` | クラス | 帳票の定義の問題 1 件。 | `lib/src/validation/report_validator.dart` |
| `ReportValidator` | クラス | 帳票の定義を検査する(保存・印刷の前に、デザイナーが問題の一覧を出す)。失敗させず、問題の一覧を返す。 | `lib/src/validation/report_validator.dart` |

## 4. デザインパターン

ソースのコメントに明記したパターンは無い。

## 5. 依存関係

- 依存先(ワークスペース内): `approval_stamp`、`localized_values`
- 利用元: `report_designer_app`(ツール)、`report`(パッケージ)、`report_designer`(パッケージ)、`report_view`(パッケージ)
- 外部パッケージ: `pdf`、`barcode`

## 6. 設計上の決定(`CLAUDE.md` より)

- **構成**: | 場所 | 内容 |
- **仕様**: 位置・大きさは **mm**、用紙の左上が原点。余白は印刷できる範囲の目安で、描画は切らない(検査が、はみ出しを `outOfPrintArea` で知らせる)。要素は、後ろにあるものほど手前。

## 7. エラー処理・ログ

- このライブラリは、ログを直接出さない(エラーは例外・結果の型で呼び出し側へ返す)。
- エラーは、文字列ではなく種類(列挙型・例外の型)で持ち、画面が表示するときに文字にする。

## 8. テスト方針

テストファイル: `test/barcode_test.dart`(10)、`test/data_key_test.dart`(4)、`test/report_flow_test.dart`(12)、`test/report_template_test.dart`(10)

データの取得元は `IDataRepository`(`data_strategist`)で受け、テストは `data_test_harness`(`dev_dependencies` だけ)の代役を使う。サーバーを使うテストは `serverTest`(接続できなければ中止)で、サーバーのデータは変えない。

## 補足(手書き)

<!-- manual:begin -->
<!-- manual:end -->

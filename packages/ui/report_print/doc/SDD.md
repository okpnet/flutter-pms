# report_print ソフトウェア設計記述(SDD)

> このファイルは `tools/doc_gen`(`dart run tools/doc_gen/bin/doc_gen.dart`)が、ソース・pubspec・CLAUDE.md・テストから生成した。手で足す内容は、末尾の「補足(手書き)」の枠の中に書く(再生成しても残る)。

## 1. 概要

report_print: 帳票(PDF)の印刷・印刷プレビュー・ダイレクト印刷(printing ライブラリ)と、ダイレクト印刷のプリンタの決め方(アプリの指定 > 帳票の共通部 > 既定)。

- 層: ui(UI 基盤)
- 要求は `doc/SRS.md`(同じフォルダ)に書く。システム全体の設計は、ルートの `doc/SDD.md`。

## 2. 構成

| 項目 | 内容 |
|---|---|
| 場所 | `packages/ui/report_print` |
| Dart ファイル(生成物を除く) | 4 |
| `lib/src` の分け方 | (分けていない、または `lib/src` が無い) |
| 多言語(slang) | なし |
| example(単体で画面を確認するアプリ) | なし |
| 使い方・画面イメージ(`doc/contents`) | 1 件 |

## 3. 公開面と主要な型

### 3.1 手書きの公開面

| 名前 | 種類 | 責務 | 定義 |
|---|---|---|---|
| `PrinterSource` | 列挙型 | ダイレクト印刷のプリンタを、何で決めたか。 | `lib/src/printer_resolver.dart` |
| `PrinterProblem` | 列挙型 | ダイレクト印刷のプリンタが決まらない理由(画面が文字にする)。 | `lib/src/printer_resolver.dart` |
| `PrinterResolution` | クラス | [PrinterResolver.resolve] の結果。決まったとき [printer]、決まらないとき [problem]。 | `lib/src/printer_resolver.dart` |
| `PrinterResolver` | クラス | ダイレクト印刷のプリンタの決め方。 | `lib/src/printer_resolver.dart` |
| `ReportPdfPreview` | クラス | 印刷プレビュー(PDF のページ表示・印刷のボタン)。`printing` の `PdfPreview` を使う。 | `lib/src/report_pdf_preview.dart` |
| `PrinterInfo` | クラス | プリンタ 1 台(`printing` の型を、外へ出さない)。 | `lib/src/report_printer.dart` |
| `IReportPrinter` | インターフェイス | 帳票(PDF)を印刷する窓口。画面・ViewModel はこの型だけを知る(テストでは代役に差し替える)。 | `lib/src/report_printer.dart` |
| `PrintingReportPrinter` | クラス | 本番の実装(`printing` ライブラリ)。 | `lib/src/report_printer.dart` |

## 4. デザインパターン

| 型 | パターン(コメントの記述) | 定義 |
|---|---|---|
| `IReportPrinter` | Facade / Gateway(`printing` の窓口)。 | `lib/src/report_printer.dart` |

## 5. 依存関係

- 依存先(ワークスペース内): なし
- 利用元: `report`(パッケージ)
- 外部パッケージ: `printing`

## 6. 設計上の決定(`CLAUDE.md` より)

- **構成**: | 場所 | 内容 |
- **仕様**: **3 つの印刷**: 印刷プレビュー(`ReportPdfPreview`)・印刷(`IReportPrinter.printWithDialog` = システムの印刷ダイアログ)・**ダイレクト印刷**(`IReportPrinter.directPrint` = プレビュー・ダイアログを出さずに指定のプリンタへ)。

## 7. エラー処理・ログ

- このライブラリは、ログを直接出さない(エラーは例外・結果の型で呼び出し側へ返す)。
- エラーは、文字列ではなく種類(列挙型・例外の型)で持ち、画面が表示するときに文字にする。

## 8. テスト方針

テストファイル: `test/printer_resolver_test.dart`(4)

データの取得元は `IDataRepository`(`data_strategist`)で受け、テストは `data_test_harness`(`dev_dependencies` だけ)の代役を使う。サーバーを使うテストは `serverTest`(接続できなければ中止)で、サーバーのデータは変えない。

## 補足(手書き)

<!-- manual:begin -->
<!-- manual:end -->

# report_print

帳票(PDF)の**印刷・印刷プレビュー・ダイレクト印刷**(`printing` ライブラリ)と、ダイレクト印刷のプリンタの決め方。ルートの `CLAUDE.md` の規則を適用する。
利用元: `packages/features/report`(帳票の出力)。データの流し方・印刷までの全体は `packages/foundation/report_template/doc/contents/data_flow.md`。

## 構成
| 場所 | 内容 |
|---|---|
| `lib/src/report_printer.dart` | `IReportPrinter`(印刷の窓口。テストで代役に差し替える)・`PrintingReportPrinter`(`printing` の実装)・`PrinterInfo`(プリンタ 1 台。`printing` の型を外へ出さない) |
| `lib/src/printer_resolver.dart` | `PrinterResolver`(ダイレクト印刷のプリンタの決め方)・`PrinterResolution`・`PrinterSource`・`PrinterProblem` |
| `lib/src/report_pdf_preview.dart` | `ReportPdfPreview`(印刷プレビュー。`PdfPreview`。用紙・向きの変更は無効 = 帳票の定義が決める) |

## 仕様
1.  **3 つの印刷**: 印刷プレビュー(`ReportPdfPreview`)・印刷(`IReportPrinter.printWithDialog` = システムの印刷ダイアログ)・**ダイレクト印刷**(`IReportPrinter.directPrint` = プレビュー・ダイアログを出さずに指定のプリンタへ)。
1.  **プリンタの決め方**(`PrinterResolver.resolve`): **アプリの指定 > 帳票の共通部の指定 > 既定のプリンタ**。指定の名前のプリンタが無い・使えない(`isAvailable` が偽)とき、別のプリンタへ回さず `PrinterProblem.specifiedNotFound`(指定した名前を返す。アプリの指定が見つからないとき、帳票の共通部の指定へは回さない)。指定も既定も無いとき `PrinterProblem.noPrinterAvailable`(プレビューには切り替えない)。名前は、前後の空白・大文字小文字を無視して比較し、識別子(`url`)でも指定できる。
1.  `printing` が使えない環境・プリンタの一覧を取れないときは、`listPrinters` は空(例外にしない)。
1.  `printing` は Windows のプラグイン(ネイティブ)。ウィジェットのテストでは、`IReportPrinter` と、プレビューの作り方(`report` の `reportPreviewBuilderProvider`)を代役に差し替え、プラグインを使わない。
1.  **Windows のビルド(日本語環境)**: `printing` のネイティブのソースに、コードページ 932 で表示できない文字があり、警告がエラーになってビルドが止まる(C4819)。使うアプリの `windows/CMakeLists.txt` に `add_compile_options(/utf-8)` を、プラグインを足す前(`add_subdirectory(${FLUTTER_MANAGED_DIR})` の前)に書く(`pms_app`・`pms_app_example`・`report/example` は済み)。
1.  ログは持たない(失敗は戻り値・例外で返し、呼び出し側が通知にする)。

## テスト
`flutter test`: `PrinterResolver`(優先順位・名前の比較・指定が無い・使えない・既定も無い)。印刷の実機の確認(実際のプリンタへの送信・印刷プレビューの表示)は利用者が行う(`packages/features/report/example` または `pms_app_example`)。

## 規則/仕様
`packages/ui` の他のパッケージと同じ(ディレクトリ/ファイル・命名・バレルファイル・JSON 化・ログ・GoF)。
生成結果のレポートは `doc/log`、使い方は `doc/contents`、追加・変更の指示は `issue`。決定の経緯は、リポジトリのルートの `issue/202612.md#20261201_0001`。

## 規則: プロジェクト間をまたぐ指示
指示や実装が、プロジェクト(アプリ・ライブラリ)をまたいで行われるときの`issue`・`doc/log`の扱い。
1.  指示をしたプロジェクト
    1.  `doc/log`に、指示の内容・指示した先のプロジェクト・実施した結果を記録する。
2.  指示を受けたプロジェクト
    1.  指示の内容と、指示をしたプロジェクトを`issue`に追加する。
    2.  実施した結果を`doc/log`に記録する。

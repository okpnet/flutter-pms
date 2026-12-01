# report_print ソフトウェア要求仕様(SRS)

> このファイルは `tools/doc_gen`(`dart run tools/doc_gen/bin/doc_gen.dart`)が、ソース・pubspec・CLAUDE.md・テストから生成した。手で足す内容は、末尾の「補足(手書き)」の枠の中に書く(再生成しても残る)。

## 1. はじめに

### 1.1 目的

report_print: 帳票(PDF)の印刷・印刷プレビュー・ダイレクト印刷(printing ライブラリ)と、ダイレクト印刷のプリンタの決め方(アプリの指定 > 帳票の共通部 > 既定)。

帳票(PDF)の**印刷・印刷プレビュー・ダイレクト印刷**(`printing` ライブラリ)と、ダイレクト印刷のプリンタの決め方。ルートの `CLAUDE.md` の規則を適用する。 利用元: `packages/features/report`(帳票の出力)。データの流し方・印刷までの全体は `packages/foundation/report_template/doc/contents/data_flow.md`。

### 1.2 範囲

- 場所: `packages/ui/report_print`(ui(UI 基盤))
- 種類: Flutter パッケージ
- 参照: ワークスペースのルート `CLAUDE.md`(アーキテクチャ・規則)、`doc/SRS.md`(システム全体)、このライブラリの `doc/SDD.md`(設計)、`CLAUDE.md`(規則・仕様)。

## 2. 全体説明

### 2.1 利用元(このライブラリを使うもの)

`report`(パッケージ)

### 2.2 依存先(ワークスペース内)

なし

依存は上から下への一方向だけ(`apps → features → core → ui / model_providers / infra → foundation`)。逆向き・同じ層どうし(features どうしなど)の依存を持たない。

### 2.3 制約

- 規則は `CLAUDE.md`(ルート・層・パッケージ)に従う。名前は Flutter の慣習、クラス名は意味が通る英語の名詞。
- 生成物(`*.g.dart`・`*.graphql.dart`・`strings*.g.dart` ほか)は手で編集しない。
- GraphQL へ通信する前に、メンテナンス中・セッション切れを確認する(アプリ側。`GraphqlAccessGuard`)。

## 3. 機能要件

このライブラリは、次の公開面(型・関数)を提供する。

| ID | 名前 | 種類 | 要求(ドキュメントコメントより) |
|---|---|---|---|
| FR-01 | `PrinterSource` | 列挙型 | ダイレクト印刷のプリンタを、何で決めたか。 |
| FR-02 | `PrinterProblem` | 列挙型 | ダイレクト印刷のプリンタが決まらない理由(画面が文字にする)。 |
| FR-03 | `PrinterResolution` | クラス | [PrinterResolver.resolve] の結果。決まったとき [printer]、決まらないとき [problem]。 |
| FR-04 | `PrinterResolver` | クラス | ダイレクト印刷のプリンタの決め方。 |
| FR-05 | `ReportPdfPreview` | クラス | 印刷プレビュー(PDF のページ表示・印刷のボタン)。`printing` の `PdfPreview` を使う。 |
| FR-06 | `PrinterInfo` | クラス | プリンタ 1 台(`printing` の型を、外へ出さない)。 |
| FR-07 | `IReportPrinter` | インターフェイス | 帳票(PDF)を印刷する窓口。画面・ViewModel はこの型だけを知る(テストでは代役に差し替える)。 |
| FR-08 | `PrintingReportPrinter` | クラス | 本番の実装(`printing` ライブラリ)。 |

### 3.1 仕様の要点(`CLAUDE.md` より)

- **構成**: | 場所 | 内容 |
- **仕様**: **3 つの印刷**: 印刷プレビュー(`ReportPdfPreview`)・印刷(`IReportPrinter.printWithDialog` = システムの印刷ダイアログ)・**ダイレクト印刷**(`IReportPrinter.directPrint` = プレビュー・ダイアログを出さずに指定のプリンタへ)。

## 4. 非機能要件

| ID | 要求 | このライブラリでの状態 |
|---|---|---|
| NFR-01 | ログ: 実行したときの、このライブラリが発生元のエラーだけを残す。ロガーは Riverpod(`loggerProvider`)から受ける | 該当の処理が無い、または呼び出し側が受け持つ |
| NFR-02 | 多言語: 表示する文字列は言語ファイル(slang)に置き、`localeProvider` で選ぶ | 画面の文字列を持たない、または対象外 |
| NFR-03 | バレルファイル: 使う側は 1 行の import で解決できる | `lib/report_print.dart` ほか |
| NFR-04 | JSON 化: 公開するクラスのインスタンスを、エラー追跡のために JSON にできる(復元の目的では使わない) | 必要な型だけ(各型の `toJson`) |
| NFR-05 | テスト: 通常のテストを持つ。サーバーを使うテストは `--exclude-tags server` で除外できる | 4 件(5 節) |
| NFR-06 | 依存の向き: 上から下への一方向だけ | 2.2 のとおり |
| NFR-07 | 生成物は手で編集しない | 生成の入口(`gql/*.yaml`・`tools/entity_gen`・`dart run slang`)から再生成する |

## 5. 検証(テストが確かめている要求)

テストファイル 1 件、テストケース 4 件。

- `test/printer_resolver_test.dart`
  - 優先順位: アプリの指定 > 帳票の共通部 > 既定のプリンタ
  - 名前の比較は、空白と大文字小文字を無視する。識別子(url)でも指定できる
  - 指定のプリンタが無い・使えないときは、別のプリンタへ回さず、決まらない(指定した名前を返す)
  - 指定が無く、既定のプリンタも無いときは、決まらない(プレビューには切り替えない)

## 補足(手書き)

<!-- manual:begin -->
<!-- manual:end -->

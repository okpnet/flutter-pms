# report_template ソフトウェア要求仕様(SRS)

> このファイルは `tools/doc_gen`(`dart run tools/doc_gen/bin/doc_gen.dart`)が、ソース・pubspec・CLAUDE.md・テストから生成した。手で足す内容は、末尾の「補足(手書き)」の枠の中に書く(再生成しても残る)。

## 1. はじめに

### 1.1 目的

report_template: 帳票の定義(用紙・要素・固定ラベルの多言語・表)と、データを差し込んだ PDF の出力。画面を持たない純 Dart。

帳票の定義(用紙・要素・固定ラベルの多言語・表)と、データを差し込んだ PDF の出力。画面を持たない純 Dart(Flutter に依存しない)。ルートの `CLAUDE.md` の規則を適用する。 GUI のデザイナーは `tools/report_designer`(この定義を読み書きする)。PDF の日本語フォントは `markdown_pdf` が同梱するもの(`loadBundledPdfFonts`)を、呼び出し側が [ReportFonts] にして渡す。

### 1.2 範囲

- 場所: `packages/foundation/report_template`(foundation(画面を持たない汎用部品))
- 種類: 純 Dart パッケージ
- 参照: ワークスペースのルート `CLAUDE.md`(アーキテクチャ・規則)、`doc/SRS.md`(システム全体)、このライブラリの `doc/SDD.md`(設計)、`CLAUDE.md`(規則・仕様)。

## 2. 全体説明

### 2.1 利用元(このライブラリを使うもの)

`report_designer`(ツール)、`report`(パッケージ)、`report_view`(パッケージ)

### 2.2 依存先(ワークスペース内)

`approval_stamp`、`localized_values`

依存は上から下への一方向だけ(`apps → features → core → ui / model_providers / infra → foundation`)。逆向き・同じ層どうし(features どうしなど)の依存を持たない。

### 2.3 制約

- 規則は `CLAUDE.md`(ルート・層・パッケージ)に従う。名前は Flutter の慣習、クラス名は意味が通る英語の名詞。
- 生成物(`*.g.dart`・`*.graphql.dart`・`strings*.g.dart` ほか)は手で編集しない。
- GraphQL へ通信する前に、メンテナンス中・セッション切れを確認する(アプリ側。`GraphqlAccessGuard`)。

## 3. 機能要件

このライブラリは、次の公開面(型・関数)を提供する。

| ID | 名前 | 種類 | 要求(ドキュメントコメントより) |
|---|---|---|---|
| FR-01 | `BarcodeKind` | 列挙型 | 帳票で選べる主なバーコード。 |
| FR-02 | `BarRect` | クラス | バーコードの黒い 1 本(要素の左上からの位置と大きさ。mm)。 |
| FR-03 | `BarcodeDrawing` | クラス | バーコードの描画結果(画面と PDF が同じ値で描く)。 |
| FR-04 | `BarcodeLayout` | クラス | バーコードの大きさと描画の計算(画面と PDF で共通)。 |
| FR-05 | `DataPath` | クラス | データ(JSON の形の `Map`・`List`)の中の値を、パスで引く。 |
| FR-06 | `ValueFormat` | クラス | 値を、書式で文字にする。 |
| FR-07 | `PaperSize` | 列挙型 | 用紙の大きさ(縦置きの幅 × 高さ。mm)。 |
| FR-08 | `PageSetup` | クラス | 用紙の設定(用紙・向き・余白)。値オブジェクト(Value Object)。 |
| FR-09 | `ElementKind` | 列挙型 | 要素の種類。 |
| FR-10 | `TextAlignment` | 列挙型 | 文字の位置。 |
| FR-11 | `TableColumn` | クラス | 表の列。 |
| FR-12 | `ReportElement` | クラス | 帳票の要素(用紙の上の 1 つの部品)。値オブジェクト(Value Object)。更新は [copyWith] で新しく作る。 |
| FR-13 | `ReportTemplate` | クラス | 帳票の定義(用紙・要素・固定ラベル・確認用のサンプルデータ)。値オブジェクト(Value Object)。 |
| FR-14 | `ReportFonts` | クラス | PDF に埋め込むフォント(TrueType のバイト列)。日本語を出すには、日本語を含むフォントを渡す |
| FR-15 | `ReportPdfRenderer` | クラス | 帳票の定義とデータから、PDF(全ページ)を作る。画面を持たない(Flutter に依存しない)。 |
| FR-16 | `ReportResolver` | クラス | 帳票の要素の中身(文字・表の行)を、データ・言語・固定ラベルから決める。 |
| FR-17 | `sampleInvoiceTemplate` | 関数 | 見本の帳票(請求書の形)。デザイナーの「見本から作る」とテストに使う。 |
| FR-18 | `ReportProblemKind` | 列挙型 | 帳票の定義の問題の種類(画面が文字にする。ここでは文字を持たない)。 |
| FR-19 | `ReportProblem` | クラス | 帳票の定義の問題 1 件。 |
| FR-20 | `ReportValidator` | クラス | 帳票の定義を検査する(保存・印刷の前に、デザイナーが問題の一覧を出す)。失敗させず、問題の一覧を返す。 |

### 3.1 仕様の要点(`CLAUDE.md` より)

- **構成**: | 場所 | 内容 |
- **仕様**: 位置・大きさは **mm**、用紙の左上が原点。余白は印刷できる範囲の目安で、描画は切らない(検査が、はみ出しを `outOfPrintArea` で知らせる)。要素は、後ろにあるものほど手前。

## 4. 非機能要件

| ID | 要求 | このライブラリでの状態 |
|---|---|---|
| NFR-01 | ログ: 実行したときの、このライブラリが発生元のエラーだけを残す。ロガーは Riverpod(`loggerProvider`)から受ける | 該当の処理が無い、または呼び出し側が受け持つ |
| NFR-02 | 多言語: 表示する文字列は言語ファイル(slang)に置き、`localeProvider` で選ぶ | 画面の文字列を持たない、または対象外 |
| NFR-03 | バレルファイル: 使う側は 1 行の import で解決できる | `lib/report_template.dart` ほか |
| NFR-04 | JSON 化: 公開するクラスのインスタンスを、エラー追跡のために JSON にできる(復元の目的では使わない) | 必要な型だけ(各型の `toJson`) |
| NFR-05 | テスト: 通常のテストを持つ。サーバーを使うテストは `--exclude-tags server` で除外できる | 20 件(5 節) |
| NFR-06 | 依存の向き: 上から下への一方向だけ | 2.2 のとおり |
| NFR-07 | 生成物は手で編集しない | 生成の入口(`gql/*.yaml`・`tools/entity_gen`・`dart run slang`)から再生成する |

## 5. 検証(テストが確かめている要求)

テストファイル 2 件、テストケース 20 件。

- `test/barcode_test.dart`
  - 1 次元は、最大文字数が増えると幅が増え、高さは変わらない
  - 2 次元(QR・DataMatrix)は、縦横が同じに変わる(文字の高さを足す)
  - 桁数の決まった種類は、最大文字数に関係なく同じ幅(EAN-13・UPC-A = 95、EAN-8 = 67 モジュール)
  - 固定のとき、データが短くても幅は同じ。空きは位置(左・中央・右)に寄せる
  - 固定で、最大文字数を超えるデータは、箱に収まるよう縮めて描く
  - 箱に合わせるとき、1 次元は箱の幅いっぱい、2 次元は正方形を保つ
  - 書き込めないデータは valid = false(EAN の桁・数字以外・空)
  - 主なバーコードがすべて描ける
  - JSON の往復と、検査(空・書き込めない・最大文字数超え・変数のパス)
  - PDF にできる(データを差し込む)。全種類の見本は REPORT_TEMPLATE_OUT に出す
- `test/report_template_test.dart`
  - . と [番号] で引く。無ければ null
  - number・date の書式。読めない値はそのまま
  - JSON の往復で、同じ定義に戻る
  - 壊れた JSON でも失敗せず、既定で読む
  - 見本の帳票は、問題が無い(翻訳もそろっている)
  - 問題を種類で返す
  - 固定ラベルは言語で変わり、注入した一覧が帳票の一覧を上書きする
  - 値・書式・ページ・表の行
  - 表の行が多いと、ページが増える(1 ページ = 14 行)
  - PDF を作る(%PDF で始まる。ページ数は表の行数で決まる)

## 補足(手書き)

<!-- manual:begin -->
<!-- manual:end -->

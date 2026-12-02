# report_template

帳票の定義(用紙・要素・固定ラベルの多言語・表)と、データを差し込んだ PDF の出力。画面を持たない純 Dart(Flutter に依存しない)。ルートの `CLAUDE.md` の規則を適用する。
GUI のデザイナーは `tools/report_designer`(この定義を読み書きする)。PDF の日本語フォントは `markdown_pdf` が同梱するもの(`loadBundledPdfFonts`)を、呼び出し側が [ReportFonts] にして渡す。

## 構成
| 場所 | 内容 |
|---|---|
| `lib/src/model/paper.dart` | `PaperSize`・`PageSetup`(用紙・向き・余白) |
| `lib/src/model/report_element.dart` | `ReportElement`(文字・ラベル・値・四角・線・表・バーコードの 1 つの部品)・`TableColumn`・`ElementKind` |
| `lib/src/model/data_key.dart` | `DataKey`(データのキー = 画面が渡す変数名。パス・表示名・種類(文字・数値・配列)・配列の子)・`DataKeyCatalog`(「利用できるキー」のファイル = キー + 確認用のデータ) |
| `lib/src/model/report_template.dart` | `ReportTemplate`(帳票の定義。JSON `version: 1`)。固定ラベル(`LabelCatalog`)・確認用のサンプルデータを持つ |
| `lib/src/barcode/` | `BarcodeKind`(主なバーコード 8 種)・`BarcodeLayout`(大きさ・黒い部分の計算。**画面と PDF で共通**)・`BarRect`・`BarcodeDrawing` |
| `lib/src/data/` | `DataPath`(`a.b[0].c` でデータを引く)・`ValueFormat`(`number:N`・`date:パターン`)・`ReportInput`(共通値 + 明細。明細はテキストのストリーム(JSON Lines)でもよい) |
| `lib/src/render/report_resolver.dart` | `ReportResolver`(要素の文字・表の行・ページ割り・ページ番号・各ページの要素を決める。**画面と PDF で共通**) |
| `lib/src/render/report_pdf_renderer.dart` | `ReportPdfRenderer`(PDF を作る。`pdf` パッケージ)・`ReportFonts` |
| `lib/src/validation/report_validator.dart` | `ReportValidator`・`ReportProblem`(問題の種類は enum) |
| `lib/src/sample/sample_templates.dart` | `sampleInvoiceTemplate()`(見本の請求書。ラベルは日本語・英語) |

## 仕様
1.  位置・大きさは **mm**、用紙の左上が原点。余白は印刷できる範囲の目安で、描画は切らない(検査が、はみ出しを `outOfPrintArea` で知らせる)。要素は、後ろにあるものほど手前。
1.  **構成は 4 つの部**: 共通部(用紙・ヘッダー部/フッター部の高さ・ダイレクト印刷のプリンタ・**即時印刷**(`directPrint`。true のとき、台帳の「印刷」はダイアログなしでダイレクト印刷。既定 false)・固定ラベル)・**ヘッダー部**・**フッター部**(この 2 つは**全ページに同じもの**)・**データ部**(ヘッダーとフッターの間。表(明細)は行がページをまたいで流れ、2 ページ目からはデータ部の全体を使う。表以外は先頭ページだけ)。要素の `section`(`header`・`body`・`footer`。既定は `body`)で決める。詳細は `doc/contents/data_flow.md`。
1.  **ページ番号はライブラリが決める**。呼び出し側が渡すのは**開始番号(`startPage`)だけ**。`{page}` = そのページの番号、`{pages}` = 最後のページの番号(開始番号 + ページ数 − 1)、`{count}` = ページ数、`{today}`。
1.  **データは `ReportInput`**: 共通値(JSON の `Map`)+ 明細。**大容量の明細は、テキストのストリーム(JSON Lines。1 行 = 1 件の JSON)**で受け取り、1 行ずつ読んで表の列の文字にして持つ(巨大な JSON 全体をメモリに載せない)。読めない行は読み飛ばして行番号を返す(`badLines`)。ストリームの明細は、データ部の最初の表(`dataTable`)に流す。
1.  **文字を決めるのは `ReportResolver` だけ**。デザイナーの画面と PDF が同じ結果になるように、画面・PDF で別々に文字を作らない。
1.  **固定ラベル**は `LabelCatalog`(`localized_values`)で持ち、キー → 言語別の値。印刷のとき、`injectedLabels` で別の一覧を**注入**して、帳票の一覧を上書きできる(キーごと・言語ごとに、未入力でない値だけ)。言語は、指定 → 地域なし → 基準の言語 → 先頭の順で代替する。キーが無いときはキーそのものを出す(失敗させない)。
1.  値の書式: 空 = そのまま(日時は `yyyy/MM/dd`)/ `number:N` = 桁区切り + 小数 N 桁 / `date:パターン`(`approval_stamp` の `formatDate`。ISO 8601 の文字列も読める)。読めない値はそのまま文字にする。文字の `{変数}` の展開は `approval_stamp` の `TemplateFormatter`。
1.  JSON は、形の違う項目を既定の値で読み、失敗させない(壊れた帳票でも開ける)。`toJson` → `fromJson` で同じ定義に戻る。
1.  検査(`ReportValidator`)は、id の重複・ラベルのキー(一覧に無い)・翻訳の漏れ(指定の言語)・値のパスが空・サンプルデータにパスが無い・表の不備・大きさ・はみ出し・色の書式・属する部の帯からのはみ出し・表の部・帯の高さ・バーコードの不備(空・書き込めない・最大文字数超え)・データのキーの一覧に無いパス(`unknownKey`)を、種類(`ReportProblemKind`)で返す。文にするのは画面(多言語のため)。
1.  **データのキー**(`ReportTemplate.dataKeys`。任意): 画面が渡す変数名(JSON のキー)の一覧。帳票を作る人が、キーを選んで値のパス・表の行・列に割り当てる(打ち間違いを防ぐ)。持つ帳票は、検査 `unknownKey` が、一覧に無い値のパス(配列以外)・表の行(配列)・列(その配列の子)を知らせる(`a.b`・`a[0]` は先頭のキーで見る。子のキーを決めていない配列は列を調べない)。持たない帳票は検査しない。「利用できるキー」のファイル(`DataKeyCatalog`)は、画面が書き出し、デザイナーが取り込む。
1.  フォントは呼び出し側が渡す(`ReportFonts`)。同梱のフォントは `markdown_pdf`(BIZ UDP 明朝、OFL)。本パッケージはフォントを持たない。
1.  **バーコード**(`ElementKind.barcode`。`barcode` パッケージ): 種類は `BarcodeKind`(Code 128・Code 39・EAN-13・EAN-8・UPC-A・ITF・QR コード・データマトリックス)。内容は `text`(`{変数}` を使える)。黒い部分は `BarcodeLayout` が mm の四角で返し、PDF(`CustomPaint`)も画面(`report_view`)も同じ四角を描く。
    1.  **大きさの決め方は 2 つ**(`barcodeFit`)。**最大文字数で固定**(既定): `maxLength` と 1 モジュール(いちばん細い線)の幅 `moduleWidthMm` から、絵の大きさが決まる(`BarcodeLayout.naturalSize`)。1 次元は**幅**が変わり(高さは `h`)、QR・データマトリックスは**縦横**が変わる(正方形 + 文字の高さ)。実際のデータが短くても大きさは変わらず、空きは `align`(左・中央・右)に寄せる。最大文字数を超えるデータは、箱に収まるよう縮めて描く(検査 `barcodeTooLong`)。**箱に合わせる**: `w` × `h` の箱いっぱいに、バーコード側を拡縮する(2 次元は正方形を保つ)。
    1.  大きさには、読み取りに要る**余白**(1 次元は左右 10 モジュール、2 次元は 4 モジュール)を含む。桁数の決まった種類(EAN-13 = 13・EAN-8 = 8・UPC-A = 12 桁)は、最大文字数に関係なく幅が決まる(95・67・95 モジュール)。
    1.  `showText` で、データの文字をバーコードの下に出す(高さに文字の分を含む)。データが種類で書き込めないときは `valid = false`(何も描かず、画面は印を出す。検査 `barcodeInvalid`)。
1.  ログは持たない(失敗は戻り値・例外の種類で返し、呼び出し側がログに残す)。

## テスト
`dart test`(サーバー不要)。`test/report_flow_test.dart`(部・ページ割り・ページ番号・ストリーム(チャンクの切れ目・読めない行・UTF-8・20,000 行)・検査)。PDF の目視用の出力は、環境変数 `REPORT_TEMPLATE_OUT` にフォルダを渡すと、見本の PDF(日本語・英語 3 ページ)を書き出す。フォントはリポジトリの中の `../markdown_pdf/assets/fonts` から読む。

## 規則/仕様
`packages/foundation` の他のパッケージと同じ(ディレクトリ/ファイル・命名・バレルファイル・JSON 化・ログ・GoF)。
生成結果のレポートは `doc/log`、使い方は `doc/contents`、追加・変更の指示は `issue`。決定の経緯は、リポジトリのルートの `issue/202612.md#20261201_0001`。

## 規則: プロジェクト間をまたぐ指示
指示や実装が、プロジェクト(アプリ・ライブラリ)をまたいで行われるときの`issue`・`doc/log`の扱い。
1.  指示をしたプロジェクト
    1.  `doc/log`に、指示の内容・指示した先のプロジェクト・実施した結果を記録する。
2.  指示を受けたプロジェクト
    1.  指示の内容と、指示をしたプロジェクトを`issue`に追加する。
    2.  実施した結果を`doc/log`に記録する。

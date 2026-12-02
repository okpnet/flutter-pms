# レポートへのデータの流し方

帳票の構成・ページ番号・データの渡し方・印刷までの流れ。決定の経緯は `issue/202612.md#20261201_0001`。

## 1. 帳票の構成(4 つの部)
| 部 | 持つもの | ページ |
|---|---|---|
| **共通部** | 用紙・向き・余白(`page`)、ヘッダー部の高さ(`headerHeightMm`)、フッター部の高さ(`footerHeightMm`)、ダイレクト印刷のプリンタ(`printer`)、固定ラベル(`labels`) | 帳票全体の設定 |
| **ヘッダー部** | `section: header` の要素。余白の内側の上端から、ヘッダー部の高さの帯 | **全ページに同じもの** |
| **フッター部** | `section: footer` の要素。余白の内側の下端から、フッター部の高さの帯 | **全ページに同じもの** |
| **データ部** | `section: body` の要素(既定)。ヘッダーとフッターの間 | 表(明細)は、行がページをまたいで流れる。表以外(宛先など)は先頭ページだけ |

```
┌────────────────────────┐ ← 余白
│ ヘッダー部(全ページ)   │  headerHeightMm
├────────────────────────┤
│ データ部                │  1 ページ目: 表の高さ(h)の分だけ
│  表(明細)             │  2 ページ目から: データ部の全体を使う
│                        │
├────────────────────────┤
│ フッター部(全ページ)   │  footerHeightMm({page} / {pages} など)
└────────────────────────┘
```
1.  **データ部の表**は、データ部の最初の表(`ReportTemplate.dataTable`)。ストリームで受け取った明細は、この表に流す。表の見出しの行は、各ページに繰り返す。
1.  1 ページに入る行数 = `floor(高さ / 行の高さ) - 1`(見出しの 1 行を除く)。1 ページ目は表の高さ、2 ページ目からはデータ部の全体の高さで数える。
1.  表は、ヘッダー部・フッター部には置けない(検査 `tableNotInBody`)。要素が属する部の帯からはみ出すと、検査 `outOfBand` が知らせる。
1.  古い形式(`section` なし)の帳票は、すべてデータ部として読む(ヘッダー部・フッター部の高さは 0)。

## 2. ページ番号
ページ番号は**ライブラリが決める**。呼び出し側が渡すのは**開始番号だけ**(`startPage`。既定 1)。文字の中で使う変数:

| 変数 | 値 |
|---|---|
| `{page}` | そのページの番号(開始番号から 1 ずつ) |
| `{pages}` | 最後のページの番号(開始番号 + ページ数 − 1) |
| `{count}` | ページ数 |

例: 開始番号 5・3 ページ → `{page}` は 5・6・7、`{pages}` は 7、`{count}` は 3。「`{page} / {pages}`」を、フッター部に置く。

## 3. データの渡し方(`ReportInput`)
データは **共通値**(JSON の `Map`)と **明細**(データ部の表の行)で構成する。

| 渡し方 | 使う場面 |
|---|---|
| 共通値(`common`) | ヘッダー部・フッター部・データ部の固定の値(宛先・日付・合計など)。`field` の `binding` や `{変数}` のパスで引く(`customer.name`・`items[0].price`) |
| 明細 `jsonLines`(**テキストのストリーム**。JSON Lines) | **大容量の明細**。1 行 = 1 件の JSON(`{"name":"部品 1","quantity":3}`)。巨大な JSON 全体をメモリに載せず、1 行ずつ読んで、表の列の文字にして持つ(読んだ行の `Map` は捨てる)。チャンクの切れ目は任意(行は自動でつなぐ。UTF-8 の文字の途中で切れてもよい) |
| 明細 `rows`(メモリ上の一覧) | 小さい明細 |
| 共通値の中の配列 | 表の `rowsBinding`(`items`)のパス。上の 2 つが無いとき |

```dart
// 大容量: ファイル・ネットワークのバイト列のストリームから(UTF-8)
final input = ReportInput.jsonLinesBytes(
  File('rows.jsonl').openRead(),
  common: {'customer': {'name': '株式会社サンプル'}, 'issuedAt': '2026-12-01', 'total': 395000},
);
final result = await const ReportPdfRenderer().renderResult(
  template,
  fonts: fonts,
  input: input,
  language: 'en',
  startPage: 1,           // ページ番号の指定はこれだけ
);
// result.bytes / result.pageCount / result.badLines
```
1.  **読めない行**(JSON でない)・空行は、読み飛ばして続ける(印刷を止めない)。読み飛ばした行番号(1 始まり)は `result.badLines`(`ReportResolver.badLines`)。上限は 100 件。
1.  明細の列の文字は、読みながら作る(`value_format`: `number:N`・`date:パターン`)。メモリに持つのは、列の文字だけ。20,000 行・約 830 ページでも、数秒で PDF にできる(テストで確認)。
1.  `{pages}`・`{count}` は、読み終えてから確定する(全ページを作る前にページ数が決まる)。
1.  同じ内容を言語・開始番号だけ変えて作り直すときは、`ReportResolver.copyWith(language:, startPage:)` + `ReportPdfRenderer.renderResolved`(読んだ明細を使い回し、ストリームを読み直さない)。

## 4. 画面のプレビューと印刷(`report` 機能・`report_print`)
| 操作 | 内容 |
|---|---|
| プレビュー(用紙の表示) | `report_view` の `ReportPageView`。PDF と同じ計算。表示の言語・拡大・ページ |
| **印刷プレビュー** | PDF を作り、`printing` の `PdfPreview` で表示(ページ表示・印刷ボタン) |
| **印刷** | システムの印刷ダイアログを出して印刷(`Printing.layoutPdf`) |
| **ダイレクト印刷** | プレビュー・ダイアログを出さずに、決まったプリンタへ送る(`Printing.directPrintPdf`) |
| PDF の書き出し | 保存先を選んで書く |

### ダイレクト印刷のプリンタ
優先順位は **アプリの指定 > 帳票の共通部の指定 > 既定のプリンタ**(`PrinterResolver`)。

| 指定 | 場所 |
|---|---|
| アプリの指定 | `report` の画面の「プリンタの指定(アプリ)」(`pms_app`・`pms_app_example` で選べる)。端末のローカル設定として保存・復元(`reportAppPrinterProvider`・`settings_keeper`)。コードからは `reportAppPrinterProvider.notifier.set('名前')` または Provider の上書き |
| 帳票の共通部の指定 | `ReportTemplate.printerName`(デザイナーの「用紙」タブ。JSON の `printer`) |
| 既定のプリンタ | OS の既定のプリンタ |

1.  指定の名前のプリンタが無い・使えないときは、別のプリンタへ回さず、**通知して印刷しない**(`printerNotFound`。意図しないプリンタに出さないため)。アプリの指定が見つからないとき、帳票の共通部の指定には回さない。
1.  指定も既定のプリンタも無いときは、**通知して印刷しない**(`noPrinter`)。プレビューには切り替えない。
1.  名前の比較は、前後の空白と大文字小文字を無視する。OS の識別子(`url`)でも指定できる。
1.  `printing` が使えない環境(プリンタの一覧を取れない)では、一覧は空になり、ダイレクト印刷は `noPrinter` になる。

## 5. 流れの全体
```
IReportSource ──▶ ReportBundle(template + ReportInput)
                      │  ReportResolver.fromInput(startPage, language)
                      │    · 共通値(JSON)
                      │    · 明細 = JSON Lines のストリームを 1 行ずつ → 列の文字
                      ▼
                 ReportResolver(ページ割り・ページ番号・文字)
                   ├─ report_view ─▶ 画面のプレビュー(用紙)
                   └─ ReportPdfRenderer ─▶ PDF ─┬─ 印刷プレビュー(PdfPreview)
                                                ├─ 印刷(ダイアログ)
                                                ├─ ダイレクト印刷(PrinterResolver ─▶ プリンタ)
                                                └─ 書き出し(ファイル)
```

## データのキー(画面が渡す変数名)
帳票を作る人が、画面のデータのキー(JSON のキー)を知らずに値のパスを打ち間違えないよう、画面がキーの一覧を渡せる。
1.  **「利用できるキー」のファイル**(`DataKeyCatalog`): `{"version":1,"dataKeys":[{"path":"supplier","label":"発注先","kind":"text"},{"path":"purdetail","label":"発注明細","kind":"list","children":[{"path":"item","label":"品目"}]}],"sampleData":{…}}`。`kind` は `text`・`number`・`list`(配列 = 表の行。子のキーが列)。`sampleData` は確認用の値(画面の 1 件・先頭の数行)。
1.  **画面側**: データの提供元(`IReportDataProvider`)が `IReportDataCatalogProvider` も実装すると、帳票の出力の画面に「キーを書き出す」が出る。台帳・1 件から出す帳票(`entity_report`)は、台帳の列・子の台帳から自動で作る(リスト: `title`・`issuedAt`・行の配列 `rows`。レコード: `title`・`issuedAt`・1 件の項目・子の実体ごとの配列)。
1.  **デザイナー側**: 「データ」タブで取り込むと、帳票(`dataKeys`)に保存され、値のパス・表の行・列をキーから選べる。検査 `unknownKey` が、一覧に無いパスを知らせる。

# report_designer(帳票のデザイナー)

GUI で帳票(用紙・文字・ラベル・値・線・枠・表)をデザインし、多言語の固定ラベルとデータを差し込んで PDF にする。ルートの `CLAUDE.md` の規則を適用する。

デザイナーの画面・処理・ファイルの窓口・画面の固定ラベルを持つ**ライブラリ**(`packages/ui/report_designer`。workspace の対象)。単体のアプリ(`tools/report_designer`。起動の引数の取り込みだけ)にも、アプリの中の 1 画面(`ReportDesignerHost`)にも使う。

## 使い方
```dart
import 'package:report_designer/report_designer.dart';

// 単体のアプリ(MaterialApp を持つ): tools/report_designer の main.dart
runApp(ReportDesignerApp(labels: designerLabels(), viewModel: () => DesignerViewModel(files: const LocalReportFiles(), loadFonts: loadFonts)));

// アプリの中の 1 画面(組み込み): MaterialApp は組み込み側。Material・Theme の中に置く
ReportDesignerHost(labels: designerLabels(), viewModel: () => DesignerViewModel(files: myFiles, loadFonts: loadFonts, initial: template))
```
組み込み側が決めるもの: ファイルの窓口(`ReportFiles`。標準の `LocalReportFiles` は、ローカルのファイル(`dart:io`・`file_picker`)で、デスクトップ向け。DB・PocketBase に保存するときは、窓口を実装して差し替える)・PDF のフォント(`loadBundledPdfFonts`)・最初の帳票。デザイナーの画面の言語は、組み込み側のアプリの言語ではなく、デザイナーの「画面の言語」の選択に従う。公開する型は `lib/report_designer.dart`(バレル)。テストは `flutter test`(サーバー不要)。

## 構成(MVVM)
| 場所 | 内容 |
|---|---|
| `lib/src/view_model/designer_view_model.dart` | `DesignerViewModel`(帳票の定義・選択・表示・Undo/Redo・ファイル・PDF。**画面の部品を知らない**)・`DesignerNotice` |
| `lib/src/view/designer_screen.dart` | 全体の画面(操作 / 部品と重なり / 表示の操作 / 通知) |
| `lib/src/view/design_canvas.dart` | 用紙の上の WYSIWYG(`report_view` の `ReportPageView` に、選択・ドラッグを差し込む) |
| `lib/src/view/element_panel.dart` | 選んだ要素の項目(複数選択・バーコードを含む)・`AlignButtons` |
| `lib/src/view/inspector_panels.dart` | 右の入れ物(要素・用紙・ラベル・データ・検査のタブ) |
| `lib/src/view/commit_text_field.dart` | 確定(Enter・フォーカスが外れた)のときだけ値を渡す入力欄・数値の入力欄 |
| `lib/src/io/report_files.dart` | `ReportFiles`(ファイルの窓口。本番は `LocalReportFiles`) |
| `lib/src/app/designer_labels.dart` | このアプリ自身の画面の固定ラベル(日本語・英語) |
| `lib/src/app/report_designer_app.dart` | `ReportDesignerHost`(組み込み用。MaterialApp なし)・`ReportDesignerApp`(単体のアプリ。MaterialApp あり) |
| `lib/report_designer.dart` | 公開のバレル |

土台は `screen_mvvm`・`report_view`(用紙の表示。PDF と同じ計算)(`ViewModel`・`ScreenView`・`ScreenDesign`・`LabelScope`)。帳票の定義・文字の決定・PDF・検査は `report_template`。

## 仕様
1.  **デザインはテーマから**: 画面の色・余白・角丸は `ScreenDesign`(`theme_lib` の画面案のテーマ `openDesignTheme`)。画面に色を直接書かない(用紙の上の色は、帳票のデータとして `#RRGGBB`)。
1.  **多言語**: 画面の文字はすべて固定ラベル(`designer_labels.dart`。キー → ja・en)。起動の `--labels=ファイル.json`(`{"labels":{"キー":{"ja":"…"}}}`)で、外から差し替えられる(`LabelCatalog.merge`)。画面の言語は、上の「画面の言語」で切り替える。帳票の表示の言語(プレビュー・PDF)は、別の「表示の言語」。通知・検査の文は、種類(enum)から固定ラベルの `notice.<名前>`・`problem.<名前>` を引く。
1.  **共通部・部**: 「用紙」タブに共通部(用紙・余白・**ヘッダー部の高さ**・**フッター部の高さ**・**ダイレクト印刷のプリンタ**・**即時印刷**のチェック)。要素の「部」(ヘッダー部・データ部・フッター部。表はデータ部だけ)を選ぶ。用紙には、ヘッダー部・フッター部の帯をうすい色で出す。**ヘッダー部・フッター部は全ページに同じもの、データ部の表は 2 ページ目から続く**(用紙の「ページ」の切り替えで、表の続きを確認できる。2 ページ目以降は見るだけ)。データ・ページ番号・印刷の流れは `packages/foundation/report_template/doc/contents/data_flow.md`。
1.  **複数選択**: Ctrl/Shift + クリック(用紙・重なり順の一覧)・「すべて選択」。**最初に選んだ要素が基準**(用紙で太い橙の枠)。ドラッグで選んだ全部が一緒に動く(基準の位置を 1 mm に丸め、同じだけ動かす)。複製・前面・背面・削除・共通の項目の編集は、選んだ全部に 1 件の Undo で掛かる。大きさの変更(右下の角)は 1 つだけを選んでいるとき。
1.  **整列**: 2 つ以上を選ぶと押せる(左揃え・左右中央・右揃え・上揃え・上下中央・下揃え)。**基準に合わせる**(基準は動かない)。1 件の Undo。
1.  **複数選択の編集**: 共通の項目(位置・大きさ・色・塗り・枠。文字の項目は全部が文字を持つとき)は選んだ全部に掛かる。**種類ごとの項目(文字・ラベルのキー・値のパス・書式・表の列・バーコードの設定)は読み取り専用**(鍵の印。基準の値を表示)。
1.  **バーコード**: 種類(Code 128・Code 39・EAN-13・EAN-8・UPC-A・ITF・QR コード・データマトリックス)・データ(`{変数}`)・**箱に合わせて拡縮**の切り替え・**最大文字数**・**1 モジュールの幅**・データの文字を出すか。最大文字数で固定のとき、**大きさは計算で決まり、幅(2 次元は高さも)は読み取り専用**(最大文字数・種類・モジュール幅を変えると自動で変わる。ドラッグで変えても戻る)。箱に合わせるときは、幅・高さを自由に決める。
1.  **GUI の操作**: 部品の追加(文字・ラベル・値・四角・線・表・バーコード)/ 用紙の上で選択・移動・大きさ(1 mm 単位に丸める。ドラッグは終わったときに 1 件だけ Undo に積む)/ 右の項目で数値・文字・色・書式・表の列を編集(確定のとき)/ 複製・前面・背面・削除 / Undo・Redo。
1.  **固定ラベル**: 「ラベル」タブで、キー × 言語を編集(翻訳の漏れは赤の表示)。キーの追加・名前の変更(使っている要素・表の列も直る)・削除・言語の追加・別のファイルからの取り込み(`LabelCatalog.merge`)。ラベルの要素にキーを入れると、一覧に空の値で足される。
1.  **確認用のデータ**: 「データ」タブの JSON(確認用)で、値・表の行をプレビューする。印刷では、呼び出し側が渡すデータを使う(この JSON は帳票のファイルに保存する)。「データを表示」を切ると、値の位置にパスを出す。
1.  **データのキーの割り当て**: 「データ」タブの「キーを取り込む」で、画面が書き出した「利用できるキー」(JSON。`{"dataKeys":[{path,label,kind,children}],"sampleData":{…}}`。帳票の出力の画面の「キーを書き出す」が作る)を取り込む。キー(画面が渡す変数名)は帳票のファイルに保存され(`ReportTemplate.dataKeys`)、確認用のデータも入る。取り込むと、値のパス・表の行・表の列の入力欄の右に「キーから選ぶ」ボタン(鍵の印)が出て、表示名つきの一覧から選んで割り当てられる(値 = 配列以外のキー、行 = 配列のキー、列 = 選んだ配列の子のキー)。手入力も残り、一覧に無いパスは検査 `unknownKey`(「データのキーの一覧にありません」)で知らせる。「キーを外す」で自由に書く状態へ戻る(割り当ては変えない)。
1.  **PDF**: 「PDF を書き出す」で、いまの確認用のデータ・表示の言語で PDF を作り、保存して既定のアプリで開く。日本語フォントは `markdown_pdf` の同梱(BIZ UDP 明朝)。
1.  **ファイル**: 帳票は JSON(`report_template` の形式)。「保存」は上書き(初回は名前を付ける)。未保存は名前の後ろに `*`。開く・新規・見本からで、履歴をリセットする。
1.  失敗は例外にせず通知(`DesignerNotice`)にする(読めない・保存できない・PDF にできない)。ログは持たない。

## テスト
`test/designer_host_test.dart`(組み込み)・`test/designer_view_model_test.dart`(ViewModel の単体。ファイルは代役 `FakeFiles`)・`test/designer_multi_barcode_test.dart`(複数選択・整列・読み取り専用・バーコードの大きさ)・`test/designer_screen_test.dart`(画面。固定ラベル・言語・注入・部品の追加・編集・Undo・ラベルのタブ)・`test/designer_keys_test.dart`(データのキー: 取り込み・Undo・検査・保存・キーから選んで割り当て)。見た目の確認は利用者が行う(`flutter run -d windows`)。

## ドキュメント
要求仕様・設計記述は、アプリの `tools/report_designer/doc/`(手書き)。決定の経緯は、リポジトリのルートの `issue/202612.md#20261201_0001`・`issue/202612.md#20261201_0004`。

## 規則: プロジェクト間をまたぐ指示
指示や実装が、プロジェクト(アプリ・ライブラリ)をまたいで行われるときの`issue`・`doc/log`の扱い。
1.  指示をしたプロジェクト
    1.  `doc/log`に、指示の内容・指示した先のプロジェクト・実施した結果を記録する。
2.  指示を受けたプロジェクト
    1.  指示の内容と、指示をしたプロジェクトを`issue`に追加する。
    2.  実施した結果を`doc/log`に記録する。

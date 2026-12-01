# report

帳票の出力(帳票の定義を選び、データを差し込んでプレビューし、PDF にする)。`packages/features/CLAUDE.md` の[規則/仕様]を必ず適用する。
**MVVM(`screen_mvvm`)で作った最初の機能**。画面(View)と機能(ViewModel)を分け、デザインはテーマから、文字は固定ラベルの注入(多言語)で決める。帳票の定義・PDF は `report_template`、画面の表示は `report_view`。帳票は `tools/report_designer` で作る。

## 画面(Html のメニューには無い。メニューは「帳票」のグループ)
1.  帳票の出力(`/report`): 左に帳票の一覧と印刷の設定(アプリのプリンタの指定)、右にプレビュー(帳票の言語・**開始ページ番号**・拡大・ページ)と操作(**印刷プレビュー**・**印刷**・**ダイレクト印刷**・PDF の書き出し)。

## 構成
| 種別 | ファイル | 内容 |
|---|---|---|
| 実装の入口 | `lib/report.dart` | 公開は `ReportModule`・取得元などの窓口。アプリだけが読み込む |
| 契約の入口 | `lib/report_api.dart` | `reportDestination`(`ScreenFeatureDestination('report')`)・`reportAccessPath`(`/report`)。他の機能・アプリはこちらだけ |
| 宣言とモジュール | `lib/src/report_module.dart` | `reportFeature`(`ScreenFeature`)・`ReportModule extends ScreenFeatureModule` |
| ViewModel | `lib/src/report_print_view_model.dart` | `ReportPrintViewModel`(帳票の選択・言語・開始ページ番号・ページ・PDF の書き出し・印刷プレビュー・印刷・ダイレクト印刷。画面の部品を知らない)・`ReportNotice` |
| View | `lib/src/report_print_view.dart` | `ReportScreen`(Provider から ViewModel を作る)・`ReportPrintView`(`ScreenView`) |
| 窓口 | `lib/src/report_services.dart`・`report_source.dart` | `IReportSource`(取得元。`ReportBundle` = 定義 + `ReportInput`)・`IReportPdfSaver`(保存先)・`IReportPrinter`(印刷。`report_print`)・フォント・印刷プレビューの作り方。Provider(`reportSourceProvider` ほか)でアプリが差し込む |
| 設定 | `lib/src/report_services.dart` | `reportAppPrinterProvider`(アプリが指定するダイレクト印刷のプリンタ)・`ReportSettingsOriginator`(`settings_keeper` で保存・復元)・`reportSettingsAutoSaveProvider` |
| 固定ラベル | `lib/src/report_labels.dart` | 画面の文字(日本語・英語) |

## 仕様
1.  **MVVM の組み込み**: アプリの枠(ルート・遷移先・メニュー・使用言語)への接続は、`feature_shared` の `ScreenFeatureModule`(`ScreenFeature` を `FeatureModule` に合わせる Adapter)が受け持つ。この機能は `feature`(`reportFeature`)を返すだけ。ルートのパスは `/report`、メニューのグループ ID は `report`(アプリが並び・アイコンを決める)。
1.  **多言語**: 画面の文字はすべて固定ラベル(`reportLabels()`。キー → ja・en)。`ScreenFeatureModule` が、使用言語(`localeProvider`)で `LabelScope` に注入する(使用言語を変えると、画面もメニューも変わる)。アプリは `appLabels` で共通のラベルを足せる。**帳票の言語(プレビュー・PDF の固定ラベル)は、画面の言語とは別**(画面で選ぶ。初期値は画面の言語)。
1.  **取得元**: `IReportSource`(`ReportBundle` = 定義 `ReportTemplate` + データ `ReportInput`。共通値 + 明細で、明細はテキストのストリーム(JSON Lines)でもよい)。既定は組み込みの見本(請求書・**明細 5,000 行をストリームで差す請求書**・バーコードの票。メモリ上)。DB・ファイルから取る実装は、帳票の運用(どこに定義を置き、どのデータを差すか)を決めるときに足す(未決)。画面は取得元を知らない。
1.  **ページ番号**: ライブラリが決める(`ReportResolver`)。画面で指定できるのは**開始ページ番号だけ**。
1.  **印刷**(`printing`。`report_print`): **印刷プレビュー**(PDF のページ表示)・**印刷**(システムの印刷ダイアログ)・**ダイレクト印刷**(プレビュー・ダイアログを出さずに送る)。ダイレクト印刷のプリンタは、**アプリの指定 > 帳票の共通部の指定(`ReportTemplate.printerName`)> 既定のプリンタ**(`PrinterResolver`)。指定のプリンタが無いとき・指定も既定も無いときは、**通知して印刷しない**(別のプリンタへ回さず、プレビューにも切り替えない)。アプリの指定は、帳票の画面で選び、端末のローカル設定(`settings_keeper`。キー `report_settings`)に保存・復元する(`pms_app` が起動時に復元して保存を始める。`pms_app_example` も同じ)。詳細は `packages/foundation/report_template/doc/contents/data_flow.md`。
1.  **PDF**: `ReportPdfRenderer` で作り、`IReportPdfSaver`(既定は OS のダイアログ)で保存する。読んだ明細は使い回す(言語・開始番号を変えても、ストリームを読み直さない)。フォントは `markdown_pdf` の同梱(`reportFontsProvider`)。プレビューと PDF は同じ計算(`ReportResolver`・`BarcodeLayout`)。
1.  失敗(読み込み・フォント・保存・印刷・プリンタが決まらない)は例外にせず `ReportNotice` にして、画面が固定ラベルの `notice.<名前>` で出す。ログは持たない。
1.  アクセスパス `/report`(`apps/pms_app/doc/contents/access_paths.csv`)・機能コード `1`(画面 `1P`。`doc/page_code_list.yml`。連想できる文字が残っていないため数字)。DB のアクセスパスの登録(一般ユーザーへの許可の対象にする)は、PERO・`07_dummy` で別に行う(管理者は常に開ける)。

## テスト
`flutter test`(サーバー不要): ViewModel の単体(選択・言語・書き出し・失敗・5,000 行のストリームとページ番号・印刷プレビュー・印刷・ダイレクト印刷のプリンタの優先順位・設定の保存と復元)、組み込み(遷移先・ルート・メニューの言語)、画面(一覧・プレビュー・帳票の言語・書き出し・使用言語)。`example` に、起動・遷移のテスト。`apps/pms_app_example/test/report_feature_test.dart` が、実物のアプリの枠への載り方(メニュー・ルート)を確かめる。

## example と多言語
1.  ビジュアルテスト用に `example`(Windows 向け)を持つ。`flutter run -d windows`(`FeatureHost`)。
1.  文字は `lib/src/report_labels.dart` の固定ラベル(slang は使わず、`screen_mvvm` の `LabelCatalog`。`packages/ui/screen_mvvm/CLAUDE.md`)。

## 規則/仕様
`packages/features` の他のパッケージと同じ(ディレクトリ/ファイル・命名・バレルファイル・JSON 化・ログ・GoF)。
生成結果のレポートは `doc/log`、使い方は `doc/contents`、追加・変更の指示は `issue`。決定の経緯は、リポジトリのルートの `issue/20261201_0001.md`。

## 規則: プロジェクト間をまたぐ指示
指示や実装が、プロジェクト(アプリ・ライブラリ)をまたいで行われるときの`issue`・`doc/log`の扱い。
1.  指示をしたプロジェクト
    1.  `doc/log`に、指示の内容・指示した先のプロジェクト・実施した結果を記録する。
2.  指示を受けたプロジェクト
    1.  指示の内容と、指示をしたプロジェクトを`issue`に追加する。
    2.  実施した結果を`doc/log`に記録する。

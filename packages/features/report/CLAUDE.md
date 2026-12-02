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

## レポートマスタ(画面ごとの標準 + 使えるレポート)
画面(アクセスパス)ごとに、**標準のレポート 1 件と、使えるレポート(複数)**を持つ。DB は `mstr_report`(ルートの `CLAUDE.md` の「帳票(レポートマスタ)」)。
1.  **解決順**: 利用者が最後に選んだもの(端末の設定。画面ごと)> **DB の標準**(`is_default`)> **同梱の標準**(コードで持つ。DB に標準が無い画面)。画面から指定したレポート(`reportDestinationFor` の `reportId`)が最優先。一覧に無い・読めない(壊れた定義)ときは、次の候補 → その画面の標準にして、失敗を通知する(画面は開く)。
1.  **取得元**: `MasterReportSource`(1 つの画面のレポート)。一覧は、標準を先頭・コード順・最後に同梱。id は `db:<mstr_report_id>`・`bundled:<id>`。窓口 `IReportMasterGateway`(`listForScreen`・`loadTemplateJson`・`setDefault`)。既定は空のメモリ上(`InMemoryReportMasterGateway`)で、本番の実装 `GraphqlReportMasterGateway`(`report_model` の `v_report_for_screen` の読み取り・`report_set_default`。定義(JSON)のファイルは `readFile` で受け、`pms_app` が PocketBase の共有ファイル(`SharedFileService.download`)から読む)を、アプリが `reportMasterGatewayProvider` で差し込む(`pms_app` の `reportOverrides()`。GraphQL に接続しないときはメモリ上の空)。登録・更新・ファイルの取り込みの画面(管理者の台帳)は未実装。
1.  **画面から帳票を出す**(契約 `report_api.dart`): 各画面(機能)が、アクセスパスのデータの提供元 `IReportDataProvider`(画面の検索結果 → `ReportInput`。大容量はテキストのストリーム)を `reportDataProviderRegistryProvider` に登録する → 画面の操作が `reportDestinationFor(accessPath, {reportId, params})` を開く(`/report?path=…&id=…&p.キー=値`)→ 帳票の出力の画面が、その画面のレポートを引き、提供元のデータを差す。画面なしの `/report` は、組み込みの見本の一覧。
1.  **台帳(実体の一覧)の帳票**: 台帳の見出しの「帳票」ボタン(`feature_shared` の `EntityFeatureModule`。`entityReportEnabledProvider` が true のとき。`pms_app` が差し込む)が、いま見ている台帳(画面に出している項目・表示名・絞り込み)を要求 `EntityReportRequest`(`entityReportRequestsProvider`)にして、`/report?path=/e/<実体のキー>` へ進む。帳票の出力は、そのアクセスパスのレポートマスタ(DB の標準 > **同梱の標準**)を引く。同梱の標準は台帳の列で作る(`entity/entity_report.dart`。A4 横・題名・日付・表・ページ番号。数値は右寄せ)。データは台帳の行を 1 行ずつ流す(JSON Lines)。複数行・ファイル・条件の項目は出さない。参照は参照先の表示名・真偽は はい/いいえ。画面を持つ機能(受注など)が独自の帳票を出すときは、`reportDataProviderRegistryProvider` に提供元を登録する(登録があれば台帳の要求より優先)。
1.  **レコードレポート(1 件 + 子)**: 行の操作(例: 発注の「レコード帳票」)が、選んだ 1 件の項目と、所有する子の台帳(例: 発注明細)を要求にして(`EntityFeatureModule.openRecordReport`。`kind=record`)、`/report?path=/e/<実体のキー>&kind=record` へ進む。同梱の標準は、項目の見出しと値(2 列。A4 縦)+ 子の表(共通値の中の配列。キーは子の実体のキー)+ ページ番号。**標準は画面と種類(リスト・レコード)ごとに 1 件**。一覧・利用者の選択の記憶・提供元の登録簿のキーも、種類ごと(`entityReportStoreKey(path, record: true)` = `<path>#record`)。DB のレポートの種類は `is_record`(`ReportMasterEntry.isRecord`)。行の操作「レコード帳票」は、機能の台帳が `withRecordReportAction(定義)`(`feature_shared`)で足す(操作の処理・名前は台帳の基底が持つ。機能ごとの処理・文字は不要)。**現在の対象**: 受注(`sales`。子 = 受注明細)・出荷予定(子 = 出荷指示)・品目(`item`)・発注(`purchasing`。子 = 発注明細)・生産計画(`production_plan` の `opsplan`。子 = 作業指示。作業指示になるもの)・作業指示(`workplan`)・作業実績(`work_record` の `workrec`。子 = 成績書)・コンテナ・ロットの在庫(`stockstatus`。バーコードの入出庫の対象)。子の台帳を持つ実体は、すべて対象(`withRecordReportActions(定義, {キー})`。会社・役職・部署・作業者・承認パターン、工程・作業・作業の資源、異常・リスク(受注明細・工程)・監査標準・監査チーム・監査・再発防止、点検の項目・工程・予定・予定明細・結果、利害関係者、品目の工程、引当予約・資材計画の親、未受入・受入実績)。ほかの台帳へも、同じ 1 行で足せる。
1.  **画面の使い方**: 見出しと戻るボタンは `app_shell` の `ScreenScaffold`。プレビューの大きさは、**表示の幅に用紙の幅を合わせた大きさを 100%** とする割合(`ReportPrintViewModel.zoom`。50%〜300%)で、画面の大きさに追随する。台帳の「印刷」ボタンは、`action=print`(`reportActionQuery`・`reportActionPrint`。`reportDestinationFor(print: true)`)で開き、読み込みのあとにすぐ印刷ダイアログを出す(`printAfterLoad`)。PDF の書き出し(`FilePickerReportPdfSaver`)は、保存先を選んだあと、書かれていなければ自分で書く。
1.  **データのキー(レイアウトの作成を助ける)**: データの提供元が `IReportDataCatalogProvider`(`report_api.dart`)も実装すると、`ReportBundle.catalog`(`DataKeyCatalog` = キー + 確認用のデータ)が付き、画面の「キーを書き出す」(`ReportPrintViewModel.exportKeys`。`keys_<名前>.json`)が使える。帳票作成アプリ(`tools/report_designer`)で取り込み、キーを選んで割り当てる。台帳・レコードの提供元(`EntityReportDataProvider`)は、台帳の列・子の台帳から自動で教える。
1.  **標準にする**: 管理者だけ(`reportCanManageProvider`。`pms_app` は管理者かどうかで差し込む。DB 側もレポートマスタの更新を管理者だけに限る)。DB のレポートだけ・まだ標準でないものだけ。DB 関数 `report_set_default`(同じ画面の標準を外して付ける)。
1.  利用者の選択(画面ごと)は、設定 `report_settings` の `selected` に保存・復元する(`reportSelectionProvider`)。

## テスト
`flutter test`(サーバー不要): ViewModel の単体(選択・言語・書き出し・失敗・5,000 行のストリームとページ番号・印刷プレビュー・印刷・ダイレクト印刷のプリンタの優先順位・設定の保存と復元)、組み込み(遷移先・ルート・メニューの言語)、画面(一覧・プレビュー・帳票の言語・書き出し・使用言語)。`example` に、起動・遷移のテスト。`test/report_master_test.dart`(標準の解決順・一覧・読み込み・標準の切り替え・画面の流れ・選択の記憶)。`apps/pms_app_example/test/report_feature_test.dart` が、実物のアプリの枠への載り方(メニュー・ルート)を確かめる。

## example と多言語
1.  ビジュアルテスト用に `example`(Windows 向け)を持つ。`flutter run -d windows`(`FeatureHost`)。
1.  文字は `lib/src/report_labels.dart` の固定ラベル(slang は使わず、`screen_mvvm` の `LabelCatalog`。`packages/ui/screen_mvvm/CLAUDE.md`)。

## 規則/仕様
`packages/features` の他のパッケージと同じ(ディレクトリ/ファイル・命名・バレルファイル・JSON 化・ログ・GoF)。
生成結果のレポートは `doc/log`、使い方は `doc/contents`、追加・変更の指示は `issue`。決定の経緯は、リポジトリのルートの `issue/202612.md#20261201_0001`。

## 規則: プロジェクト間をまたぐ指示
指示や実装が、プロジェクト(アプリ・ライブラリ)をまたいで行われるときの`issue`・`doc/log`の扱い。
1.  指示をしたプロジェクト
    1.  `doc/log`に、指示の内容・指示した先のプロジェクト・実施した結果を記録する。
2.  指示を受けたプロジェクト
    1.  指示の内容と、指示をしたプロジェクトを`issue`に追加する。
    2.  実施した結果を`doc/log`に記録する。

# report ソフトウェア設計記述(SDD)

> このファイルは `tools/doc_gen`(`dart run tools/doc_gen/bin/doc_gen.dart`)が、ソース・pubspec・CLAUDE.md・テストから生成した。手で足す内容は、末尾の「補足(手書き)」の枠の中に書く(再生成しても残る)。

## 1. 概要

report: 帳票の出力(帳票の定義を選び、データを差し込んでプレビューし、PDF にする)。画面は MVVM(screen_mvvm)、固定ラベルは注入で多言語。

- 層: features(1 機能 = 1 パッケージの画面・ルート・ハンドラ)
- 要求は `doc/SRS.md`(同じフォルダ)に書く。システム全体の設計は、ルートの `doc/SDD.md`。

## 2. 構成

| 項目 | 内容 |
|---|---|
| 場所 | `packages/features/report` |
| Dart ファイル(生成物を除く) | 11 |
| `lib/src` の分け方 | `entity(1)`、`master(2)` |
| 多言語(slang) | なし |
| example(単体で画面を確認するアプリ) | あり |
| 使い方・画面イメージ(`doc/contents`) | 1 件 |

## 3. 公開面と主要な型

### 3.1 手書きの公開面

| 名前 | 種類 | 責務 | 定義 |
|---|---|---|---|
| `ReportModule` | クラス | 帳票の出力をアプリへ組み込むための口。ルート・遷移先・メニューは [ScreenFeatureModule] が受け持つ。 | `lib/src/report_module.dart` |
| `reportFeature` | 定数・その他 |  | `lib/src/report_module.dart` |
| `ReportNotice` | 列挙型 | 画面に出す通知の種類(文字にするのは画面。固定ラベルの `notice.<名前>`)。 | `lib/src/report_print_view_model.dart` |
| `ReportPrintViewModel` | クラス | 帳票の出力の ViewModel(MVVM の VM)。帳票を選び、データを差し込んだプレビュー・PDF の書き出し・ | `lib/src/report_print_view_model.dart` |
| `GraphqlReportMasterGateway` | クラス | レポートマスタの窓口の GraphQL 版(DB の `v_report_for_screen` と `report_set_default`)。 | `lib/src/master/graphql_report_master_gateway.dart` |
| `ReportMasterEntry` | クラス | 画面(アクセスパス)に属するレポートマスタの 1 件(DB の `v_report_for_screen` の 1 行)。 | `lib/src/master/report_master.dart` |
| `IReportMasterGateway` | インターフェイス | レポートマスタの窓口(DB・PocketBase)。`report` の画面・取得元はこの型だけを知る。 | `lib/src/master/report_master.dart` |
| `InMemoryReportMasterGateway` | クラス | メモリ上の窓口(テスト・example・DB に接続しないとき)。 | `lib/src/master/report_master.dart` |
| `BundledReportDefinition` | クラス | 同梱の標準(DB に標準が無い画面のために、コードで持つ帳票)。 | `lib/src/master/report_master.dart` |
| `MasterReportSource` | クラス | 1 つの画面(アクセスパス)のレポートの取得元。**DB の標準 > 同梱の標準**、使えるレポートの一覧を返す。 | `lib/src/master/report_master.dart` |
| `reportSourceProvider` | Riverpod プロバイダ | 帳票の取得元。既定は組み込みの見本。アプリが、本物の取得元(DB・ファイルなど)に差し替える。 | `lib/src/report_services.dart` |
| `reportMasterGatewayProvider` | Riverpod プロバイダ | レポートマスタの窓口(DB・PocketBase)。既定はメモリ上の空(DB に接続しないとき、画面の標準は同梱の標準だけ)。 | `lib/src/report_services.dart` |
| `reportBundledStandardsProvider` | Riverpod プロバイダ | 同梱の標準(アクセスパス → 帳票)。DB に標準が無い画面は、これを標準として出す。アプリ・機能が差し込む。 | `lib/src/report_services.dart` |
| `reportCanManageProvider` | Riverpod プロバイダ | レポートの管理(標準にする)ができるか。既定は false。アプリが、管理者かどうかで差し込む。 | `lib/src/report_services.dart` |
| `reportSelectionProvider` | Riverpod プロバイダ | 画面ごとに、利用者が最後に選んだレポート(アクセスパス → 一覧の id)。端末のローカル設定として保存する。 | `lib/src/report_services.dart` |
| `IReportPdfSaver` | インターフェイス | PDF の保存先を選んで書く窓口。既定は OS のダイアログ。テスト・example で差し替える。 | `lib/src/report_services.dart` |
| `FilePickerReportPdfSaver` | クラス |  | `lib/src/report_services.dart` |
| `reportPdfSaverProvider` | Riverpod プロバイダ |  | `lib/src/report_services.dart` |
| `reportFontsProvider` | Riverpod プロバイダ | PDF に埋め込むフォントを読む関数。既定は `markdown_pdf` 同梱の日本語フォント(1 回読んで使い回す)。 | `lib/src/report_services.dart` |
| `reportPrinterProvider` | Riverpod プロバイダ | 印刷の窓口(印刷ダイアログ・ダイレクト印刷・プリンタの一覧)。既定は `printing` ライブラリ。テストで差し替える。 | `lib/src/report_services.dart` |
| `ReportPreviewBuilder` | 型の別名 | 印刷プレビューの画面の作り方。既定は `printing` の `PdfPreview`。テストで差し替える(プラグインを使わない)。 | `lib/src/report_services.dart` |
| `reportPreviewBuilderProvider` | Riverpod プロバイダ |  | `lib/src/report_services.dart` |
| `reportAppPrinterProvider` | Riverpod プロバイダ | **アプリが指定するダイレクト印刷のプリンタ**の名前(空は指定なし)。 | `lib/src/report_services.dart` |
| `ReportSettingsOriginator` | クラス | ダイレクト印刷の指定を、保存・復元する持ち主(`settings_keeper`)。保存先は知らない(アプリが選ぶ)。 | `lib/src/report_services.dart` |
| `reportSettingsOriginatorProvider` | Riverpod プロバイダ |  | `lib/src/report_services.dart` |
| `reportSettingsAutoSaveProvider` | Riverpod プロバイダ | 帳票の設定が変わるたびに保存する。アプリが起動時に一度読む(復元の後に読むこと)。 | `lib/src/report_services.dart` |
| `reportSourceFactoryProvider` | 定数・その他 |  | `lib/src/report_services.dart` |
| `ReportSummary` | クラス | 出力できる帳票の 1 件(一覧の表示用)。 | `lib/src/report_source.dart` |
| `ReportBundle` | クラス | 帳票の定義と、差し込むデータ([ReportInput]。共通値 + 明細。明細はテキストのストリームでもよい)。 | `lib/src/report_source.dart` |
| `IReportSource` | インターフェイス | 帳票の取得元(定義とデータ)。画面は取得元を知らない(アプリが Provider で差し込む)。 | `lib/src/report_source.dart` |
| `BundledReportSource` | クラス | 組み込みの見本の取得元(メモリ上)。請求書と、バーコードの票。 | `lib/src/report_source.dart` |
| `reportDestinationFor` | 関数 | 画面(アクセスパス)のレポートを出力する遷移先。 | `lib/report_api.dart` |
| `ReportDataRequest` | クラス | データの提供元への要求。 | `lib/report_api.dart` |
| `IReportDataProvider` | インターフェイス | 画面ごとの**データの提供元**。画面の検索結果などを、帳票の共通値 + 明細([ReportInput])にして返す。 | `lib/report_api.dart` |
| `IReportDataCatalogProvider` | インターフェイス | データの提供元が、**帳票に差し込めるキー(画面が渡す変数名)**と確認用のデータを教える窓口(任意。[IReportDataProvider] と一緒に実装する)。 | `lib/report_api.dart` |
| `ReportDataProviderRegistry` | クラス |  | `lib/report_api.dart` |

## 4. デザインパターン

| 型 | パターン(コメントの記述) | 定義 |
|---|---|---|
| `GraphqlReportMasterGateway` | Adapter(生成されたモデルと、画面の [IReportMasterGateway] を変換する) | `lib/src/master/graphql_report_master_gateway.dart` |
| `IReportMasterGateway` | Gateway。 | `lib/src/master/report_master.dart` |
| `IReportSource` | Strategy(取得元の差し替え)。 | `lib/src/report_source.dart` |

## 5. 依存関係

- 依存先(ワークスペース内): `report_model`、`feature_shared`、`app_shell`、`screen_mvvm`、`report_view`、`report_print`、`settings_keeper`、`report_template`、`localized_values`、`markdown_pdf`
- 利用元: `pms_app`(アプリ)
- 外部パッケージ: `flutter_riverpod`、`file_picker`、`go_router`、`graphql`

## 6. 設計上の決定(`CLAUDE.md` より)

- **画面(Html のメニューには無い。メニューは「帳票」のグループ)**: 帳票の出力(`/report`): 左に帳票の一覧と印刷の設定(アプリのプリンタの指定)、右にプレビュー(帳票の言語・**開始ページ番号**・拡大・ページ)と操作(**印刷プレビュー**・**印刷**・**ダイレクト印刷**・PDF の書き出し)。
- **構成**: | 種別 | ファイル | 内容 |
- **仕様**: **MVVM の組み込み**: アプリの枠(ルート・遷移先・メニュー・使用言語)への接続は、`feature_shared` の `ScreenFeatureModule`(`ScreenFeature` を `FeatureModule` に合わせる Adapter)が受け持つ。この機能は `feature`(`reportFeature`)を返すだけ。ル…
- **レポートマスタ(画面ごとの標準 + 使えるレポート)**: 画面(アクセスパス)ごとに、**標準のレポート 1 件と、使えるレポート(複数)**を持つ。DB は `mstr_report`(ルートの `CLAUDE.md` の「帳票(レポートマスタ)」)。
- **example と多言語**: ビジュアルテスト用に `example`(Windows 向け)を持つ。`flutter run -d windows`(`FeatureHost`)。

## 7. エラー処理・ログ

- このライブラリは、ログを直接出さない(エラーは例外・結果の型で呼び出し側へ返す)。
- エラーは、文字列ではなく種類(列挙型・例外の型)で持ち、画面が表示するときに文字にする。

## 8. テスト方針

テストファイル: `test/entity_report_test.dart`(9)、`test/report_master_test.dart`(12)、`test/report_test.dart`(20)

データの取得元は `IDataRepository`(`data_strategist`)で受け、テストは `data_test_harness`(`dev_dependencies` だけ)の代役を使う。サーバーを使うテストは `serverTest`(接続できなければ中止)で、サーバーのデータは変えない。

## 補足(手書き)

<!-- manual:begin -->
<!-- manual:end -->

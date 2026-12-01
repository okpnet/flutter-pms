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
| Dart ファイル(生成物を除く) | 8 |
| `lib/src` の分け方 | (分けていない、または `lib/src` が無い) |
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
| `reportSourceProvider` | Riverpod プロバイダ | 帳票の取得元。既定は組み込みの見本。アプリが、本物の取得元(DB・ファイルなど)に差し替える。 | `lib/src/report_services.dart` |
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
| `ReportSummary` | クラス | 出力できる帳票の 1 件(一覧の表示用)。 | `lib/src/report_source.dart` |
| `ReportBundle` | クラス | 帳票の定義と、差し込むデータ([ReportInput]。共通値 + 明細。明細はテキストのストリームでもよい)。 | `lib/src/report_source.dart` |
| `IReportSource` | インターフェイス | 帳票の取得元(定義とデータ)。画面は取得元を知らない(アプリが Provider で差し込む)。 | `lib/src/report_source.dart` |
| `BundledReportSource` | クラス | 組み込みの見本の取得元(メモリ上)。請求書と、バーコードの票。 | `lib/src/report_source.dart` |

## 4. デザインパターン

| 型 | パターン(コメントの記述) | 定義 |
|---|---|---|
| `IReportSource` | Strategy(取得元の差し替え)。 | `lib/src/report_source.dart` |

## 5. 依存関係

- 依存先(ワークスペース内): `feature_shared`、`screen_mvvm`、`report_view`、`report_print`、`settings_keeper`、`report_template`、`localized_values`、`markdown_pdf`
- 利用元: `pms_app`(アプリ)
- 外部パッケージ: `flutter_riverpod`、`file_picker`

## 6. 設計上の決定(`CLAUDE.md` より)

- **画面(Html のメニューには無い。メニューは「帳票」のグループ)**: 帳票の出力(`/report`): 左に帳票の一覧と印刷の設定(アプリのプリンタの指定)、右にプレビュー(帳票の言語・**開始ページ番号**・拡大・ページ)と操作(**印刷プレビュー**・**印刷**・**ダイレクト印刷**・PDF の書き出し)。
- **構成**: | 種別 | ファイル | 内容 |
- **仕様**: **MVVM の組み込み**: アプリの枠(ルート・遷移先・メニュー・使用言語)への接続は、`feature_shared` の `ScreenFeatureModule`(`ScreenFeature` を `FeatureModule` に合わせる Adapter)が受け持つ。この機能は `feature`(`reportFeature`)を返すだけ。ル…
- **example と多言語**: ビジュアルテスト用に `example`(Windows 向け)を持つ。`flutter run -d windows`(`FeatureHost`)。

## 7. エラー処理・ログ

- このライブラリは、ログを直接出さない(エラーは例外・結果の型で呼び出し側へ返す)。
- エラーは、文字列ではなく種類(列挙型・例外の型)で持ち、画面が表示するときに文字にする。

## 8. テスト方針

テストファイル: `test/report_test.dart`(15)

データの取得元は `IDataRepository`(`data_strategist`)で受け、テストは `data_test_harness`(`dev_dependencies` だけ)の代役を使う。サーバーを使うテストは `serverTest`(接続できなければ中止)で、サーバーのデータは変えない。

## 補足(手書き)

<!-- manual:begin -->
<!-- manual:end -->

# report ソフトウェア要求仕様(SRS)

> このファイルは `tools/doc_gen`(`dart run tools/doc_gen/bin/doc_gen.dart`)が、ソース・pubspec・CLAUDE.md・テストから生成した。手で足す内容は、末尾の「補足(手書き)」の枠の中に書く(再生成しても残る)。

## 1. はじめに

### 1.1 目的

report: 帳票の出力(帳票の定義を選び、データを差し込んでプレビューし、PDF にする)。画面は MVVM(screen_mvvm)、固定ラベルは注入で多言語。

帳票の出力(帳票の定義を選び、データを差し込んでプレビューし、PDF にする)。`packages/features/CLAUDE.md` の[規則/仕様]を必ず適用する。 **MVVM(`screen_mvvm`)で作った最初の機能**。画面(View)と機能(ViewModel)を分け、デザインはテーマから、文字は固定ラベルの注入(多言語)で決める。帳票の定義・PDF は `report_template`、画面の表示は `report_view`。帳票は `tools/report_designer` で作る。

### 1.2 範囲

- 場所: `packages/features/report`(features(1 機能 = 1 パッケージの画面・ルート・ハンドラ))
- 種類: Flutter パッケージ
- 参照: ワークスペースのルート `CLAUDE.md`(アーキテクチャ・規則)、`doc/SRS.md`(システム全体)、このライブラリの `doc/SDD.md`(設計)、`CLAUDE.md`(規則・仕様)。

## 2. 全体説明

### 2.1 利用元(このライブラリを使うもの)

`pms_app`(アプリ)

### 2.2 依存先(ワークスペース内)

`report_model`、`feature_shared`、`app_shell`、`screen_mvvm`、`report_view`、`report_print`、`settings_keeper`、`report_template`、`localized_values`、`markdown_pdf`

依存は上から下への一方向だけ(`apps → features → core → ui / model_providers / infra → foundation`)。逆向き・同じ層どうし(features どうしなど)の依存を持たない。

### 2.3 制約

- 規則は `CLAUDE.md`(ルート・層・パッケージ)に従う。名前は Flutter の慣習、クラス名は意味が通る英語の名詞。
- 生成物(`*.g.dart`・`*.graphql.dart`・`strings*.g.dart` ほか)は手で編集しない。
- GraphQL へ通信する前に、メンテナンス中・セッション切れを確認する(アプリ側。`GraphqlAccessGuard`)。

## 3. 機能要件

このライブラリは、次の公開面(型・関数)を提供する。

| ID | 名前 | 種類 | 要求(ドキュメントコメントより) |
|---|---|---|---|
| FR-01 | `ReportModule` | クラス | 帳票の出力をアプリへ組み込むための口。ルート・遷移先・メニューは [ScreenFeatureModule] が受け持つ。 |
| FR-02 | `reportFeature` | 定数・その他 |  |
| FR-03 | `ReportNotice` | 列挙型 | 画面に出す通知の種類(文字にするのは画面。固定ラベルの `notice.<名前>`)。 |
| FR-04 | `ReportPrintViewModel` | クラス | 帳票の出力の ViewModel(MVVM の VM)。帳票を選び、データを差し込んだプレビュー・PDF の書き出し・ |
| FR-05 | `GraphqlReportMasterGateway` | クラス | レポートマスタの窓口の GraphQL 版(DB の `v_report_for_screen` と `report_set_default`)。 |
| FR-06 | `ReportMasterEntry` | クラス | 画面(アクセスパス)に属するレポートマスタの 1 件(DB の `v_report_for_screen` の 1 行)。 |
| FR-07 | `IReportMasterGateway` | インターフェイス | レポートマスタの窓口(DB・PocketBase)。`report` の画面・取得元はこの型だけを知る。 |
| FR-08 | `InMemoryReportMasterGateway` | クラス | メモリ上の窓口(テスト・example・DB に接続しないとき)。 |
| FR-09 | `BundledReportDefinition` | クラス | 同梱の標準(DB に標準が無い画面のために、コードで持つ帳票)。 |
| FR-10 | `MasterReportSource` | クラス | 1 つの画面(アクセスパス)のレポートの取得元。**DB の標準 > 同梱の標準**、使えるレポートの一覧を返す。 |
| FR-11 | `reportSourceProvider` | Riverpod プロバイダ | 帳票の取得元。既定は組み込みの見本。アプリが、本物の取得元(DB・ファイルなど)に差し替える。 |
| FR-12 | `reportMasterGatewayProvider` | Riverpod プロバイダ | レポートマスタの窓口(DB・PocketBase)。既定はメモリ上の空(DB に接続しないとき、画面の標準は同梱の標準だけ)。 |
| FR-13 | `reportBundledStandardsProvider` | Riverpod プロバイダ | 同梱の標準(アクセスパス → 帳票)。DB に標準が無い画面は、これを標準として出す。アプリ・機能が差し込む。 |
| FR-14 | `reportCanManageProvider` | Riverpod プロバイダ | レポートの管理(標準にする)ができるか。既定は false。アプリが、管理者かどうかで差し込む。 |
| FR-15 | `reportSelectionProvider` | Riverpod プロバイダ | 画面ごとに、利用者が最後に選んだレポート(アクセスパス → 一覧の id)。端末のローカル設定として保存する。 |
| FR-16 | `IReportPdfSaver` | インターフェイス | PDF の保存先を選んで書く窓口。既定は OS のダイアログ。テスト・example で差し替える。 |
| FR-17 | `FilePickerReportPdfSaver` | クラス |  |
| FR-18 | `reportPdfSaverProvider` | Riverpod プロバイダ |  |
| FR-19 | `reportFontsProvider` | Riverpod プロバイダ | PDF に埋め込むフォントを読む関数。既定は `markdown_pdf` 同梱の日本語フォント(1 回読んで使い回す)。 |
| FR-20 | `reportPrinterProvider` | Riverpod プロバイダ | 印刷の窓口(印刷ダイアログ・ダイレクト印刷・プリンタの一覧)。既定は `printing` ライブラリ。テストで差し替える。 |
| FR-21 | `ReportPreviewBuilder` | 型の別名 | 印刷プレビューの画面の作り方。既定は `printing` の `PdfPreview`。テストで差し替える(プラグインを使わない)。 |
| FR-22 | `reportPreviewBuilderProvider` | Riverpod プロバイダ |  |
| FR-23 | `reportAppPrinterProvider` | Riverpod プロバイダ | **アプリが指定するダイレクト印刷のプリンタ**の名前(空は指定なし)。 |
| FR-24 | `ReportSettingsOriginator` | クラス | ダイレクト印刷の指定を、保存・復元する持ち主(`settings_keeper`)。保存先は知らない(アプリが選ぶ)。 |
| FR-25 | `reportSettingsOriginatorProvider` | Riverpod プロバイダ |  |
| FR-26 | `reportSettingsAutoSaveProvider` | Riverpod プロバイダ | 帳票の設定が変わるたびに保存する。アプリが起動時に一度読む(復元の後に読むこと)。 |
| FR-27 | `reportSourceFactoryProvider` | 定数・その他 |  |
| FR-28 | `ReportSummary` | クラス | 出力できる帳票の 1 件(一覧の表示用)。 |
| FR-29 | `ReportBundle` | クラス | 帳票の定義と、差し込むデータ([ReportInput]。共通値 + 明細。明細はテキストのストリームでもよい)。 |
| FR-30 | `IReportSource` | インターフェイス | 帳票の取得元(定義とデータ)。画面は取得元を知らない(アプリが Provider で差し込む)。 |
| FR-31 | `BundledReportSource` | クラス | 組み込みの見本の取得元(メモリ上)。請求書と、バーコードの票。 |
| FR-32 | `reportDestinationFor` | 関数 | 画面(アクセスパス)のレポートを出力する遷移先。 |
| FR-33 | `ReportDataRequest` | クラス | データの提供元への要求。 |
| FR-34 | `IReportDataProvider` | インターフェイス | 画面ごとの**データの提供元**。画面の検索結果などを、帳票の共通値 + 明細([ReportInput])にして返す。 |
| FR-35 | `IReportDataCatalogProvider` | インターフェイス | データの提供元が、**帳票に差し込めるキー(画面が渡す変数名)**と確認用のデータを教える窓口(任意。[IReportDataProvider] と一緒に実装する)。 |
| FR-36 | `ReportDataProviderRegistry` | クラス |  |

### 3.1 仕様の要点(`CLAUDE.md` より)

- **画面(Html のメニューには無い。メニューは「帳票」のグループ)**: 帳票の出力(`/report`): 左に帳票の一覧と印刷の設定(アプリのプリンタの指定)、右にプレビュー(帳票の言語・**開始ページ番号**・拡大・ページ)と操作(**印刷プレビュー**・**印刷**・**ダイレクト印刷**・PDF の書き出し)。
- **構成**: | 種別 | ファイル | 内容 |
- **仕様**: **MVVM の組み込み**: アプリの枠(ルート・遷移先・メニュー・使用言語)への接続は、`feature_shared` の `ScreenFeatureModule`(`ScreenFeature` を `FeatureModule` に合わせる Adapter)が受け持つ。この機能は `feature`(`reportFeature`)を返すだけ。ル…
- **レポートマスタ(画面ごとの標準 + 使えるレポート)**: 画面(アクセスパス)ごとに、**標準のレポート 1 件と、使えるレポート(複数)**を持つ。DB は `mstr_report`(ルートの `CLAUDE.md` の「帳票(レポートマスタ)」)。
- **example と多言語**: ビジュアルテスト用に `example`(Windows 向け)を持つ。`flutter run -d windows`(`FeatureHost`)。

## 4. 非機能要件

| ID | 要求 | このライブラリでの状態 |
|---|---|---|
| NFR-01 | ログ: 実行したときの、このライブラリが発生元のエラーだけを残す。ロガーは Riverpod(`loggerProvider`)から受ける | 該当の処理が無い、または呼び出し側が受け持つ |
| NFR-02 | 多言語: 表示する文字列は言語ファイル(slang)に置き、`localeProvider` で選ぶ | 画面の文字列を持たない、または対象外 |
| NFR-03 | バレルファイル: 使う側は 1 行の import で解決できる | `lib/report.dart` ほか |
| NFR-04 | JSON 化: 公開するクラスのインスタンスを、エラー追跡のために JSON にできる(復元の目的では使わない) | 必要な型だけ(各型の `toJson`) |
| NFR-05 | テスト: 通常のテストを持つ。サーバーを使うテストは `--exclude-tags server` で除外できる | 41 件(5 節) |
| NFR-06 | 依存の向き: 上から下への一方向だけ | 2.2 のとおり |
| NFR-07 | 生成物は手で編集しない | 生成の入口(`gql/*.yaml`・`tools/entity_gen`・`dart run slang`)から再生成する |

## 5. 検証(テストが確かめている要求)

テストファイル 3 件、テストケース 41 件。

- `test/entity_report_test.dart`
  - 同梱の標準は、A4 横・列の数だけの表・見出し・ページ番号で、検査に通る
  - 台帳の行が、表に流れてページに分かれる(1 行ずつ流す)
  - 同梱の標準は、A4 縦・項目の見出しと値・子の表(共通値の中の配列)で、検査に通る
  - 1 件の項目と子の行が共通値に入り、子の行が表に出る
  - 取得元は、種類(リスト・レコード)ごとに、DB のレポートを分ける。標準も種類ごと
  - リスト: title・issuedAt と、行の配列 rows(子のキー = 台帳の列)。確認用のデータは先頭の数行
  - レコード: 1 件の項目のキー + 子の配列(キー = 子の実体)。確認用のデータは項目と子の先頭の数行
  - 同梱の標準は、自分が教えるキーの中だけを使う(キーを持たせても、検査の unknownKey が出ない)
  - 取得元の読み込みでキーが付き、画面の「キーを書き出す」が JSON を保存する
- `test/report_master_test.dart`
  - 画面のレポートだけを、標準を先頭に、コード順で一覧する。他の画面のものは出さない
  - DB に標準があれば、同梱は標準にならない(一覧の最後に出る)。無ければ、同梱が標準になる
  - 読み込み: DB のレポートの定義(JSON)・同梱・データの提供元の結果。読めないものは StateError
  - 標準の切り替え(窓口): 同じ画面の標準が 1 件のまま入れ替わる。他の画面には影響しない
  - 最初に開くレポート: 画面の指定 > 利用者が最後に選んだもの > 画面の標準
  - 指定したレポートが一覧に無いときは、次の候補(利用者の選択 → 標準)にする
  - 利用者が選ぶと、画面ごとの選択として通知する(自動で選んだときは通知しない)
  - 標準にする: 管理者だけ・DB のレポートだけ・まだ標準でないものだけ。切り替えたあと、一覧が更新される
  - 遷移先: 画面のパス・レポート・画面の条件を、クエリにして渡す
  - 提供元の登録簿: 同じ画面の重複は登録できない
  - 画面: 画面のレポートの一覧(標準の印)・画面のデータのプレビュー・選択を覚える・標準にする
  - 選択の記憶の保存と復元(settings_keeper)
- `test/report_test.dart`
  - 一覧を読んで先頭の帳票を開く。選ぶとページが戻る。言語・ページの切り替え
  - 大容量: 明細 5,000 行のストリームを読み、ページ割りとページ番号(開始番号だけを指定)
  - PDF を書き出す(帳票の名前・言語・開始番号を反映)。取り消しは何も通知しない
  - 印刷プレビュー(PDF を作って表示)と、印刷ダイアログでの印刷
  - 台帳の「印刷」ボタンから開いたとき(printAfterLoad)は、読み込みのあと、すぐ印刷ダイアログを出す
  - 台帳の「印刷」ボタン: 帳票の即時印刷が true なら、ダイアログなしでダイレクト印刷する(アプリの指定が優先)
  - 即時印刷が true で、プリンタの指定が無ければ、既定のプリンタへ送る
  - 即時印刷が false なら、印刷ダイアログを出す
  - 拡大は、用紙の幅を表示の幅に合わせた大きさに対する割合(既定 100%。範囲に収まる)
  - 失敗は通知にする(取得元・フォント・保存)
  - 指定が無ければ、既定のプリンタへ
  - 帳票の共通部の指定が、既定のプリンタより優先
  - アプリの指定が、帳票の共通部の指定より優先
  - 指定のプリンタが無いときは、別のプリンタへ回さず、通知する(印刷しない)
  - 指定も既定のプリンタも無いときは、通知して印刷しない(プレビューには切り替えない)
  - 送れなかったときは通知にする(落ちない)
  - 保存して、別のコンテナで復元できる(settings_keeper)
  - 遷移先・パス・ルート(契約の遷移先から、画面のパスへ)
  - メニューの項目を、使用言語で出す
  - 画面: プレビュー・帳票の言語・開始ページ・印刷プレビュー・ダイレクト印刷・PDF の書き出し・使用言語

## 補足(手書き)

<!-- manual:begin -->
<!-- manual:end -->

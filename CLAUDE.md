# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## ワークスペース概要

Dart pub workspace + melos のモノレポ(Flutter, Windows デスクトップ向け)。ルートの [pubspec.yaml](pubspec.yaml) が workspace 定義と melos 設定を兼ね、`pubspec.lock` はルートに1つだけ。セットアップ手順の詳細は [WORKSPACE.md](WORKSPACE.md)。

workspace 対象は `apps/*` と `packages/*/*`(フォルダを置けば自動で対象。ルート pubspec の編集は不要)。`tools/`(database, docker, uml)は対象外。

## コマンド

PowerShell から実行。melos は `dart pub global activate melos` で導入済みの前提。

```powershell
flutter pub get                      # workspace 全体を一括解決(ルートで)
melos bootstrap                      # ルート pubspec の bootstrap 節のバージョンを各パッケージへ同期
melos run analyze                    # 全体を dart analyze
melos run test                       # Flutter + 純Dart 両方のテスト
melos run gen                        # build_runner を使うパッケージのコード生成
melos exec --category=features -- flutter test   # 層ごと(apps/features/core/ui/infra/foundation)
melos exec --scope=customer -- flutter test      # 特定パッケージだけ
cd apps\pms_app; flutter run -d windows          # アプリ起動
tools\init\test_admin_init.bat                   # テスト環境: アプリからログインできる管理者を用意する(本番は admin_init.bat。tools\init\README.md)
tools\init\test_user_init.bat                    # テスト環境: ダミーの担当者を PocketBase のユーザーにする(本番は user_init.bat -File users.csv)
cd tools\report_designer; flutter run -d windows   # 帳票作成アプリ(アーキテクチャの report_template の項)
cd tools/config_user_generator; dart run bin/config_user_generator.dart   # 裏設定の入口のハッシュを作る(下記)。設定ファイルの暗号化は tools/config_generator(--help)
dart run tools/doc_gen/bin/doc_gen.dart       # SRS・SDD(doc/ とライブラリの doc/)を更新する。ルートで実行。使われていないライブラリは一覧に出る(issue/202611.md#20261128_0001)
```

裏設定の入口(ログインページの特定のユーザーIDとパスワード)のハッシュは、`tools\config_user_generator` で上のコマンドを実行して作る(ユーザーIDとパスワードは標準入力。反復回数は引数で変えられる。例 `... config_user_generator.dart 200000`。`--help` で使い方)。出力の `{"entry": {...}}` を `apps\pms_app\assets\backstage.json` に貼り、アプリを再起動する。ID・パスワードをソース・アセットに書かない。詳細は [packages/features/backstage/README.md](packages/features/backstage/README.md)。

単一テスト: 対象パッケージ内で `flutter test test/xxx_test.dart`(純Dart パッケージは `dart test test/xxx_test.dart`、`--plain-name "名前"` で絞り込み)。

サーバーを使うテスト(`*_model`・`production_plan` など)は、一般ユーザーの資格情報が要る。渡さないと匿名で実行されて失敗する。`$env:PMS_TEST_USER='tanaka'; $env:PMS_TEST_PASSWORD='<パスワード>'; melos run test`(環境変数。接続先は `PMS_TEST_POCKETBASE_URL`。`flutter test --dart-define=PMS_TEST_USER=…` でも渡せる。資格情報はソース・Git に入れない)。サーバーに接続できないとき、`--exclude-tags server` で除外できる。詳細は [packages/infra/data_test_harness/CLAUDE.md](packages/infra/data_test_harness/CLAUDE.md)。

## アーキテクチャ

依存は上から下への一方向のみ:

`apps` → `features` → `core` → `ui` / `model_providers` / `infra` → `foundation`

- `apps/pms_app`: シェルアプリ。旧 mock_up を移設したもので、GoRouter を構築する。このプロジェクトの規則・指示は [apps/pms_app/CLAUDE.md](apps/pms_app/CLAUDE.md) を参照。
- `apps/entry_app`: 実績登録専用アプリ(Android・Windows)。`barcode_entry` だけを載せる。規則は [apps/entry_app/CLAUDE.md](apps/entry_app/CLAUDE.md)。
- `packages/features/`: 1機能=1パッケージ `xxx`(実装=画面・ルート・ハンドラ、`XxxModule implements FeatureModule`)。契約(遷移先・命令の型)は同じパッケージの `lib/xxx_api.dart`(契約だけのバレル)で公開し、実装の入口 `lib/xxx.dart` はアプリだけが読み込む。機能同士・アプリは `xxx_api.dart` の型だけを使い、`lib/src` や実装の入口は読み込まない。
- `packages/core/`: `baton_lib`(コマンドバス)、`feature_shared`(機能とアプリの仲介)、`settings_keeper`(ローカル設定の保存と復元)、`page_mediator_extension`(ページ用の拡張。データ取得・設定の保存・セッション確認の窓口)、`selection_result`(選択画面が返す選択の結果`Selection`。対象の種類・一意な id・表示名・追加の値。JSON の`encode`/`decode`でも受け渡せる)。
- `packages/ui/`: UI基盤。`entity_screens`(実体の定義から台帳・編集の画面を作る)、`app_shell`(タイトルバー・サイドバー・ハンバーガー・ログインユーザーの枠)、`loadux_lib`(読み込み中の円・バー。`theme_lib` の `LoadingTheme` で見た目を差し替える。各画面は `CircularProgressIndicator` を直接使わない)を含む。
- `packages/foundation/` の Markdown 系: `markdown_ast`(構文木・読み取り・WYSIWYG の文書の型)、`markdown_view`(テーマを使った閲覧)、`markdown_to_wysiwyg`・`wysiwyg_to_markdown`(相互変換)、`wysiwyg_editor`(編集の部品)、`markdown_stream`(ストリームの読み書き)、`markdown_pdf`(PDF)。画面(`manual`・`quality_document`)は組み合わせるだけにする(各パッケージの `CLAUDE.md`)。
- `packages/features/report`: 帳票の出力(MVVM の最初の機能。メニューは「帳票」、パスは `/report`。プレビュー・印刷プレビュー・印刷・**ダイレクト印刷**(プリンタは アプリの指定 > 帳票の共通部 > 既定)。大容量の明細はテキストのストリーム(JSON Lines)で受け取る。データの流し方は [packages/foundation/report_template/doc/contents/data_flow.md](packages/foundation/report_template/doc/contents/data_flow.md))。[packages/features/report/CLAUDE.md](packages/features/report/CLAUDE.md)。
- `packages/ui/report_print`: 帳票(PDF)の印刷・印刷プレビュー・ダイレクト印刷(`printing`)とプリンタの決め方。[packages/ui/report_print/CLAUDE.md](packages/ui/report_print/CLAUDE.md)。
- `packages/ui/report_view`: 帳票の画面表示(用紙・要素・バーコード。PDF と同じ計算)。[packages/ui/report_view/CLAUDE.md](packages/ui/report_view/CLAUDE.md)。
- `packages/ui/graph_provider`: グラフの部品(`fl_chart`。レーダー・バー+ライン・箱ひげ+ライン。表題・凡例つきの枠は高さ = 幅の 1/3。範囲 `GraphPeriod`(時・日・月・年。標準は月)。見た目は `GraphTheme`(`ThemeExtension`。`theme_lib` が全テーマに入れる)。ダッシュボードのグラフのコンテナ(範囲・種類の設定と保存)は、このライブラリを使う側で作る)。[packages/ui/graph_provider/CLAUDE.md](packages/ui/graph_provider/CLAUDE.md)。
- `packages/ui/screen_mvvm`: MVVM の基盤(`ViewModel`・`ScreenView`・`ScreenDesign`(テーマから)・`LabelScope`(固定ラベルの注入で多言語)・`ScreenFeature`)。画面と機能を分け、`pms_app_example` などへ機能を足すときの画面の作り方(アプリの枠への接続は `feature_shared` の `ScreenFeatureModule`)。[packages/ui/screen_mvvm/CLAUDE.md](packages/ui/screen_mvvm/CLAUDE.md)。
- `packages/foundation/report_template`: 帳票の定義(共通部・ヘッダー部・フッター部・データ部。用紙・要素・固定ラベル・表・バーコード)と PDF の出力。ページ番号は開始番号だけを受け付ける(純 Dart。フォントは `markdown_pdf` が同梱)。GUI は `packages/ui/report_designer`(デザイナーのライブラリ。アプリへ組み込める)と、それを起動する `tools/report_designer`(帳票作成アプリ。workspace の対象外)。[packages/foundation/report_template/CLAUDE.md](packages/foundation/report_template/CLAUDE.md)・[tools/report_designer/CLAUDE.md](tools/report_designer/CLAUDE.md)。固定ラベルの一覧 `LabelCatalog` は `localized_values`。
- `packages/model_providers/`: 機能ごとの GraphQL モデル(`xxx_model`)。下の「GraphQL モデル生成ルール」を参照。
- `packages/infra/`(pms_graphql, logger_provider, data_test_harness, pbapi), `packages/foundation/`(画面を持たない汎用部品)。

### baton_lib(コマンドバス)

機能パッケージ間・アプリ間のやりとりは文字列ではなく `Command<R>` オブジェクトで行う。画面遷移も `Destination<R> extends Command<R>` として同じ入口(`CommandBus.execute`)に通し、ログ・権限などの横断処理は Middleware で差し込む。アプリ側で `Destination` かどうかでナビゲーションとハンドラに振り分ける。詳細仕様・命名規則・ドキュメント配置ルールは [packages/core/baton_lib/CLAUDE.md](packages/core/baton_lib/CLAUDE.md) を参照(同パッケージで作業するときは必読。レポートは `doc/log`、使い方は `doc/contents`、指示は `issue/` に置く規則)。

### settings_keeper(設定の保存と復元)

テーマ・ウィンドウの位置など、ローカルに持つ設定を保存・復元する。設定の持ち主(`SettingsOriginator`)が自分の状態を `SettingsMemento` にして `SettingsKeeper` に預ける(Memento)。保存の手段は `SettingsStorage` で、標準の `FileSettingsStorage`(JSONファイル)と `InMemorySettingsStorage`(既定)から、アプリが `settingsStorageProvider` を上書きして選ぶ・独自実装に差し替える(Strategy)。保存・復元の失敗は例外にせず、`[settings_keeper]` 付きでログに残して `false` を返す。詳細は [packages/core/settings_keeper/CLAUDE.md](packages/core/settings_keeper/CLAUDE.md)、使い方は同パッケージの `doc/contents/usage.md` を参照。

### data_test_harness(テスト専用の道具)

アプリ・機能・foundation は GraphQL の接続先を持たない。取得元は `IDataRepository`(`data_strategist`)で受け、GraphQL の実装(`pms_graphql` の `GraphqlDataRepository`)はアプリが組み立てる。テストの接続先(検証用サーバー)と取得元の代役(`RecordingDataRepository`)は `packages/infra/data_test_harness` だけが持ち、使う側は必ず `dev_dependencies` に書く(`dependencies` に書くと検査テストが失敗する)。`data_strategist` と `query_builder` のテストは、循環を避けるためこのパッケージに依存せず、GraphQL に接続しない。詳細は [packages/infra/data_test_harness/CLAUDE.md](packages/infra/data_test_harness/CLAUDE.md) を参照。

## 認証

認証は PocketBase に切り替える。Keycloak を使う `pms_authenticator` は削除した(認証は PocketBase だけ)。導入までのログインは、仮のボタンで標準のユーザーに戻す。PocketBase のセッション確認は、認証の窓口(`page_mediator_extension` の `IPageSessionMediator`)の実装として `pms_app` の `PocketBasePageSession` が行う(`POCKETBASE_URL` を指定したときだけ。指定しないときはこれまでのまま)。ログイン前の画面は `auth_files`、ログインしていなければログインへ向けるのは `pms_app` の `authRedirect`。

PocketBase のクライアントは `packages/infra/pbapi`(公式 SDK の `pocketbase` を使う。新規登録・パスワード・ログイン/ログアウト・セッション確認・共有ファイル・個人ファイル)。トークンは秘密情報として扱い、保存先は `ITokenStore` で差し替える。アプリの既定は OS の安全な保管庫(`auth_files` の `SecureTokenStore`、`flutter_secure_storage`)で、ログインは次の起動でも続く。ログアウトは `auth_files` の `authFilesSignOut`(`app_core` の `signOutProvider` に差し込む)がセッションと保管庫を破棄する。共有ファイルの選択・保存は `file_picker`(`auth_files`)。接続先は `https`(ローカルのネットワークのみ `http` 可)。ログイン・登録・再設定の画面は `packages/features/auth_files`。詳細は [packages/infra/pbapi/CLAUDE.md](packages/infra/pbapi/CLAUDE.md) を参照。

### アカウント管理(管理者だけ)
新規申請(`activate`=アカウントの作成・`reject`)とパスワードを忘れた依頼(再設定コードの発行)の画面は「アカウント管理」(`auth_files` の `AdminSignupsPage`・`AdminResetsPage`。画面の名称に「承認」を使わない)。パスが `/auth/admin/…` の画面は管理者だけが開ける(`pms_app` の `isAdminOnlyPath`)。

### 作業者(担当者)の新規登録とログインの開始
作業者(`info_staff`)の新規登録は、アプリで管理者が行う。作業者が自分でユーザーを作ることはできない(本人が申請する方式は、管理者の承認のために別に残してある)。
1.  管理者が、アプリで作業者を登録する(DB の `info_staff`。GraphQL の登録。会社は必須)。返った担当者の ID が、PocketBase の `app_user_id` になる。
1.  管理者が、その担当者の ID を `app_user_id` にして、PocketBase のユーザーを作り、有効化コードを発行する(`pbapi` の `AdminService.createUser`。ユーザーID・氏名・任意のメール。`role=admin` を付けられるのは superuser だけ)。画面は `auth_files` の「ユーザーの作成」(`/auth/admin/users/new`。管理者だけ。作業者の台帳の行の操作「ユーザーを作成」から、担当者の ID と氏名を渡して開く)。応答のコード(12文字・1回限り・72時間)を、作業者へ渡す(メールあり・SMTP 有効ならサーバーが送る。`mailed=false` は手渡し)。
1.  作業者が、ログイン前の「コードを入力」の画面で、ユーザーID・コード・新しいパスワードを入れて有効化する(`AccountService.acceptCode`)。以後は、ユーザーIDとパスワードでログインする。コードを無くしたときは、管理者が同じ `app_user_id` でコードを発行し直す(前のコードは無効になる)。
1.  順番は「DB に作業者を登録 → PocketBase のユーザーを作る」で固定。DB の登録が失敗したら PocketBase は作らない。PocketBase の作成が失敗しても、DB の作業者は残る(同じ `app_user_id` で何度でも作り直せる)。
1.  つなぎは PocketBase 側の `app_user_id`(= DB の担当者の ID)だけ。DB の `info_staff` に PocketBase のユーザーの ID は持たない(列が無い)。
1.  ログイン後の GraphQL の JWT の `staff_id` は `app_user_id` から作るため、担当者の ID と食い違うと、DB の関数が担当者を見つけられず `OPR00` になる。更新者・担当者の履歴 ID は、その担当者の最新の履歴から引く。
1.  作業者の編集画面(`organization`)は、DB の担当者の登録・更新だけを行う。ユーザーの作成(コードの発行)は、別の操作として、登録のあとに画面から行う。

GraphQL(PostGraphile)には PocketBase が発行した短期の JWT(`SessionService.graphqlToken`、`GET /api/app/graphql-token`、既定15分)を `Authorization: Bearer` で送る。JWT はメモリ上(Riverpod のサービス)にだけ置き、暗号化・永続化はしない。JWT を用意できないとき(未ログイン・破棄)は通信せず、`pms_graphql` の `SessionUnavailableException` を投げる。結果の型は `SessionExpiredError`(期限切れ=401・不正=403・セッション無し=`missing`)、`PermissionDeniedError`(DB の権限なし。JWT なしの匿名を含む)、`NetworkError`(認証サーバーに接続できないだけ)。PocketBase → PostGraphile → 全モデルの検証は `packages/infra/jwt_verification_test`(テスト専用。実行方法と実施ログは同プロジェクトの `CLAUDE.md`・`doc/`)。JWT の鍵(`PB_GRAPHQL_JWT_SECRET`)を Git に入れない(`tools/docker/postgraphile/.env` は追跡されているため注意)。

## 文書の名称(サンプル)
「品質マニュアル」「品質手順書」などは、文書(`mstr_document`)の名称の**サンプル(例)**で、専用のメニュー・画面・コードは持たない。入口はマニュアル(文書がルート、コンテンツがページの木)で、文書の名称は利用者が決める。名称で分岐する処理を作らない。

## バーコードの体系

バーコードは、読み込むと**メニューに応じた画面まで導く**ための入口で、システムの核心。バーコードの文字列は **コード(メニューの種類を表す)+ シンボル(DB の対象を一意に表す `symbol`)** で構成する。読み込むと、バーコードのメニュー(`barcode_entry`)へ入り、シンボルで対象を検索し、コードのメニューの種類に応じた画面まで進める。

1.  作業指示書の N 工程目のバーコード: 該当する生産計画の N 工程目の実績を登録する画面へ進む。
1.  コンテナのバーコード: 払出・入庫を選ばせ、製品識別ラベルを読み込むことで、投入または取り出しができる。
1.  画面・流れはコードの形式を知らず、取得元(`IScanGateway`)がコードとシンボルを解釈する。コードの付け方(種類の一覧・桁・区切り)は、このプロジェクトのコード体系として [packages/features/barcode_entry/CLAUDE.md](packages/features/barcode_entry/CLAUDE.md) で定義する。

## メンテナンス情報サーバー

`tools/docker/maintenance`(nginx 1つ、FTP なし、既定ポート 18480)。アプリの `MAINTENANCE_URL` に `/health`(通常 200・メンテナンス中 503)を指定する。通知する情報ファイルは `/info/` を GET で読み、認証つき(Basic)の PUT/DELETE で書き換える。ID・パスワード・ポートは `.env` にまとめ、Git に入れない。詳細は [tools/docker/maintenance/README.md](tools/docker/maintenance/README.md)。

## 受注・発注まわりの仕様(キャンセル・停止・返品・精算・支給・所有)

DB(`tools/docker/postgresql/script`、スキーマ `tests`)の仕様。正は DDL(`06_cteate_test.sql`。ER ツール PERO のデータ `tools/database/ER/pms_test.pero` から出力する。棚ビジターの関数・所有者の関数とトリガー(旧 13)・MRP・操作の関数・チェック制約と索引(旧 12)・計画変更などのビューを含む)と、`issue/change_request.md`(定義書・設計の資料の対応と決定事項の全文)。初期化スクリプトの順は `05_init_test` → `06_cteate_test` → `07_dummy`(ダミーデータ。旧 10・11・14・15 とキャンセル・返品・精算・支給のマスタを 1 つにまとめた) → `09_grant_test`(変えない。08 は欠番)。ダミー以外(制約・索引・関数・トリガー・ビュー)は、PERO のデータに入れ、06 に出力する(`07_dummy` は 06 のあと、権限・オーナーの付け替えの 09 の前に流す)。関数の出力順は、PERO の関数の `dependsOnTableIds`(関数が使う表・ビューの ID。戻り値の表を含む)で決まり、空だと表より前に出力されて作成に失敗する。コメント(`@omit` など)は、関数の署名(`args`。引数の型)が空だと `関数名()` になり付かない(公開してはいけない補助関数が mutation として出る)。

### 設計の共通ルール
1.  状態・区分をコード値(smallint・文字列の定数)で持たない・判定しない。はい/いいえは boolean 列、利用者が増やせる分類はサロゲートキーのマスタにし、マスタにも boolean を持たせる。アプリ・ビューは boolean で判定する(マスタの `code` で分岐しない)。コード値の enum をモデルに作らない。
1.  「キャンセル」「停止」などの表示用の文字は、ビューで1か所だけ定義する(アプリごとに解釈を持たない)。
1.  記録(計画変更・支給・返品・精算)は追記のみ。取り扱いが変わったら1件追加し、元の行は書き換えない。
1.  trans からマスタを参照するときは、履歴ID+ID の組で `history_mstr_*` を参照する。
1.  棚ビジターの数量は、棚ビジターの行(+・−)と受払実績が持つ。中間テーブル(返品ビジター・支給ビジター)は数量を持たない。
1.  ビューには `symbol` 列を含める。

### キャンセル・停止・計画変更
1.  受注明細・発注明細のキャンセルは数量の累計 `cancel_quantity`(0 ≤ cancel_quantity ≤ quantity。一部も全部も同じ列)。数量を書き換えない・生産計画を削除しない。「全部キャンセル済み」は列に持たず、ビューの `cancel_closed` で判定する。
1.  停止は boolean `stop`(受注明細・発注明細・生産計画)。MRP は停止中の需要・生産計画を凍結する。延期は納期の変更として計画変更に残す。生産計画の打ち切りは `discontinue`(生産残 = 0。仕掛品は処置が必要)。完了まで続ける生産は受注明細のまま進め、途中の請求は受注明細精算(`trans_order_detail_settlement`。精算1件 = 請求書1行。値引きとは分ける)で持つ。
1.  変更・処置の履歴は計画変更記録(`trans_plan_change`)。種別の列は持たず、どの列に値が入っているかで分かる(数量・日付の新旧、`old_stop`/`new_stop`、処置の boolean `discontinue`/`release`/`hold`/`scrap`/`deliver`、保管先コンテナ、精算、理由、MRP 提案)。対象は受注明細・発注明細・生産計画・引当予約・棚ビジター・出荷オーダー明細のどれか1つ。起点と処置は `parent_trans_plan_change_id` でつなぐ。MRP が反映した計画変更は `reflected_trans_mrp_run_id` でつなぐ。
1.  キャンセル後の品物の処置: 在庫にする = `release`、押さえる = `hold` + コンテナ(`visiter_move(p_hold: true)`。仮止めなので MRP は使わない)、顧客へ引き渡す = `deliver` + 精算、廃棄 = `scrap`、材料に戻す = `release` + 材料品目で入庫し直す。押さえたままの品は未処置一覧に出し続ける。
1.  新しいマスタ: `mstr_change_reason`(`customer_cause`/`supplier_cause`/`quality_cause`)、`mstr_return_kind`(`receive`)、`mstr_settlement_kind`(`delivery`)。

### 返品
売買の取り消しだけを扱う(`trans_return`・`trans_return_detail`・`trans_return_visiter`)。顧客からの返品は `receive = true`(明細は受注明細・出荷明細実績。入庫の+の行をつなぐ)、仕入先・外注先への返品は `receive = false`(明細は発注明細・受入実績。`visiter_issue` の−の行をつなぐ)。代品あり(`replacement`)は受注残・発注残に戻す。支給材の返却・戻りは返品ではなく支給で扱う。

### 支給と所有
1.  顧客支給は0円発注ではなく支給(`trans_supply`・`trans_supply_detail`・`trans_supply_visiter`)で受ける。支給予定は受注のときに登録する(充てる資材計画を指定)。ロットがつながっていなければ「予定」。取り決めが変わったら、その受注明細を指定して再MRP する。顧客支給の品目は発注を提案せず、足りなければ MRP は要判断の `SUPPLY_REQUEST`(支給依頼)を出す(供給区分6 = 顧客の支給予定)。
1.  支給の値: `receive`(受け取り)、`counterpart_owns`(相手先の所有にする)、`company_owns`(自社の所有にする)。両方 true は不可。場面ごとの値は `issue/change_request.md` の 2-4。受け入れは仮止めで+の行を作り、検品後に解除する。支給品の異常は支給異常(`trans_complaint_supply`)に登録する。
1.  発注先への無償支給は自社の所有のまま(元の評価額)。有償支給は販売(支給明細1件 = 請求書1行。`paid_supply`・`paid_by_switch`・`paid_amount`)。外注発注明細の `material_supply`/`paid_supply` は発注時の条件で、実際の受け渡しと切り替えは支給に記録する。外注先専用のコンテナは作らず、ユーザーが選んだコンテナへ引当して移す。
1.  顧客支給で作った物は顧客の所有。返却不要(譲渡)なら `company_owns` の支給を付けて自社の所有にし、在庫として使える。製品が顧客の所有かどうかは受注明細の `customer_property` に明示する。
1.  有効な所有者は `trans_visiter_owner`(ロット1件につき1行。行なし/所有者 NULL = 自社)に切り出し、13 のトリガーだけが書く。アプリは書かない(PostGraphile では create/update/delete を `@omit` にする。読み取り専用のモデルにする)。決め方は上から順に、①直接つながる支給のうち所有を変える最新、②分割元の所有者、③作業実績で作ったロットは最上位の受注明細が `customer_property = true` ならその顧客、④自社。`customer_property` や受注の顧客を後から変えたら `visiter_owner_rebuild()`(管理者だけ)で決め直す。
1.  評価額: 顧客の所有物は評価しない、譲渡で自社の物になった材料は0円、購入品+支給品で作った品目は購入品+生産コスト(支給品は0円)、発注先へ無償で渡した材料は元の評価額、有償で渡した材料は発注先の物。
1.  `info_provision` 系のマスタは「会社が顧客へ何を提供するか」(ISO 9001 4項)で、支給とは関係ない。受注1件に明細は複数登録できる。

### ビュー(読み取りはビューの列で判定する)
| ビュー | 内容 |
|---|---|
| `v_order_detail_balance` | 受注明細の残(数量 − キャンセル + 代品ありの返品 − 出荷)、`open_quantity`(停止中は0)、`cancel_closed`、精算額の合計、`customer_property` |
| `v_purchase_detail_balance` | 発注明細の残、停止、`cancel_closed` |
| `v_plan_change_unreflected` | MRP に未反映の計画変更 |
| `v_supply_detail_balance` | 支給明細ごとの予定・つないだ数量・未受入(MRP の支給予定)・今の数量(発注先にある量)・`paid_supply`・`paid_by_switch`・`paid_amount` |
| `v_external_property` | 社外の所有物の一覧(顧客・発注先。ISO 9001 8.5.3) |
| `v_item_on_hand` | 社外の所有物を空き在庫に数えない |
| `v_mrp_visiter_item`・`v_visiter_item`・`v_visiter_origin_check`・`v_complaint_target` ほか | 品目の経路に支給ビジター・返品ビジターを追加。異常の対象に支給異常を追加 |

### MRP(`06_cteate_test.sql` の MRP の関数。旧 `08_mrp.sql`)
受注の需要は `v_order_detail_balance`、発注残は `v_purchase_detail_balance` を使う。全部キャンセルは需要なし、`stop = true` は凍結(従属需要も)。確定: 発注の取消は数量を書き換えず残りを `cancel_quantity` にし、生産の取消は着手済みを打ち切り・未着手を削除し、いずれも計画変更を記録(MRP 提案付き)して未反映の計画変更に `reflected_trans_mrp_run_id` を入れる。ペギングに `trans_mrp_pegging.trans_supply_detail_id` を持つ。補助関数は `mrp_root_order_detail`・`mrp_op_frozen`・`mrp_cancel_purchase_detail`(`@omit`)。 再MRP は、需要が減った未着手(作業実績なし)の生産計画の数量を減らす提案 `PRODUCTION_UPDATE`(既定で採用。確定で `trans_operations_plan.quantity` を更新し、計画変更に旧・新の数量を残す)を出し、下位の需要も減らした数量で展開する。着手済みは数量を変えない。未反映の計画変更のビュー `v_plan_change_unreflected` は、最上位の受注明細(`root_trans_order_detail_id`・`root_symbol`)を持ち、範囲つきの確定(`p_order_detail_ids`)は、その受注明細の下の発注明細・生産計画の変更も反映済みにする。再MRP で `p_order_detail_ids` が NULL のときは、すべての需要(意味は変えない)。MRP 画面の「未反映の変更を対象にする」が、このビューの受注明細を対象に足す。

### 権限
13 の関数のオーナーは `APP_OWNER_ID`。`visiter_owner_refresh` は一般ユーザー・管理者、`visiter_owner_rebuild` は管理者だけが実行できる。一般ユーザー(`APP_USER_ID`)は `SELECT, INSERT, UPDATE, DELETE`(05・09)で、登録・`visiter_move`・`mrp_run`・`mrp_execute` が使える。管理者は ALL。ただし `trans_visiter_owner` は一般ユーザー・管理者とも読み取りだけ(13 で REVOKE)。

### 未決・未作成
ビュー `v_plan_change`・`v_cancel_open_item`・`v_mrp_run`・`v_mrp_suggestion`、受注金額のビュー(`v_sales_record`)の精算額、`trans_visiter_owner` の `@omit`、押さえたロットの処置の関数と `shipping_order_detail_cancel`、操作をまとめる DB 関数、登録できる作業指示の判定のビュー(`v_work_plan_registrable`)は、DB に適用済み(PERO のデータから `06_cteate_test.sql`。下の「操作の DB 関数」)。原価計算のビュー(`v_item_unit_cost`・`v_visiter_valuation`・`v_item_valuation`)は DB に適用済みで、画面は `packages/features/cost`。

## 原価計算

DB のビュー(`06_cteate_test.sql`)が計算し、アプリ(`packages/features/cost`)は値をそのまま出す(Dart で原価・評価額を計算しない)。

1.  **標準原価**: `v_item_unit_cost`(購入品 = 優先順位が最も小さい仕入先の単価 + 生産コスト(工程ごとの原価の合計)+ 部品表の下位の部品)。在庫の評価額は `v_visiter_valuation`・`v_item_valuation`(社外の所有物は評価しない、譲渡で自社の物になった材料は 0 円。判定は boolean の列)。
1.  **実績の原価は、作業実績単位で計算する**。作業実績の原価 = 投入した材料の評価額の合計 + 工程の原価。作ったロットの原価は、その作業実績の原価(作ったロットが複数あるときは、数量で按分する。複数のロットに分ける運用は無いため、按分の規則は、その運用が出てから決める)。
1.  **投入した材料のたどり方**: 作業実績ビジター(`trans_work_record_visiter`。棚ビジターと作業実績のつなぎだけで、数量・向きの列は無い)に、2 種類の棚ビジターの行がつながる。**向きは棚ビジターの行の数量の符号で決まる**: `+` の行 = その作業で作ったロット(入庫。`visiter_receive` の `p_work_record_id`)、`−` の行 = 製造への材料の投入(払出。`visiter_issue` の `p_work_record_id`)。`−` の行の `parent_trans_visiter_id` が材料のロット。購入品・支給品の区別なく同じ形で、材料のロットの由来(受入実績ビジター・支給ビジター・所有者 `trans_visiter_owner`)で区別する。
1.  **支給品は 0 円**: 投入した材料のロットが、社外の所有物(`external_owned`)または譲渡で自社の物になった(`transferred`)ときは 0 円。購入品 + 支給品で作った品目は、購入品 + 工程の原価(支給品は 0 円)。
1.  **材料の対応の限界**: 1 つの作業実績が複数の材料を投入し、複数のロットを作るとき、どの材料のロットがどの作ったロットになったかの個別の対応は残らない(作業実績単位でしか分からない。トレースは作業実績をたどれば、投入した材料のすべてが分かる)。材料の対応を残したい場合は、作業実績を分けて登録する(例: 材料 A1 だけで B1、A2 だけで B2 を作るなら、作業実績を 2 つに分ける。納入が遅延して A1・A2 を別々に払い出すときは、払出の行が別々に残る)。

## 海外取引(通貨・為替)

生産管理に必要なのは、**通貨の違う金額を、集計で基準通貨に換算すること**だけ。決済・請求・差損益・締め日・支払条件は対象外(会計側)。DB の正は `06_cteate_test.sql`(PERO から出力)。

1.  **金額は相手先の通貨のまま保存する**。受注・発注の両方。取引の表には通貨の列を足さない。取引の通貨は、受注・発注が参照する利害関係者の履歴(履歴 ID + ID)の `mstr_currency_id` から引く(取引時の通貨が残る)。基準通貨への換算は**DB のビューだけ**で行う(画面・Dart で換算しない。丸めは基準通貨の `minor_unit` で四捨五入)。
1.  **通貨マスタ**(`mstr_currency`・`history_mstr_currency`): `code`(ISO 4217。有効な行で一意)・`names`(呼称)・`currency_symbol`・`minor_unit`(小数の桁数 0〜4)・`rate_auto`(自動取得の対象)。**基準通貨**は `info_app.mstr_currency_id`(NOT NULL)。レートが 1 件でもあれば基準通貨は変えられない(`CUR01`)。
1.  **利害関係者**(マスタと履歴の両方): `mstr_currency_id`(NOT NULL。DB の既定値では入れず、アプリが新規登録の初期値に基準通貨を入れる)・`acceptance_day`(検収日。1〜31。NULL は月末)。
1.  **為替レート**(`trans_exchange_rate`。追記のみ): `rate_date`(**適用開始日。年月日**)・`rate`(1 単位 = 基準通貨いくら、> 0)・`auto_fetched`・`source`。**適用終了日は持たない**(次のレートが出るまで続く。期間の重なり・抜けが起きず、列を加工せずに索引で引ける)。直すときは新しい行を足し(同じ日は、あとから登録した有効な行が使われる)、取り消しは `remove = true`。
1.  **どのレートで換算するか**: 出荷実績・受入実績の金額は、相手先の**検収日のレート**(`acceptance_date(検収日, 日付)` = その取引が属する検収日。検収日までは当月の検収日、後は翌月の検収日。NULL は月末。月の日数より大きいときは月末)で、「その日以前で適用開始日が最新のレート」(`currency_rate_at`)を使う。受注・発注の金額・外注の工程単価・標準原価は目安で、**最新のレート**で換算する(固定しない)。自社の工程の時間単価は自社の費用で、換算しない。
1.  **仮のレート**: その日の月に、その日以前の適用開始日のレートが 1 件も無く、前の月以前のレートで代用しているとき `provisional = true`(`currency_rate_provisional`)。レートが全く無いとき、換算額は NULL(標準原価は `rate_missing` = 購入品の単価を 0 で計算)。
1.  **ビュー**: `v_currency_rate_latest`(通貨ごとの最新のレート)・`v_shipping_record_amount`・`v_purchase_rec_amount`(検収日のレート)・`v_order_detail_amount`・`v_purchase_detail_amount`・`v_item_supplier_cost`(最新のレート)。列は、通貨(`mstr_currency_id`・`currency_code`・`currency_symbol`)・通貨のままの金額・`rate`・`provisional`・基準通貨の金額(`amount_base`・`cost_base`)。補助の関数(`currency_rate_at`・`currency_rate_provisional`・`acceptance_date`・`currency_to_base`・`currency_base_id`)は `@omit`。
1.  **画面**: 通貨・為替レートの台帳は `system`(管理者のユーザーメニュー「システムメニュー」。パス `/e/currency`・`/e/exchangerate`。開く権限はアクセス権に従い、管理者は常に可)。通貨の台帳は、基準通貨・最新のレート・レートの適用開始日を読み取り専用で出す。金額の項目(`FieldDefinition.money`)は、`currencyKey`(同じ行の通貨の記号の項目)があれば**行の通貨の記号**で出す(位置は設定の言語ごと)。受注明細・発注明細は、取引の通貨の記号(非表示)・基準通貨の金額(目安)・レートが仮か(真偽の列)を持つ。新規の利害関係者の通貨の初期値は、アプリが `entityNewDefaultsProvider`(`feature_shared`)で基準通貨を入れる(`system` の `baseCurrencyId`)。
1.  **為替レートの権限**: 為替レートの登録・変更・取り消しは、管理者(ロール `pms_admin`。アプリでは `role=admin`)だけ(DB のトリガー `trg_00_admin_only_exchange_rate` が `ADM01` で止める)。画面は、管理者でない人には閲覧だけ(編集の切り替えを出さない)。自動取得・確定も管理者だけ。
1.  **仮のレートの見せ方**: 仮のレート(`provisional`)は、全体ではなく**一部の行**の性質。仮の行の基準通貨の金額には「(仮)」を付け(`FieldDefinition.provisionalKey`)、台帳の合計は、表示している行に仮の行があれば「(一部仮)」を付ける。
1.  **確定(為替レートの確定日)**: 確定した期間の換算額が、あとからレートを足しても動かないように、確定日(`info_app.settings` の JSON の `exchange.lockedUntil`。`yyyy-MM-dd`)以前のレートは、登録・変更・取り消しできない(DB のトリガーが `CUR02` で止める。`rate_date <= 確定日`)。確定日は前へ戻せない(`CUR03`)・未来や不正な日付は不可(`CUR04`)。設定の変更は管理者だけ(`trg_00_admin_only_column`)。訂正は、確定日より後の適用開始日で新しい行を足す。画面は、為替レートの台帳の見出しに確定の状態(「確定済み: ○ まで」)と「確定する」(管理者だけ。日付を選び、確認してから保存)。確定済みの日付は、自動取得も登録しない(結果に出す)。確定日の読み出し・書き込みは `exchange_rate_locked_until()`(`@omit`)。
1.  **為替レートの自動取得**: 為替レートの台帳の「自動取得」ボタン(設定を開ける管理者だけ)。自動取得の対象(`rate_auto`)の通貨のレートを、取得元から取り、為替レートへ追記する(`auto_fetched = true`・`source` に出典。同じ通貨・同じ適用開始日があれば登録しない)。取得元は、アプリの設定(`info_app.settings` の JSON の `exchange`)に、優先順位つきで 2〜3 件まで持つ(標準は欧州中央銀行(ECB)の日次ファイル → Frankfurter(提供元 `ecb`)。日本銀行は Frankfurter の提供元 `boj`)。先の取得元が接続できない・その通貨が無いときは次へ進み、取れない通貨は失敗の一覧に出す(手入力で補う)。取得元は、通貨ごとに指定できる(`currencies`)。取得元の値は基準の通貨(ユーロ)の表で、アプリの基準通貨へは交差レートで換算し、`source` に換算した旨を残す。レートは情報提供用の概算で、決済・会計には使わない。調査は `packages/features/system/doc/log/20261127_0001.md`。
1.  **未実施**: レート登録の権限を管理者だけに固定するか。確定した月のレートを後から登録できないようにする仕組み(確定した出荷・受入の換算額が動くため)。品目仕入先(`itemsupplier`)の GraphQL 版の取得元(`v_item_supplier_cost`)。出荷実績・受入実績の金額の画面。

## 帳票(レポートマスタ)

画面(アクセスパス)ごとに、**標準のレポート 1 件と、使えるレポート(複数)**を持つ。種類は、リストレポート(台帳のような一覧)とレコードレポート(請求書のような 1 件。子を含む)で、**標準は画面と種類ごとに 1 件**。決定の経緯は `issue/202612.md#20261201_0002`・`issue/202612.md#20261201_0003`。

1.  **DB**(`mstr_report`。PERO → `06`): `info_access_path_id`(NOT NULL)が属する画面。`is_default`(標準)の既定は false。`is_record`(レコードレポートか。false はリストレポート。履歴・ビューにも持つ)。**標準は画面と種類(`is_record`)ごとに 1 件**(部分一意索引 `mstr_report_ix_default (info_access_path_id, is_record)`。削除済みを除く)。**コードは画面ごとに一意**(`mstr_report_ix_code_active`)。**標準の切り替えは DB 関数 `report_set_default`**(同じ画面・同じ種類の標準を外して付ける。1 回の呼び出し = 1 トランザクション。errcode `OPR00`・`OPR01` レポートが無い・`OPR03` 削除済み)。画面ごとの一覧は**ビュー `v_report_for_screen`**(`usecase_path`・`is_default`・`revision`・ファイルの ID・名前・種類・`has_file`。画面は、この列で判定する)。**登録・更新・削除は管理者だけ**(`trg_00_admin_only_report`。汎用の `trg_00_admin_only_table` を使う。`ADM01`)。読み取りは全員。
1.  **レポートの定義**: `report_template` の JSON を、`trans_file`(名前・種類 `application/json`。**実体は PocketBase**。ほかのファイルと同じ仕組み。`binary_data` は空文字)に置く。版は `mstr_report.revision` と履歴(`history_mstr_report`)。
1.  **他の画面からの利用**: `trans_inspection_report`(点検レポート実績)が `mstr_report` を参照する(構造は変えない)。選べるレポートは、点検の画面のアクセスパスのものだけ(ビューで絞る)。
1.  **アプリ**: `packages/features/report`(解決順: 利用者が選んだもの > DB の標準 > 同梱の標準。画面からは `reportDestinationFor`・データの提供元 `IReportDataProvider`)。**出力の記録**(どの版を、誰が、いつ出したか)は、今回は作らない(必要になったら追記のみの表を足す)。

## 受注・発注まわりの GraphQL モデルと画面の仕様(キャンセル・停止・返品・精算・支給・所有)

画面ごとの `.graphql`(`packages/model_providers`)と、画面(`packages/features`)を作るときの決定事項。DB の正は `06_cteate_test.sql`(MRP・棚ビジターの関数・操作の関数を含む)・`12`・`13` で、PostGraphile v4 が生成する型をそのまま使い、独自のスキーマプラグインは使わない。業務の決定事項は上の「受注・発注まわりの仕様」。

### 守るルール
| # | ルール | モデル・画面での意味 |
|---|---|---|
| R1 | 状態・区分をコード値で持たない・判定しない | Dart に状態の enum を作らない。マスタの `code` で分岐しない。判定は boolean 列とビューの列(`cancelClosed`・`openQuantity` など)で行う |
| R2 | 表示用の文字(「キャンセル」「停止」など)はビューで1か所だけ定義する | 画面で boolean から文字(文・意味)を組み立てない。`v_plan_change`(未作成)を使う。boolean は、列の名前(DB の列コメント)に、チェックボックス・シグナル・ステップ表記で 1 対 1 に出すのは可(どのアプリが出しても意図が変わらない)。複数の boolean をまとめた整数(ビットスイッチ)は持たない |
| R3 | 記録は追記のみ | 計画変更・支給・返品・精算の登録は **DB 関数だけ**(直接の create・update はしない)。画面に「編集」「削除」を出さない。取り消しは `remove = true` の更新(`~PageRemove`)だけ、または打ち消しの記録を1件追加 |
| R4 | マスタは履歴ID+IDの組で参照する | create の入力に `xxxHistoryId` と `xxxId` の両方を入れる(担当者も同じ) |
| R5 | 数量は棚ビジターだけが持つ | 中間テーブル(返品ビジター・支給ビジター)に数量の入力欄を作らない。数量は棚ビジターの行と関数(`visiterMove`・`visiterIssue`)で決まる |
| R6 | `symbol` はトリガーが採番する | create で送らない。一覧・検索・バーコードのキーに使う |
| R7 | 所有者(`trans_visiter_owner`)はトリガーだけが書く | 読み取り専用のモデル。create・update・delete の mutation を使わない(DB 側で `@omit` を付ける) |

### GraphQL の名前(PostGraphile v4)
| DB | GraphQL |
|---|---|
| テーブル `trans_plan_change` | 型 `TransPlanChange`、一覧 `allTransPlanChanges`、1件 `transPlanChangeByTransPlanChangeId` |
| 列 `cancel_quantity` | `cancelQuantity`(`numeric` は `BigFloat`(文字列)、`timestamp` は `Datetime`、`uuid` は `UUID`) |
| FK `trans_order_detail_id` | 親 `transOrderDetailByTransOrderDetailId`、子の一覧 `transPlanChangesByTransOrderDetailId` |
| 登録 | `createTransPlanChange(input: { transPlanChange: {...} })` |
| 更新 | `updateTransOrderDetailByTransOrderDetailId(input: { transOrderDetailId, transOrderDetailPatch: {...} })` |
| ビュー `v_order_detail_balance` | 型 `VOrderDetailBalance`、一覧 `allVOrderDetailBalances`。`COMMENT ON VIEW` の `@primaryKey`・`@foreignKey` で、明細から `vOrderDetailBalanceByTransOrderDetailId` のようにたどれる(タグは `COMMENT` で付ける。`postgraphile.tags.json5` は無い) |
| VOLATILE 関数 `visiter_move` | mutation `visiterMove(input: {...})`(STABLE の関数は query) |

### 型
既存の型の追加フィールド: `TransOrderDetail`(`cancelQuantity`・`stop`・`customerProperty`)、`TransPurchaseDetail`(`cancelQuantity`・`stop`)、`TransOperationsPlan`(`stop`・`discontinue`。打ち切りは戻さない)、`TransMrpPegging`(`transSupplyDetailId`)。検証は DB の CHECK と同じ(`0 ≤ cancelQuantity ≤ quantity`)ものを画面でも先に行う。

マスタ(判定用の boolean を持つ。`history_*` も同じ名前で生成される): `MstrChangeReason`(`customerCause`・`supplierCause`・`qualityCause`。`qualityCause` が true なら異常の登録を促す)、`MstrReturnKind`(`receive`。顧客からは true、仕入先・外注先へは false の区分だけを出す)、`MstrSettlementKind`(`delivery`。true の区分を選んだら品物の引き渡しも登録する)。

トランザクション(`!` は必須。共通列は省く):
| 型 | 主なフィールド |
|---|---|
| `TransPlanChange`(追記のみ。登録は DB 関数) | キー・起点(`parentTransPlanChangeId`・`changeAt`)、対象は**どれか1つだけ**(`transOrderDetailId`・`transPurchaseDetailId`・`transOperationsPlanId`・`transInventoryRequestId`・`transVisiterId`・`transShippingOrderDetailId`)、数量・日付(`oldQuantity`・`newQuantity`・`cancelQuantity`≥0・`oldDate`・`newDate`)、停止(`oldStop`・`newStop`)、処置の boolean(`discontinue`・`release`・`hold`・`scrap`・`deliver`)、`transContainerId`(**`hold` のとき必須**)、`transOrderDetailSettlementId`、理由(`changeReasonHistoryId`+`changeReasonId`・`reason`)、相手(`stakeholderHistoryId`+`stakeholderId`)、担当(`staffHistoryId!`+`staffId!`)。`transMrpSuggestionId`・`reflectedTransMrpRunId` は MRP の関数が入れる(画面は送らない) |
| `TransOrderDetailSettlement` | `transOrderDetailId!`、`settlementKindHistoryId!`+`settlementKindId!`、`settleAt`、`quantity`、`amount!`(請求書1行)、`transPlanChangeId`、`reason`、担当 |
| `TransReturn` / `TransReturnDetail` / `TransReturnVisiter` | 伝票(`code`・`returnKind…!`・`returnAt`・`stakeholder…!`・`transOrderId` または `transPurchaseId`・`transPlanChangeId`・`transComplaintId`・担当)、明細(`itemHistoryId!`+`itemId!`・`quantity!`>0・`replacement`(代品あり)、受注側(`transOrderDetailId`・`transShippingOrderDetailRecordId`)**または**発注側(`transPurchaseDetailId`・`transPurchaseRecId`)・`originTransVisiterId`)、ロットのつなぎ(`transVisiterId!`。数量なし) |
| `TransSupply` / `TransSupplyDetail` / `TransSupplyVisiter` | 伝票(`stakeholder…!`・`receive`・`counterpartOwns`・`companyOwns`(**両方 true は不可**)・`transOrderId` **または** `transPurchaseId`・`transPlanChangeId`・`transComplaintId`・担当)、明細(`itemHistoryId!`+`itemId!`・`quantity!`>0・`unitPrice`・`scheduledAt`・`transOrderDetailId` **または** `transPurchaseDetailId`・`transResourcePlanId`)、ロットのつなぎ |
| `TransComplaintSupply` | `transComplaintId!`、`transSupplyDetailId!`、`quantity`(既定 1)。create(取り消しは `remove`) |
| `TransVisiterOwner`(読み取りのみ) | `transVisiterId!`(一意)、`ownerStakeholderHistoryId`+`ownerStakeholderId`(**null = 自社**)、`transSupplyDetailId`(支給で決まった)、`transOrderDetailId`(受注明細の顧客所有で決まった)、`effectiveAt`。行が無いロットも自社 |

支給の3つの boolean の組み合わせ(画面は「場面」を選ばせ、値はこの表から入れる。「場面」は画面の選択肢にだけ使い、DB・Dart には持たない):
| 場面 | receive | counterpartOwns | companyOwns | 相手 | つなぐロット |
|---|---|---|---|---|---|
| 顧客から支給を受ける(予定・受入) | true | true | false | 受注 | 受け入れた+の行(仮止め) |
| 顧客へ返す | false | false | false | 受注 | `visiterIssue` の−の行 |
| 返却不要(譲渡) | false | false | true | 受注 | 今あるロット |
| 発注先へ無償で渡す | false | false | false | 発注 | 選んだコンテナへ移した+の行 |
| 発注先から戻る | true | false | false | 発注 | 自社の棚へ戻した+の行 |
| 発注先へ有償で渡す | false | true | false | 発注 | 移した+の行(明細に単価) |
| 無償 → 有償の切り替え | false | true | false | 発注 | 発注先にあるロット(`transComplaintId` を入れる) |

### ビュー・関数
| ビュー(一覧) | 主な列・使い方 |
|---|---|
| `VOrderDetailBalance` | `stop`・`customerProperty`・`quantity`・`cancelQuantity`・`shippedQuantity`・`returnedQuantity`・`replacementQuantity`・`remainingQuantity`(残)・`openQuantity`(停止中は 0)・`cancelClosed`・`settlementAmount`。**残を画面で計算しない** |
| `VPurchaseDetailBalance` | 発注明細の残・状態(`receivedQuantity`・`returnedQuantity`・`isOutsource` ほか) |
| `VPlanChangeUnreflected` | MRP に未反映の計画変更(`transOrderDetailId`・`transPurchaseDetailId`・`transOperationsPlanId`)。再MRP の対象を選ぶ |
| `VSupplyDetailBalance` | 支給明細ごとの予定・つないだ数量・`remainingQuantity`(未受入・未払出)・`currentQuantity`(今の数量)・`paidSupply`・`paidBySwitch`・`paidAmount` |
| `VExternalProperty` | 社外の所有物(顧客・発注先)の一覧。ISO 9001 8.5.3 |
| `VItemOnHand` | `externalQuantity`・`externalVisiterCount` を追加。**`availableQuantity` は社外の物を含まない** |
| `VWorkPlanRegistrable` | 作業指示ごとに `registrable`・`stopped`・`closed`(生産計画の連なりと最上位の受注明細の停止・打ち切り・全部キャンセルの判定) |

関数: `visiterMove`(移動・保管・隔離・仮止め)・`visiterIssue`(払出・廃棄・返す)・`visiterAdjust`(棚卸し)・`mrpRun`/`mrpExecute`(`pMode` は MRP の関数に渡すだけで、状態の判定には使わない)・`mrpCommit`/`mrpDiscard`・`visiterOwnerRebuild`(**管理者だけ**。受注明細の顧客所有・受注の顧客を後から変えたとき)。

### 操作の DB 関数(1回の呼び出し = 1トランザクション)
**PostGraphile v4 は、1つのドキュメントの複数の mutation を1つのトランザクションにしない**(実測: 1つ目が成功し、2つ目が CHECK 違反で失敗すると、1つ目は残り、応答は部分成功になる)。「本体の更新 + 計画変更の記録」をクライアントの複数の mutation で行わない。次の操作は DB 関数で行う(PERO のデータ・`06_cteate_test.sql`。DB に適用済み)。モデルは `kind: function` の `~PageCall`(`OrderDetailCancelPageCall` など。`sales_model`・`purchasing_model`・`production_plan_model`・`work_record_model`・`return_model`・`supply_model`)で呼ぶ。これらの操作を、表の直接の更新・登録(`~PageEdit`・`~PageCreate`)で行うモデルは作らない。
| 操作 | 関数(スキーマ `tests`) |
|---|---|
| 受注明細のキャンセル・停止・納期数量の変更 | `order_detail_cancel`・`order_detail_set_stop`・`order_detail_change` |
| 発注明細のキャンセル・停止・納期数量の変更 | `purchase_detail_cancel`・`purchase_detail_set_stop`・`purchase_detail_change` |
| 生産計画の停止・打ち切り | `operations_plan_set_stop`・`operations_plan_discontinue` |
| 引当予約の解除・保管 | `inventory_request_release`・`inventory_request_hold` |
| キャンセル後の品物の処置 | `lot_release`(在庫にする)・`lot_hold`(押さえる)・`lot_scrap`(廃棄)・`lot_deliver`(引き渡す) |
| 精算・返品・支給 | `order_detail_settle`・`return_register`・`supply_register`(明細は `jsonb` の配列) |
- 担当者は引数、省略時は JWT の `staff_id`。理由・相手先・精算区分は ID で渡し、履歴ID は関数が引く。戻り値は作った計画変更(または精算・伝票)。
- エラーは errcode で判定する: `OPR00` 担当者・マスタが無い、`OPR01` 対象が無い、`OPR02` 数量・引数が不正、`OPR03` 今の状態では実行できない(すでに停止・打ち切り・キャンセル済み、など)。ロットを動かす関数の `VIS05`(棚に場所が無い)は `p_location_id` で場所を渡す。
- 納期の変更は、MRP が見る期限(受注明細の完了期限 `deadline` → 受注の完了期限 → 受注明細の出荷納期 → 受注の出荷納期)を変える(`order_detail_change` の `p_new_deadline`)。出荷納期だけを変えても MRP には反映されない。
- 支給(`supply_register`)で在庫を動かすのは「渡す・返す場面」だけ。返却不要(譲渡)・無償 → 有償の切り替えは、既存のロットをつなぐだけで、在庫を動かさない。引当予約の保管は、予約を移動先のロットに付け替える。所有者はロット単位で変わるため、返却不要・切り替えでロットの一部だけをつなぐときは、関数が先に同じ棚の中でロットを分ける(ロットの数量が足りなければ `OPR02`)。「無償 → 有償の切り替え」は起因の異常(`transComplaintId`)で判定するため、この場面では異常の選択を必須にする。数量の変更は、キャンセル数量と出荷済み(発注は受入済み)の合計より小さくできない。全部キャンセル済みの明細は停止できない(受注・発注とも)。
- 関数の引数・戻り値は、PostGraphile が `pXxx`(引数)・戻り値の表の型にする。`jsonb` の引数(`pDetails`)は GraphQL の `JSON` で、**PostGraphile v4 は JSON の文字列として受け取る**(`pms_graphql` の `toJsonJson` が `jsonEncode` する。`build.yaml` の `scalars` に `JSON` を足す)。
- GraphQL のエラーには、DB の `errcode`(`OPR01` など)が含まれない(`extensions` が空)。エラーの文(RAISE の文)で見分けるか、PostGraphile の `--extended-errors errcode` を付ける(Docker の変更。`tools/docker/postgraphile/issue/20261114_0001.md`)。

### 操作ごとの手順(関数にまとめる内容)
| 操作 | 本体 | 計画変更 | 後続 |
|---|---|---|---|
| 受注・発注明細のキャンセル(一部・全部) | `cancelQuantity` を加算(`0 < q ≤ remainingQuantity`)。数量は書き換えない | `cancelQuantity = q`・理由・相手 | 再MRP(`pOrderDetailIds` = この明細)、生産計画の処置、品物の処置、精算 |
| 停止・再開(受注明細・発注明細・生産計画) | `stop` を反転 | `oldStop`・`newStop` | MRP は停止中を凍結する(受注明細を止めると下の生産計画・資材計画も凍結) |
| 納期・数量の変更 | 本体を変える | 新旧 | 再MRP |
| 生産計画の打ち切り | `discontinue = true`(戻さない) | `discontinue` | 仕掛品の処置。途中の請求は精算 |
| 完了まで続ける | 変えない | 記録しない | 受注明細に残す。差額は精算 |
| 引当予約の解除・保管 | 予約を取り消す/コンテナへ `visiterMove(pHold: true)` | `release` / `hold`+コンテナ | — |
| キャンセル後の品物 | 在庫にする(記録だけ)/押さえる(`visiterMove(pHold: true)`)/引き渡す(精算 → `visiterIssue`)/廃棄(`visiterIssue`)/材料に戻す(`visiterIssue` → 材料品目で入庫) | `release`/`hold`/`deliver`/`scrap`/`release` | 起点の計画変更があれば `parentTransPlanChangeId` |
| 精算 | `TransOrderDetailSettlement` を登録 | 起因があれば `transPlanChangeId` | 精算区分の `delivery = true` なら品物の引き渡しも。受注金額 = 数量 × 単価 + `settlementAmount` |
| 返品 | 顧客から: 入庫の+の行を作り `TransReturnVisiter` でつなぐ/仕入先へ: `visiterIssue` の−の行をつなぐ | — | 代品あり(`replacement`)は受注残・発注残に戻る。1つの明細に受注側と発注側を混ぜない |
| 顧客支給 | 支給予定(受注のとき)→ 受け入れ(仮止めの+の行)→ 検品(異常は `TransComplaint`+`TransComplaintSupply`、合格で仮止めを外す)→ 使う | — | 足りなければ MRP が `SUPPLY_REQUEST`。自社手配へ切り替えるなら、その品目の支給明細を `remove` して再MRP。取り決めの変更はその受注明細の再MRP |
| 発注先への支給 | 資材計画に引当 → コンテナへ `visiterMove` → 支給(明細に発注明細)とつなぐ。戻りは自社の棚へ。有償は `unitPrice`。無償 → 有償は支給を1件追加 | — | 発注先にある量は `VSupplyDetailBalance.currentQuantity` |
- 主キー(uuid)は、DB のトリガー(`trg_01_updatetimes_<表>`。全表)が INSERT のたびに採番し、クライアントが渡した値は無視される(実測: `createTransFile` に `transFileId` を渡しても別の値になる)。登録の応答で返った ID を使う。クライアントが ID を先に決めて他へ渡す設計(例: ファイルの ID を PocketBase の ID にする)はできない。FK は `DEFERRABLE INITIALLY DEFERRED`。
- 担当者は `staffId` と `staffHistoryId`(その担当者の最新の履歴)を、ログイン中の担当者から入れる(関数にまとめたあとは関数が引く)。

### 画面ごとの仕様
特に書いていない操作は、一般ユーザー・管理者の両方ができる。
| 画面 | 使うデータ | 内容 |
|---|---|---|
| 受注明細(既存) | `TransOrderDetail` + `VOrderDetailBalance` + `VPlanChangeUnreflected` | 列の追加: キャンセル数量・残・停止・キャンセル済み・顧客所有・精算額・MRP 未反映。入力の追加: 顧客所有(登録後に変えたら管理者に `visiterOwnerRebuild` を依頼する旨を表示)。操作: キャンセル・停止/再開・納期数量の変更・精算・支給予定・再MRP。条件: キャンセルは `remainingQuantity > 0`、再開は `stop = true`、停止は `stop = false` かつ `cancelClosed = false`。子の表示: 計画変更の履歴・精算・支給予定と受入状況 |
| 発注明細(既存) | `TransPurchaseDetail` + `VPurchaseDetailBalance` | 列の追加: キャンセル数量・受入・返品・残・停止・キャンセル済み・外注か。操作: キャンセル・停止/再開・納期の変更・仕入先への返品・外注なら支給。**発注数量を書き換えてキャンセルしない** |
| 生産計画(既存) | `TransOperationsPlan` | 列の追加: 停止・打ち切り。操作: 停止/再開・打ち切り(確認ダイアログ。戻せない)・打ち切り後に仕掛品の処置へ。停止・打ち切りの計画は工程負荷に積まれない |
| 引当予約(既存) | `TransInventoryRequest` | 操作に「解除」「保管(コンテナを選ぶ)」を追加 |
| キャンセル後の品物の処置(新規) | 対象の受注明細・生産計画にひもづく棚ビジターと所有者 | 在庫にする・押さえる・引き渡す・廃棄・材料に戻す。入口は受注のキャンセル・生産の打ち切りのあと、または未処置一覧 |
| 計画変更の履歴(新規) | `TransPlanChange`(`parentTransPlanChangeId` でツリー)・`VPlanChangeUnreflected` | 表示の文字は `v_plan_change` ができるまで、列の値をそのまま並べる(文字を画面で組み立てない)。絞り込み: 対象・期間・MRP 未反映のみ。未反映の受注明細を選んで再MRP |
| 返品(新規) | 伝票・明細・ロット | 返品区分(`receive`)で、受注側か発注側かの入力欄を切り替える |
| 支給(新規) | `VSupplyDetailBalance` | 一覧: 相手先・受注/発注・品目・予定・未受入・今の数量・有償・切り替え・請求額。登録: 「場面」(7つ)を選ぶと boolean と相手が決まる(「無償 → 有償の切り替え」は起因の異常の選択を必須にする。異常を渡したときだけ、切り替えと判定される)。受け入れ(仮止め)→ 検品 → 解除。有償の請求は `paidAmount` を請求書1行に |
| 支給の検品(新規) | `TransComplaintSupply` | 既存の受入検品と同じ形。異常のあるロットは仮止めのまま |
| 社外の所有物(新規) | `VExternalProperty` | 所有者(顧客・発注先)ごとに、品目・棚・場所・数量・仮止め・未完了の異常の件数 |
| 在庫(既存) | `VItemOnHand`・`TransVisiterOwner` | 社外の数量を別の列で出す。ロットの一覧に所有者(無ければ自社)を出す |
| MRP の結果(既存) | `TransMrpSuggestion`・`TransMrpPegging` | `SUPPLY_REQUEST` は要判断。「顧客に支給を依頼」と表示し、発注・生産には変換しない。操作は「支給予定を登録する」または「自社手配に切り替える(支給明細を取り消して再MRP)」。供給が支給予定のペギングは `transSupplyDetailId` を表示。確定後、発注の取消はキャンセル数量、着手済みの生産の取消は打ち切りになり、計画変更が自動で記録される |
| バーコード実績登録(`barcode_entry`) | `ScanWorkPlanPage`・`ScanPurchaseDetailPage` | 停止中・打ち切り・全部キャンセルの作業指示・発注明細に、実績を登録させない(判定は boolean)。受け入れる数量は `quantity − cancelQuantity − 受入済み`。作業指示の判定は `VWorkPlanRegistrable`(`registrable`・`stopped`・`closed`。親の生産計画をたどった最上位の受注明細まで見る)の列で行い、画面側で判定を持たない |

### モデル・クエリの作り方
1. `.graphql` は画面ごとに必要なものだけを書き、`model_providers` の画面単位のパッケージで生成する。
1. 残・キャンセル済み・停止中の表示は、ビューの列をそのまま使う。Dart で残を計算しない。
1. 状態の enum を作らない。boolean をそのまま持ち、表示の文字はビューから取る。
1. 「場面」(支給の7つ、品物の処置の5つ)は登録画面の選択肢だけに使い、送るのは boolean。
1. 追記のみの表(計画変更・精算・返品・支給)への登録・更新は、DB 関数(`~PageCall`)で行う。表の直接の create・update のモデルは作らない。取り消し(`remove`)だけは、`kind: edit` で `remarks` だけを持つ定義が生成する `~PageRemove` を使う。
1. `TransVisiterOwner` は query だけ。
1. 1つの操作で複数の表に登録するものは、DB 関数にする(上の「操作の DB 関数」)。
1. 一覧(`flgtable_lib`)は、ビューの列(フラット)を主に使い、ネストは親の名称程度にする。

### 受け入れ基準
1. 状態・区分をコード値で判定していない(Dart の enum・`code` での分岐が無い)。
1. 残・キャンセル済み・停止中の判定に、ビューの列を使っている。
1. 計画変更・精算・返品・支給に、編集・物理削除の操作が無い。
1. `TransVisiterOwner` を書き込む mutation が無い。一般ユーザーで create が権限エラーになる。
1. 一般ユーザーで、キャンセル・停止・支給・返品・再MRP の操作ができる。
1. 顧客支給を 0円発注で扱う処理が無い。
1. 組立品で、支給明細のある部品だけが支給依頼になり、ほかの部品は通常の生産・発注の提案になる。

## 登録・更新の方式(関数とミューテーション)

1.  共通のもの(呼称・文章・ラベルなど、複数の表にまたがる部品)の DB 関数(`shared_appellation_save`・`shared_text_save`・`trans_label_save`・`trans_text_save`。`06_cteate_test.sql`。DB に適用済み)は、言語別の値(言語コード → 値 の JSON)を、渡した言語の値だけ入れ替える(他の言語は残る)。空文字(または JSON の null)で値が空になる(行は残る)。名称には、いずれかの言語に空でない値が必要(`APL02`)。errcode は `APL00` 担当者・言語が無い / `APL01` 対象が無い / `APL03` JSON の型が違う。内部の補助(`apl_*`)は `@omit`(GraphQL に出ない)。言語コードは大文字小文字を区別しない(`shared_language_code` の一意は `lower(code)`。`06_cteate_test.sql`)。モデルの YAML では、機能ごとに別名で `kind: function` を足す(トップノードの名前は全パッケージで一意のため、`UnitAppellationSavePageCall` のように機能名を付ける)。
1.  マスタ・Info・trans は、極力ミューテーション(PostGraphile の自動 CRUD の create・update)で対応する。マスタごと・テーブルごとの保存関数は作らない。呼称・文章・ラベルを持つ列は、共通関数で作り、返った ID を本体の create の列(`names`・`details` など)に渡す。更新は、渡した列だけが変わる(null で消える)。削除は `remove = true`。
1.  複数の表にまたがり影響が大きいもの(MRP・棚移動・キャンセル・停止・支給・返品・精算など、trans で同時実行と金額に関わるもの)は、DB 関数にする(上の「操作の DB 関数」)。
1.  理由: Info・マスタは、同時に変更される可能性が低く、影響が限定的。trans は、棚移動が同時に起こる可能性が高く、MRP でも参照・変更され、変更されると金銭に直結する。関数が増えすぎると、DB の保守性が下がる。関数を足す前に、ミューテーションで足りるかを確認する。
1.  コードの重複は、DB の部分一意索引(`remove = false` の行だけ。`<表>_ix_code_active`。`06_cteate_test.sql`。DB に適用済み。利害関係者・力量・資格・場所・作業者・事業所・部署)で止める。重複のエラー(`23505`)は、索引の名前で、画面の検証エラーに変換する。体系(ツリー)の循環(自分自身・子孫を親にする)は、クライアントで保存・親の付け替えの前に検査する(`entity_screens` の `TreeCycleGuard`。DB の体系の閉包 `hrchy_xxx`(祖先と子孫のすべての組)を引く。`isAncestorOf(自分, 新しい親)` が真なら、親の項目の `parentCycle`)。DB のトリガー `trg_00_tree_cycle`(体系の7表 `*_tree` の INSERT・UPDATE の前。errcode `TRE01`、文は「体系の循環」)は最後の砦で、すり抜けたときも同じ検証エラーにする(`TreeCycleGuard.isTriggerMessage`)。
1.  共通関数とミューテーションは別のトランザクション。本体の登録が失敗すると、呼称・文章が参照されない行(孤児)として残る(マスタ・Info は許容する)。同じ値の更新は、履歴のトリガーが握りつぶし、応答の行が null になる(エラーではない)ため、更新後に読み直す。
1.  更新者(`update_user_id`・`update_user_history_id`)は、ログイン中のユーザーの ID を保持している状態(認証のセッション。`pbapi` の `SessionService.current.appUserId` = アプリの DB の担当者の ID)から貰う。履歴の ID は、その担当者の最新の履歴を、`organization_model` の生成モデル(`StaffHistoryLatestPage`。`organization` 機能の `staffHistoryLookup` が包む)で引く。アプリの `currentUserHolderProvider`(`CurrentUserHolder`。言語コードは `localeProvider` から呼ぶたびに取り直す)を、`auditUserProvider` が取得元の `auditUser` の形にして渡す(`pms_graphql` の `AuditUserResolver` は、テストの道具(`data_test_harness`)だけが使う)。ミューテーションの Edit・Remove に更新者を含めるには、YAML の定義に `withUpdater: true` を付ける(生成器。既定では監査列を含めない)。DB のトリガーで埋める方式は採らない。 ログイン中のユーザーの状態は `packages/core/current_user`(`CurrentUserHolder`。認証側は `IUserIdentitySource`、データ側は履歴の ID を引く関数。アプリが `pbapi`・GraphQL をつなぐ。権限は保持しない)。
1.  詳細(マスタごとの本体の列、取得元の取り込み手順、DB への依頼)は `tools/docker/postgresql/issue/20261115_0001.md`。

## DB への適用(DDL)

DB の定義を変える DDL(`tools/docker/postgresql/test/YYYYMMDD_NNNN_xxx_ddl.sql` と、SQL のテスト `_test.sql`)を DB へ適用するときは、次の 3 つを必ず一緒に行う。DDL だけを流して終わらせない。**PERO に適用できない形式の DDL は作らない**(PERO のデータから `06_cteate_test.sql` を作り直したとき、同じ DB が再現できなくなるため。表・列・制約・索引・関数・トリガー・ビューのいずれも、PERO に入れられる形で書く)。

1.  **PERO へ適用する**: 同じ内容を ER ツールのデータ `tools/database/ER/pms_test.pero` に入れ、`tools/docker/postgresql/script/06_cteate_test.sql` へ出力する(ER ツールが使えないときは、PERO の JSON へ文字列の挿入で入れ、06 へは同じ本文を同じ位置に入れる。JSON を読み直して書き出さない。書式が変わる)。関数は `dependsOnTableIds`(使う表・ビューの ID。戻り値の表を含む。空だと表より前に出力されて作成に失敗する)・`args`(署名。空だとコメントが付かない)・`comment` を入れ、新しい ID は `nextId` から採り、`nextId` を進める。ビューの本文(`viewType: sql`)は `SELECT` から始め、列のコメントは `postQuery` に書く。
1.  **PERO のデータが適切かを調べる**(結果は `doc/log` に残す): ①PERO の関数の本文・コメントが、DDL と 06 の本文と一致する(空白を除いて比べる)。②列の型・精度・NULL 可・既定値が PERO・DDL・06 で同じ。③ID が重複せず、`nextId` が最大の ID より大きい。④関数の `dependsOnTableIds` が空でなく、使うビュー・表を含む。⑤**空のクラスタ**(別のポートで `initdb`。ロールはクラスタ全体のものなので、同じクラスタに別の DB を作らない)に `script` の SQL(01 → 09。CI の `server-tests.yml` と同じ環境変数)を流して作った DB と、DDL を当てた DB を、`tools/docker/postgresql/schema_fingerprint.sql` の出力の diff で比べ、差が無い(権限の差は、DDL を当てた側が 09 を流していないだけ。下の 3)。ビューの本文の md5 は、PostgreSQL の出力の違い(列の別名 `AS text` など)だけで変わることがあるため、差が出たら本文を見て判断する。
1.  **ほかの環境(検証用・本番)へ**: DDL を番号順に流し、最後に `09_grant_test.sql` を流す(冪等。新しいオブジェクトの所有者を `APP_OWNER_ID` へ付け替え、一般ユーザー・管理者へ権限を付ける。DDL は実行したユーザーが所有者になり、権限が付かないため、09 を流さないと一般ユーザーがビューを読めない)。流したあと、PostGraphile を再起動し(新しい関数・ビューを出すため)、`melos run gql:schema` → `melos run gql` で画面用スキーマを更新して差分をコミットする(CI の「コミット済みの .graphql・スキーマとのずれ」で止まる)。接続先の資格情報はソース・Git・ログに書かない。

## 文書の公開・承認スタンプ・アプリの設定

文書(`mstr_document`)の公開の判定・承認の登録・承認スタンプ・PDF の設定の決定事項。経緯は `issue/202611.md#20261121_0001`。DB の正は `06_cteate_test.sql`。

1.  **公開の判定は DB のビュー `v_document_publication`(1 行 = 文書)で 1 か所だけ**: 承認の段(承認前 `trans_preapproval`)が 0 件(承認不要のパターン)、またはすべての段に承認適用(`trans_approved.approved = true`。最新の 1 件)があれば `published`。そうでなければ `pending`(承認待ち)。画面・PDF・アプリごとに判定しない。文書の承認パターン(`trans_approval_pattern_id`)は NOT NULL のまま。
1.  **閲覧の範囲**: `readable`(公開済み、または承認の段(部署・役職)に当てはまる担当者、または管理者)。非公開でも該当者・管理者は読め、「承認待ち」を表示する。中身は閲覧用のビュー `v_document_content`(読めないとき `contents`・`trans_file_id` が NULL)から読む。基の表 `mstr_document_content` は直接読める(行の権限(RLS)は次の段階の判断)。管理者の判定は DB のロール名 `pms_admin` の固定。
1.  **承認の登録は DB 関数 `document_approve`**(追記のみ・1 回の呼び出し = 1 トランザクション)。承認の段に当てはまる担当者だけ。errcode: `OPR01` 承認前が無い / `OPR02` 引数 / `OPR03` 承認できない・すでに承認済み。承認の順序(段の順位順)は強制しない。モデルは `document_approval_model`(`DocumentApprovePageCall`)。
1.  **承認スタンプ**: 承認した日時・人を、画面と PDF の両方に、ルートの文書だけスタンプ形式で出す(「承認 / Approval」・「承認待ち / Pending」・「却下 / Rejected」。文字はビュー `v_document_approval_stamp` の `stamp_label_ja/en`)。段ごとに並べる(設定で最終承認のみに切り替え可)。子ページは隅に小さく「承認済み」。版が変わったら承認をやり直す(新しい `trans_approval_pattern`。記録は追記のみ)。
1.  **設定**: 標準は `info_app.settings`(jsonb。列の既定値に標準値)。`{ "version": 1, "stamp": {位置・すかし・形・色・表示項目・書式}, "pdf": {用紙・テーマ(変数 `$名前`)・ヘッダ・フッタ(固定の文字 + `{変数}`)・custom} }`。承認パターンごとの上書きは `mstr_approval_pattern.stamp_style`(NULL は標準)。読み取りは一般ユーザー、書き込みは管理者だけ(画面と、DB のトリガー `trg_00_admin_only_column`: ロール `pms_user` のメンバーで `pms_admin` でない人が `info_app.settings`・`mstr_approval_pattern.stamp_style` を変えると errcode `ADM01` で止める)。スタンプの重ね方 `stamp.layer`(既定 `background` = 透かし(本文の後ろ)。`foreground` = 本文の前)・位置(既定は右上・10mm)も JSON で変えられる。接続先・ログイン入口・秘密情報は DB に置けない(接続前に要る。裏設定 `backstage`)。優先順位: 裏設定の既定 < DB < 端末のローカル設定(表示の好みだけ)。部品は `packages/foundation/approval_stamp`(純 Dart。[CLAUDE.md](packages/foundation/approval_stamp/CLAUDE.md))。
1.  **PDF の出力**はクライアントで生成する(サーバーに置かない)。日本語フォントは OFL のものを同梱する。承認スタンプの描画・設定の画面・`manual` の PDF(`markdown_pdf`)は実装済み(`quality_document` への組み込みは未実施。`issue/20261123_0001.md`)。
1.  **登録が申請**: `info_app` の対象ごとの承認パターンの列(`document_approval_pattern_id`・`order_approval_pattern_id`・`purchase_…`・`unrecognized_…`・`shipping_order_…`・`complaint_…`・`disposal_…`・`recurrence_prevention_…`。`mstr_approval_pattern` への外部キー、NULL 可。列のコメントが画面の表示名)に承認パターンがあるとき、その対象のテーブルの登録(BEFORE INSERT のトリガー。関数 `trg_05_approval_request`(引数 = そのテーブルの承認実行パターンの列、`info_app` の列名)。トリガー名は `trg_01_approval_request_<表>` = 履歴のトリガー(`trg_02_history_`)より先に承認パターンを入れるため)が承認の実行(承認実行パターン + 段ごとの承認前。`approval_start`)を始め、最初の段の該当者へ通知する。列が NULL・承認パターンが削除済みは承認不要。承認パターンは外部キーで守られ(使用中のパターンは削除できない)、`info_app.settings` の JSON には持たない。承認を持たせるテーブルが増えたら、そのテーブルの承認実行パターンの列とトリガーに加えて、`info_app` に列を足す(`history_info_app` と履歴のトリガーも)。対象の表の列 `trans_approval_pattern_id`(受注・発注・非計上・出荷オーダー。NULL 可)・`approvals`(異常・処置・再発防止)・文書(NOT NULL のため、`document_approval_pattern_id` が無いと登録できない = 承認不要でも、段が 0 件のパターンを設定する。標準は `07_dummy.sql` の 7)。申請者は対象の登録者(更新者)、申請日は対象の登録の日時。標準の承認パターンの設定は、アプリの会社情報の「承認」で行う(画面のアクセス権で守る。DB のトリガーで管理者に限らない)。
1.  **段の順序・通知・一括承認**: 承認は、順位(`mstr_approval.priority`)が小さい段がすべて承認済みのときだけできる(同じ順位は並行。`document_approve` が止める。`OPR03`)。この順位の段がすべて承認されると、次の順位の段の該当者へ通知(`trans_announcement`。通知区分 `approval`・対象は `trans_preapproval_id`)。複数の承認は `approval_approve_many`(1 回の呼び出し。行ごとの成否)。承認待ちの一覧は `v_approval_pending`(`approver`・`actionable`。区分は boolean `is_*`)。承認一覧の画面は `packages/features/approval`(承認の前にパスワードを再入力 = `pbapi` の `SessionService.verifyPassword`)。
1.  履歴の表を持つ表に列を足すときは、履歴のトリガー(`trg_02_history_<表>`)の 3 か所(比較・INSERT の列・VALUES)を直す。PERO のビュー(`viewType: sql`)の本文は `SELECT` から始める(`CREATE VIEW … AS` は PERO が付ける)。列のコメントはビューの `postQuery` に書く。

## バージョン管理

依存・SDK バージョンはルート [pubspec.yaml](pubspec.yaml) の `melos > command > bootstrap` で集中管理する。上げるときはここだけ直して `melos bootstrap`(各パッケージの該当行は "Managed by Melos" コメント付きで上書きされる)。

##　規則
1.  ディリクトリ/ファイル
    1.  生成結果のレポートは`doc/log`ディリクトリにファイル名`年月日_4桁ゼロ埋の番号.md`として保存する。
        1.  同じ年月日、同じ番号に対する追加変更は`年月日_4桁ゼロ埋の番号_add_1からの連番.md`として保存する。
    2.  生成したライブラリに関する使い方やヘルプなどの使用にかかわるレポートは`doc/contens`の保存する。
    3.  最終的にこの`CLAUDE.md`へ統合される追加、変更の指示は`issue`ディリクトリに`年月日_4桁ゼロ埋の番号.md`として保存する。
        1.  つまり`生成結果のレポート`と連動する。
        2.  `CLAUDE.md`への統合も指示に含める。統合時、削除指示が無い限り`issue`ディリクトリ`doc/log`ディリクトリの中を削除しない。`CLAUDE.md`には変更や追加、削除であることについて記録しない(生成時に`issue`ディリクトリ`doc/log`ディリクトリを参照するため)。
2.  命名規則
    1.  ファイル名、クラス名など名前付けのルールはFlutterの規則、慣例に従う。
    2.  クラス名はデザインパターンがわかる、または意味が通る英語の名詞とする。ただし、`はい/いいえ`のような`isXxxx`などの`is/as/has`の慣例を優先する。
        1.  `Command`などデザインパターンのみの名前だと誤解や衝突を招くため、機能、動きの名詞化したものと組み合わせる。
    3.  プリフィクスにライブラリ名をつけない(BatonLibXXのような)。
3.  バレルファイルを使用する
    1.  バレルファイルにまとめ、このライブラリを使用する側は1行を読み込むだけで解決できるようにする。ただし、相互に関連が無い独立した機能の場合はバレルファイルを分けて、仕様側が機能に応じて選択できるようにする(例えば、ファイル参照機能と計算機能があり、計算機能がファイル参照を行わない場合は別々にする)。ただし、ユーザーの使用体験を優先する。ライブラリ全体の機能が少ない(10以下)ときにインポートするファイルを分ける必要はない。
4.  インスタンスのJSON化
    1.  生成するこのライブラリのインターフェイス、クラスのインスタンスをJSONにコンバートできる。ただし、エラー追跡のためであり、現時点で機能を復元する目的では使用しない。
5.  ログを残す
    1.  ライブラリは実行したときのログを残す。ただし、このライブラリ側のエラーログだけを残し、実行側のアプリケーションがどの実行でエラーが発生したか調査するとき、機能毎のライブラリ側なのかを切り分け可能にするために、適切に選別する。
    2.  ロガーはRiverpodから提供され、アプリケーション全体をとおして同じ仕様のログ出力を行う。
6.  GOFデザインパターン
    1.  クラス名やファイル名にデザインパターンを含めない場合は、コメントに該当するパターン名を追加する。
    2.  必ずしもデザインパターンに割り当てる必要はない。
## GraphQL モデル生成ルール

### 方針
- GraphQL のモデルは画面(機能)単位で生成する。全画面のモデルを1つのライブラリで生成しない(旧 graphql_provider は廃止済み)。
- モデルパッケージは `packages/model_providers/<機能>_model/` に置く。`packages/features/` は画面機能であり、モデルは置かない。
- 機能パッケージは、自分に対応するモデルパッケージだけに依存する。
- 機能をまたいで受け渡すのは ID や基本型だけにする。生成された型(列挙型・入力型を含む)を機能の外に出さない。
- スカラーの変換処理と GraphQL クライアントは `packages/infra/pms_graphql` を使う。スキーマ本体は共有しない。
- PostGraphile 側はカスタマイズしない。スキーマの縮小はクライアント側の抜き出しツールで行う。
- モデル生成は graphql_codegen を使う。ジェネレーター本体は自作しない。

### 生成の流れ
1. `gql/*.yaml` を編集する(人が書くのはここだけ)
2. `melos run gql` を実行する
   - ① gql:yaml  … YAML → `lib/src/graphql/*.graphql`
   - ② gql:prune … 本家スキーマ(`.schema/schema.graphql`)から画面用 `lib/src/graphql/schema.graphql` を抜き出す。同時に検証も行う
   - ③ gql:build … build_runner でモデルを生成する
- DB を変更したときは、先に `melos run gql:schema` で本家スキーマを更新してから `melos run gql` を実行する。② で失敗した機能、または schema.graphql に差分が出た機能が影響範囲となる。

### 禁止事項
- `.schema/schema.graphql`(本家、10MB超)を Git に入れない。
- 画面用の `schema.graphql` を手で編集しない(必ず抜き出しツールで再生成する)。
- `*.graphql.dart` を手で編集しない。
- 新しく一括生成用のモデルライブラリを作らない。
7.  テスト
    1.  通常のテストに加えて、ローディングや実際の挙動を含めてテストを行う。
        1.  挙動や見た目のテストはユーザーが行うため、Claudeは通常のテストのみを行う。
        2.  サーバーに接続できない場合を除き、文章で指定が困難なもの、コード上で指し示すには時間がかかるもの、など指示があったものは、画面を立ち上げてその状態をスクリーンショットで評価し、対策を提案する。
        3.  画面の評価の観点: ① 指定した状態があるとき、そのとおりになっているか(レイアウト・サイズなど)。② 表示項目に過不足がないか。③ ローディングのアニメ・ダイアログが適切に表示されているか(適切 = 見切れていない・止まらないアニメ・他の画面と同等)。
8.  実装中のライブラリの異常調査
    1.  使用するライブラリに問題がある場合は、その評価と改修も行う。
        1.  そのライブラリのプロジェクトの`doc/log`に問題と対応を記録する。
        2.  テスト通過後に、そのライブラリのプロジェクトの`issue`が対応し完了したことを識別するため、ファイル名に`D_`のプリフィックスをつける。過去の`issue`が古く後に上書きされたもの、このアプリのテストで通過したため完了とみてよいものも対象に含める。未対応があるが一部実施済みの場合は`C_`(Continue)をつける。
        3.  判断が必要なもの、提案があるものは、そのライブラリのプロジェクトの`issue/`に判断・提案の内容を記録する。
        4.  必要だと思われたライブラリ・機能が不要だった場合は、削除の対象として、そのライブラリのプロジェクトの`issue/`に記録する。
9.  GraphQLへアクセスする前の確認(このプロジェクトすべてに適用する)
    1.  メンテナンスサーバーの情報にアクセスし、メンテナンス中のときは、GraphQLへ通信せず中断して、メンテナンス中のページへ遷移する。
    2.  ユーザーのセッションを評価し、セッションが切れているときは、GraphQLへ通信せず中断して、セッション切れのページへ遷移する(ページがログインへの遷移を促す)。
    3.  すでに適用されているアプリ・ライブラリでは、重ねて実装しない。`GraphqlAccessGuard`(`page_mediator_extension`)を、`pms_app`はGraphQLの認証ヘッダーの前に置き、ページの切り替えのリダイレクトで適用済み。`entry_app`はメンテナンスの確認を適用済み(セッション切れは認証の導入時)。適用していないアプリを追加・変更するときは、この確認を組み込む。
10. プロジェクト間をまたぐ指示
    1.  指示や実装が、プロジェクト(アプリ・ライブラリ)をまたいで行われるときの`issue`・`doc/log`の扱い。各プロジェクトの`CLAUDE.md`にも同じ内容を置く。
    2.  指示をしたプロジェクト: `doc/log`に、指示の内容・指示した先のプロジェクト・実施した結果を記録する。
    3.  指示を受けたプロジェクト: 指示の内容と、指示をしたプロジェクトを`issue`に追加し、実施した結果を`doc/log`に記録する。

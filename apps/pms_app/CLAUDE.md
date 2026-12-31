# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## このアプリについて

PMS のシェルアプリ。GoRouter を構築済みのモックアップ(旧 `legacy/fultter_main/mock_up`)を移設したもの。以降、このプロジェクトへの指示は `issue/` に置く。

起動: `flutter run -d windows`(このフォルダで)。テスト・解析は `flutter test` / `flutter analyze`。

##  規則
1.  ディリクトリ/ファイル
    1.  生成結果のレポートは`doc/log`ディリクトリにファイル名`年月日_4桁ゼロ埋の番号.md`として保存する。
        1.  同じ年月日、同じ番号に対する追加変更は`年月日_4桁ゼロ埋の番号_add_1からの連番.md`として保存する。
    2.  生成したライブラリに関する使い方やヘルプなどの使用にかかわるレポートは`doc/contents`の保存する。
    3.  最終的にこの`CLAUDE.md`へ統合される追加、変更の指示は`issue`ディリクトリに`年月日_4桁ゼロ埋の番号.md`として保存する。
        1.  つまり`生成結果のレポート`と連動する。
        2.  `CLAUDE.md`への統合も指示に含める。統合時、削除指示が無い限り`issue`ディリクトリ`doc/log`ディリクトリの中を削除しない。`CLAUDE.md`には変更や追加、削除であることについて記録しない(生成時に`issue`ディリクトリ`doc/log`ディリクトリを参照するため)。
    4.  細分化した機能別に`lib/`以下のディリクトリを2階層を限度(`lib/xxx/xxx`)として分ける。細分化の程度は、2階層になる程度の抽象度とする。
        1.  細分化する機能が少ない(5以下)のとき、1階層で良い(`lib/xxx`)。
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

## 構成
0.  ページ用の拡張・メンテナンス・ダッシュボード
    1.  メンテナンス中のページは `maintenance`(ライブラリ)のページを使う。ルートは `ShellRoute` の外に置き(`standaloneFeatureModules`)、ルーターの `redirect` で、ページの切り替え・更新のたびにセッション(`pageSessionMediatorProvider`)を更新して確認し、`maintenanceRedirect` でメンテナンス中はどのページもメンテナンスページへ向ける。確認先は `--dart-define=MAINTENANCE_URL=...`(HTTP 503 をメンテナンス中とする)。未指定のときは常に利用可能とする。
    2.  セッション確認の実体は `services/session`。メンテナンスの確認を先に行い(`MaintenanceAwarePageSession`)、使えるときだけ認証を確認する。認証は、PocketBase を使うとき(`POCKETBASE_URL` の指定あり)は `pbapi`(`PocketBasePageSession`)、使わないとき(接続先が未設定。`AuthMode.unconfigured`)は通信せず、常にログアウトとして返す(`UnconfiguredPageSession`。ログイン前の画面以外はログインへ向く)。Keycloak(`pms_authenticator`。パッケージも削除した)とモックの認証サービスは、このアプリから外した。テストでは、メンテナンスの確認だけを差し替える。
    3.  ダッシュボードは `app_core` のページ(`/dashboard`)を使う。件数の元は `services/dashboard` のモック(`mockCountSources`)で、GraphQL の `totalCount` を返す取得元ができたら `RepositoryCountSource` へ置き換える。保存された配置が無いときは `defaultDashboardLayout` にする(`main.dart`)。
1.  機能(ライブラリ)の組み込み
    1.  `packages/features`の機能は`lib/services/features/feature_modules.dart`の`featureModules`に並べる。ルートは`root_router.dart`の`ShellRoute`(`UnControlContentsFrame`)に追加し、命令の窓口は`main()`で`commandBusProvider`へ`createFeatureCommandBus`を差し込む。サイドバーの項目は機能の`MenuContributor`から`DrawerMenu`が集める。
    1.  アプリのページの一覧(パスと名前 ja・en)を `doc/contents/access_paths.csv` に置く。アクセス管理(`access_control`)のアクセスパスを**初回に一括で登録する元**であり、ページの**参考の一覧**でもある。頻繁に使うものではない。ページを追加・変更したときは、必要に応じて更新する。初回の登録のあとの追加は、アクセス管理の登録画面で1件ずつ行う。
2.  多言語(slang)
    1.  文字列は`lib/i18n`の言語ファイル(`ja.i18n.yaml`が基準、`en.i18n.yaml`など)に置き、`dart run slang`で生成する(生成物もコミット)。`feature_shared`の`localeProvider`を`ref.watch`する`appStringsProvider`で取得する。slangのグローバル変数は使わない。
    2.  表示する文字列とメッセージは全て言語ファイルに置く。エラーは文字列ではなく種類(enum・例外の型)で持ち、画面が表示時に文字列へ変換する。ログの文言は多言語の対象にしない。
    3.  グリッドの列名など、置き換え予定のモック画面の文字列は、置き換え先のライブラリ画面(DBのコメント)に任せ、先に移さない。
3.  警告
    1.  未使用の変数・フィールド・インポート・関数は削除する。
4.  枠と設定
    1.  タイトルバー・サイドバー・ユーザー表示は`app_shell`の`MultiMainFrame`(`AppMainFrame`)を使い、アプリ独自の枠を作らない。文字列は`app_core`の文字列を使う。
    1.  ユーザー設定(言語・サイドバー・テーマ・ユーザー)は`settings_keeper`で`shared_preferences`に保存する(`main()`で`settingsStorageProvider`を差し込む)。保存する形のJSONモデルは`app_core`に定義する。
    1.  ユーザーの顔写真は`user_profile`の`userAvatarProvider`を`AppMainFrame`が`AppUser.photo`へ渡す。ユーザーメニューの「自分のイメージ」(`MyImageDestination`)で画像を確認する。標準はユーザーが変更できず、`--dart-define=IS_CHANGE_USER_IMAGE=true`(`isChangeUserImage`)で変更できる。画像は PocketBase の`user_avatars`(`pbapi`の`AvatarService`)。PocketBase に接続していないときは既定のイメージ。
    1.  ログイン・ログアウトの画面は`auth_files`だけ(アプリには持たない。旧 mock_up のログイン画面とそのルート`/login`は廃止した)。最初の画面は`/auth/login`。PocketBase の接続先が未設定(`POCKETBASE_URL`も裏設定も無い)のときは`AuthMode.unconfigured`(`sessionOverrides`が`authModeProvider`を上書き)。画面は通常のままで、裏設定の入口に一致しないログインは接続先未設定のエラーにする(標準のユーザーでログインする開発用はない)。接続先は、ログイン画面から裏設定の入口を通して設定するか、`--dart-define`で指定する。ログインしていないときの`authRedirect`の`openPaths`に、ログイン・新規登録・パスワードを忘れた・ログアウト(完了の表示)・メンテナンス・裏設定を入れる。ユーザーメニューの「ログアウト」は`auth_files`の`LogoutDestination`。
    1.  テーマ: 起動時に、`theme_lib`の追加のテーマ(`ThemeAssets.all`: ocean・forest。外部のJSONファイル)を`ThemeManager.importAssets`で取り込み、そのあとでユーザー設定(選んだテーマ・表示モードを含む)を復元する。取り込めないテーマがあっても起動は止めず、ログに残す。テーマと表示モードは設定画面(`app_core`)で選ぶ。テーマの中身の編集は、別のアプリケーションで行う。
5.  ページのアクセスパス(CSV)
    1.  アプリのページ(`TypedGoRoute`・`GoRoute`、機能のページ)を追加・変更・削除するたびに、アクセスパスの一覧 `doc/contents/access_paths.csv` を更新する。これがアクセス管理(`access_control`)で登録するアクセスパスの元で、アプリが正規に発行する権限の単位になる。
    1.  列は `usecase_path`(ページのパス)、`name_ja`・`name_en`(名前)、`feature`、`public`(ログイン前から使えるページは `true`。アクセス権の対象にせず、登録しない)。`symbol` は DB のトリガーが自動で付けるので、CSV には持たない。
    1.  生成は `node tools/entity_gen/access_paths.js`(リポジトリのルートで実行)。台帳(実体)は自動で増える。手書きのページは `tools/entity_gen/access_paths.js` の `CUSTOM` に、台帳の英語名は `EN` に足す(英語名が無いと失敗する)。生成後は差分をレビューする。
    1.  `usecase_path` は全体で一意にする。名前(ja・en)を変えるときは、登録済みのアクセスパスを編集画面で直す(CSV の登録は、`usecase_path` が未登録のものだけを追加する)。
    1.  登録は `access_control_model` の `AccessControlClient.registerMissingAccessPaths`(`AccessPathSeed.parseCsv` で CSV を読む)か、アクセス管理の登録画面で行う。
6.  GraphQL・PocketBase の接続
    1.  `--dart-define=GRAPHQL_URL=...`(PostGraphile)を指定したときだけ、画面の取得元を GraphQL 版にする(`lib/services/graphql`)。未指定はサンプル。
    1.  `--dart-define=POCKETBASE_URL=...`(PocketBase)を指定したときだけ、`pbapi` の接続を開く(`lib/services/pocketbase`)。GraphQL の認証ヘッダーは `pbapi` の `SessionService.graphqlToken` の JWT を使う(取得・更新は `pbapi`)。トークンの保存先は、いまはメモリ。
    1.  PostGraphile が JWT を検証する設定になるまで、JWT は効かない(`tools/docker/postgresql/issue/20261103_0003.md`)。
    1.  更新者(登録・更新・論理削除の `update_user_id`・`update_user_history_id`)は、`graphql_overrides.dart` の `currentUserHolderProvider`(`current_user` の `CurrentUserHolder`)から、`auditUserProvider` が取得元の `auditUser` の形にして渡す。担当者の ID は認証側の身元(`services/session/pocketbase_user_identity.dart` の `PocketBaseUserIdentity`)、履歴の ID は `organization` 機能の `staffHistoryLookup`(生成モデルの `StaffHistoryLatestPage`)、言語コードは `feature_shared` の `localeProvider`(呼ぶたびに取り直す)。PocketBase を使わない・GraphQL が未指定のときは null(更新者を送らない)。テストは `test/current_user_wiring_test.dart`。


## 機能の追加・削除(1 か所)
1.  アプリに組み込む機能は、`lib/services/features/app_features.dart` の `allAppFeatures`(`AppFeature`)の 1 か所で決める。機能ごとに、画面のモジュール・取得元(GraphQL 版)・アプリが差し込む Riverpod の上書き(`overrides`)をここに集め、アプリの別の場所(`main.dart`・`graphql_overrides.dart` など)に機能の名前を書かない。並び順がサイドバーのグループの並び順になる。`featureModules`・`standaloneFeatureModules`(`feature_modules.dart`)・`appFeatureOverrides()`(`main.dart` が差し込む)は、ここから作る。
1.  機能を外す手段は、**ビルド時の指定だけ**: `--dart-define=PMS_EXCLUDE_FEATURES=report,simulation`(識別子はカンマ区切り。識別子は `AppFeature.id` = パッケージ名)。画面・DB・設定のどこにも出さないため、アプリを使うユーザー・管理者には見えない。起動(`app_core`)・ログイン前(`auth_files`)・メンテナンス・裏設定・照会は `required` で、指定しても外れない。知らない識別子は無視する。
1.  テスト `test/feature_removal_test.dart`: 識別子の重複・外せない機能・指定の解決と、機能を 1 つずつ外した組み立て(ルート・命令の窓口・メニュー・取得元・上書き)が成り立つこと。画面を開く確認ではない。
1.  ダッシュボードの集計値・グラフの元(`AppFeature.metricSources`・`graphSources`。GraphQL に接続するときだけ)と、ログインユーザーの表示(名前・所属は `organization` の、顔写真は `user_profile` の `overrides`)も、機能ごとに `app_features.dart` へ置く(`appFeatureOverrides` が、組み込まれている機能のものを集める)。`dashboardOverrides` は件数の元(暫定のモック)だけ。機能を外すと、その元・表示は出ない。`pocketbase`・`session` は機能を知らない(確認済み)。

## 規則: プロジェクト間をまたぐ指示
指示や実装が、プロジェクト(アプリ・ライブラリ)をまたいで行われるときの`issue`・`doc/log`の扱い。
1.  指示をしたプロジェクト
    1.  `doc/log`に、指示の内容・指示した先のプロジェクト・実施した結果を記録する。
2.  指示を受けたプロジェクト
    1.  指示の内容と、指示をしたプロジェクトを`issue`に追加する。
    2.  実施した結果を`doc/log`に記録する。
7.  画面実装の確認
    1.  すべてのページは`theme_lib`・`view_responsiveness`を使い、デザインは`tools/open-design`を参照した`packages/features`のライブラリを使う。
    1.  GraphQLへアクセスする前に、メンテナンス中か・セッションが切れていないかを確認する(`page_mediator_extension`の`GraphqlAccessGuard`を`graphqlAuthorizationProvider`の前に置く。メンテナンス中はメンテナンスのページ、セッション切れは`LogoutDestination(sessionExpired: true)`のページへ向ける)。確認は`minInterval`(15秒)の間は省く。ページの切り替えでは、ルーターの`redirect`(メンテナンス → 認証。セッション切れは`authRedirect`の`expiredPath`)が同じ確認を行う。
    1.  サイドバーのメニューは、権限で許可されたページだけを出す(`services/access/menu_access.dart`の`menuAccessProvider`)。ロールは保持せず、ページのアクセスごとに取り出す。管理者(`role=admin`)はすべて許可、それ以外は担当者の実効アクセスパス(`usecase_path`)に含まれるページだけ。取り出せない・取得に失敗したときは出さない。PocketBase に接続しない環境は、判定する元がないためすべて許可する。
    1.  ダッシュボードの配置はユーザーごとに保存し、ログインしたユーザーが変わるたびに読み出す(`userDashboardProvider`)。保存が無いユーザーは初期の配置。
    1.  設定ページ(`app_core`)の言語・サイドバー・テーマ・ユーザーは再起動なしで反映する。再起動が必要なのは裏設定の接続先(GraphQL・PocketBase・メンテナンス)とログのレベル、サイドバーの既定(次の起動)。そのまとめは`doc/log`に残す。
    1.  設定のテーマ選択には、既定に加えて`theme_lib`の追加のテーマ(`ocean`・`forest`・`rose`)が並ぶ。
    1.  裏設定の接続先(GraphQL・PocketBase・メンテナンス)とログのレベルは、再起動して反映する方針のまま(実行中の接続の差し替えは影響が大きく、ログのレベルは利用者の操作に影響しないため)。

## ページの権限(アクセス制御)
1.  メニューは、許可されたページ(担当者の実効アクセスパス)だけに絞る(`menuAccessProvider`)。同じ判定を、遷移にも使う(`lib/services/access/route_access.dart`)。重ねて判定を持たない。
1.  URL で直接開いたとき: `rootRouter` の `redirect` が、許可の無いページを権限なしの画面(`app_core` の `AccessDeniedDestination`。画像とトップへ戻るボタンだけ)へ向ける。管理者専用のパス(`/auth/admin/…`)は、管理者かどうかで決める。
1.  メニュー・リンク(CommandBus)からの遷移: `AccessGuardNavigator` が、遷移の前に止めて、いまの画面にとどまる(ログに残す)。
1.  確認しないページ: ログイン前の画面・裏設定・メンテナンス・エラー・権限なし・ダッシュボード・設定・自分のイメージ、選択の画面(`/e/<キー>/pick`)。台帳の新規・編集は台帳の許可に従う。PocketBase を使わないとき(判定する元が無い)は、すべて許可する。
1.  ログイン済みでログイン・登録・再設定のパスを開いたときは、ダッシュボードへ向ける。ログイン成功は積まずにダッシュボードへ入れ替える。
1.  評価用のアプリ `apps/pms_app_example`(仮想のサーバーで実物の動きを確かめる。`flutter test`)。

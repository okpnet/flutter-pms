
#	画面のデザイン
##　このフォルダの目的
このワークスペースで生成するアプリケーションの画面を、機能毎にプロジェクトにまとめ、その中でGoRouterのノードを含めたWidget(ページ)を生成する、ルートプロジェクトです。
様々なライブラリやパッケージを参照するため、全て一度に生成せず、少しずつまとめる必要があります。そこで、希望毎にプロジェクトを生成し、その画面デザインと当該プロジェクトの`CALUDE.md`を生成。そのプロジェクトの`doc/contents`フォルダに画面イメージをHtmlで生成します。そのHtmlを元に当該プロジェクトの`issue`フォルダへ追加、変更をまとめ、完成させる予定です。全てのプロジェクトの`CALUDE.md`は、このファイルを基準として生成します。その中で[規則/仕様](#規則/仕様)は必ず適用します。

##  規則/仕様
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

## 機能プロジェクト共通
1.  画面デザインは`flutter-pms\tools\open-design`のHtmlデザインを原則の基準とする。
    1.  テーブル構造、ツリー構造は`flutter-pms\packages\ui\flgtable_lib`を使用する。
    2.  列、フィールドは`model_providers の各モデルパッケージ`を参照する。
    3.  プロジェクト(機能)の区分は、Htmlのメニューを参照する。
2.  各プロジェクトに共通して次を行う。
    1.  データの取得は`riverpod`をとおして`flutter-pms\packages\foundation\data_strategist`を使用する。
    2.  プロジェクトごとに`CLAUDE.md`を生成し、このファイルの[規則/仕様](#規則/仕様)を含める。
    3.  プロジェクトの評価結果に対する提案、問題/課題は、規則に従って`doc/log`に追加する(プロジェクト毎に解決していくため)。
3.  ページ用の拡張(`packages/core/page_mediator_extension`)。ページが、データ取得(`data_strategist`)・設定の保存(`settings_keeper`)・セッション確認(認証・メンテナンス)を使うときは、実装を直接参照せず、窓口(`IPageDataMediator`・`IPageSettingsMediator`・`IPageSessionMediator`)を`PageMediatorMixin`(`ConsumerStatefulWidget`)または`WidgetRef`の拡張(`ref.pageData`など)から使う。実体はアプリが Riverpod で差し込み(`pageSessionMediatorProvider`など)、テストでは差し込まない(セッション確認は何もしない既定の実装)。
4.  ビジュアルテスト(example)
    1.  各プロジェクトは、プロジェクト内の`example`に、Windows向けのビジュアルテスト用アプリを持つ。そのプロジェクトだけを起動して画面を個別に確認できるようにする。
    2.  `example`は本番のアプリと同じ配線(GoRouter・CommandBus・ハンドラ登録)の`feature_shared`の`FeatureHost`を使い、`lib/main.dart`の`entries`に遷移先を並べる。画面を追加したら`entries`に1行足し、`test/widget_test.dart`で起動と遷移を確認する。
    3.  `example`は`flutter-pms`のworkspace対象外(ロックファイルは別。`flutter pub get`で一緒に解決される)。起動は`flutter run -d windows`。
    4.  `example`のテーマは`theme_lib`の既定のテーマ(画面案`tools/open-design`のデザイン)を使う。`FeatureHost`の`themeOf: (ref) => ref.watch(lightThemeProvider)`・`darkThemeOf: (ref) => ref.watch(darkThemeProvider)`・`themeModeOf: (ref) => ref.watch(themeModeProvider)`を渡し、`overrides`に`themeLoggerProvider.overrideWithValue(logger)`を入れる(`theme_lib`は`example`の依存に書く)。画面の配色・角丸・余白は、`ColorScheme`・`BorderField`・`SpaceField`から取り、色の値を機能の中に直接書かない。
5.  多言語(slang)
    1.  表示する文字列は、プロジェクト内の`lib/src/i18n`の言語ファイル(Yaml、`ja.i18n.yaml`が基準、`en.i18n.yaml`など)に置く。設定は`slang.yaml`(`class_name`・`enum_name`はプロジェクト固有の名前にする)。生成は`dart run slang`。生成物(`strings*.g.dart`)もコミットする。
    2.  言語の選択は`riverpod`で行う。`feature_shared`の`localeProvider`を`ref.watch`して`xxxStringsProvider`が文字列を返す。slangのFlutter連携・グローバル変数は使わない。基準言語以外は遅延読み込みのため、読み込みが終わるまでは基準言語(日本語)を返す。
    3.  エラーは文字列ではなく種類(enum・例外の型)で持ち、画面が表示時に文字列へ変換する。ログの文言は多言語の対象にしない。
    4.  画面を持つようになったプロジェクトから導入する(画面が空のプロジェクトは、画面を作るときに追加する)。
    5.  画面の見出しにアプリの名前を入れるときは、名前を文字列に直接書かず、`feature_shared`の`appNameProvider`(アプリが使用言語に合わせて上書きする。既定は「生産管理」)を slang の引数(`{app}`、`slang.yaml`に`string_interpolation: braces`)として渡す(例: ログイン「{app}にサインイン」、ブート「{app}を起動しています…」)。
6.  IDの扱い
    1.  GraphQLのUUIDは、アプリ内では文字列(`String`)として扱う。遷移先・命令・モデル・パスのidはすべて`String`にする。
7.  削除の参照チェック
    1.  他の画面・テーブルから使用されているデータは削除できない。リポジトリの`remove`は、使用中のとき専用の例外(例: `ShippingKindInUseException`)を投げ、画面はログに残さず利用者に表示だけする。GraphQL版は、DBの外部キー違反をこの例外に変換する。
8.  共有マスタ(`shared_master`)の利用条件
    1.  利害関係者(`stakeholder`)と担当者(`contact`)は`shared_master`が持つ。顧客・外部供給者・配送サービサーは同じ利害関係者をフラグで見分けるだけで、取得元・編集画面は1つにする。顧客台帳は顧客のフラグ、外部供給者台帳は外部供給者のフラグでの絞り込み(`EntityListDestination`の`filter`)とする。
    2.  利害関係者の配送区分の選択は、同じプロジェクトの配送区分(`shipkind`)で行う。
    3.  配送区分は、トップメニューの「営業」「購買」のどちらからも選択して開く。メニューの項目は共通の台帳(`shared_master` の実体 `shipkind`)へ遷移する。顧客台帳は「営業」、外部供給者台帳は「購買」のメニューから開く。

## 機能コード・画面コード
1.  機能(プロジェクト)と画面のコードの一覧を`doc/page_code_list.yml`に置く。機能コード1文字 + 画面コード1文字(どちらも大文字英数、36種まで)の2文字が画面のコードになる。連想できる文字を優先して割り当てる。
2.  生成は`node tools/entity_gen/page_codes.js`(リポジトリのルートで実行)。既に割り当てたコードは変えない(バーコードに印字するため)。
3.  画面の追加・削除のたびに、生成して一覧をレビューする。削除した画面は`removed: true`で残り、コードを再利用する前にレビューする。
4.  一覧は、後に、バーコードを読み込んで`Destination`へ遷移する画面(登録画面からのみ使用)に使う。その画面は未作成(ワークスペースの Issue)。バーコードで実績を登録する画面は`barcode_entry`(機能コード`E`)。
5.  生成の JS(`tools/entity_gen/page_codes.js`・`access_paths.js`)は、Claude の補助のツールで、アプリの実行には使わない。使う頻度が不明なため保持するが、いずれ削除する。Node.js が無い環境では、JS の出力と同じ書式で一覧(`page_code_list.yml`・`apps/pms_app/doc/contents/access_paths.csv`)を手で更新してよい。バーコードの画面コードの体系(桁数・上限・機能コードの割り当て・`symbol`との組み合わせ)は、バーコードで画面を開く機能を作るまで変更する可能性がある。

## 参照するライブラリ
1. テーマライブラリ
	+ theme_lib（テーマ管理）
	+ view_responsiveness（レスポンシブデザイン）
	+ ui_mappter（画面配置のシリアライザ。ユーザーカスタマイズ用）
2. グリッドライブラリ
	+ flgtable_lib（表・ツリー）
3. データ問い合わせGraphQLライブラリ
	+ graphql_lib（通信）
	+ model_providers（機能ごとのモデル）
4. 認証画面ライブラリ

アプリケーション、ライブラリは日本語をメイン言語とした多言語対応として、`riverpod`からインジェクションする[slang](https://pub.dev/packages/slang) パッケージを使用する。または、これに準ずる自作ライブラリの作成。
表示する全てのラベル、メッセージを対象とするが、機能画面上の列は、データベースのコメントが使用できるため、画面単位で使用する列などの日本語のラベルは、`flutter-pms\packages\infra\model_providers の各モデルパッケージ\lib\graphql`、`flutter-pms\packages\infra\model_providers の各モデルパッケージ\lib\postgraphile`を参照した、`schema.graphql`のコメントを使用する。画面で使用する不足しているラベルは適切なものを推論し、推論できないモノは仮で割り当て、後で変更できるようにログに残す。
## 現在のアプリ構成
1. [参照するライブラリ](#参照するライブラリ)
2. GoRouterライブラリ:インポート済み

## 構成
すべての構成はモバイル、タブレット、PC（モバイルより大きいサイズ）のサイズに応じたview_responsivenessを使用する。
色、サイズなどはtheme_libを使用する。
### ライブラリ構成
+ 画面構造
	+ フレーム構造
	+ ツリー構造
	+ テーブル構造
	+ リスト構造
	+ 編集構造

#### 画面構造
すべての画面ライブラリの原点、ルート。実体を持たない抽象化されたインターフェイス。

#### フレーム構造
分割または並べた割合、順序、Zインデックスを持ち、1つまたは複数の抽象化された画面構造を子として持つ。

#### ツリー構造
flgtable_lib使用。親子構造（子のインデント処理）を持ち、ドラッグドロップで親の付け替えができる（Trueのとき）。親は子の有無の情報をもち、子があるときに展開（遅延読み込み）、縮小ができる。

#### テーブル構造
flgtable_lib使用。列（プロパティ/キー）と行をもつリスト構造で、列のソート、フィルタができる（Trueのとき）。列は値を表示/非表示ができる。列キーは`flutter-pms\packages\infra\model_providers の各モデルパッケージ\source\views`に従う。
列構造は、`flutter-pms\packages\infra\model_providers の各モデルパッケージ\lib\postgraphile`を参照し、該当するモデルクラスのプロパティ名を適用する。
編集が有効なとき、行のクリックで編集画面へ遷移する。
#### リスト構造
タイルもしくは1つのラベル（アイコンとラベルの組み合わせもありうる）をもつドラッグドロップで順を変えることができる（Trueのとき）リスト構造。1レコード/1タイルをタップ/クリックで編集構造へ遷移できる。[テーブル構造](#テーブル構造)との違いは、列を持たないことである。
編集が有効なとき、行のクリックで編集画面へ遷移する。
#### 編集構造
汎用インプット構造:通常のWidgetを使う。ライブラリとして生成しない。内部にリスト構造を持つ場合がある。
GraphQLから取得したデータのうち、イミュータブルな更新者、更新日は編集できない。

## 共通画面
### タイトルバー
1. アプリケーションのタイトルまたはイメージを表示する
2. モバイル表示のときハンバーガーメニューを表示する。表示する項目と振る舞いは[サイドバー](#サイドバー)と共有する。
	+ ログインしており、画面に対して権限が有効になっている場合のみ（ログイン、ログアウト、一部のエラー画面では表示されない）表示される

### サイドバー
1. モバイルのとき[ハンバーガーメニュー](#ハンバーガーメニュー)として表示するため、非表示にする。
2. タブレットの場合、または設定で有効の場合はアイコンのみの表示にする。
	+ ログインしており、画面に対して権限が有効になっている場合のみ（ログイン、ログアウト、一部のエラー画面では表示されない）表示される
### メインフレーム
[フレーム構造](#フレーム構造)を実装した子を持つ画面。
1. シングルメインフレーム
	+ タイトルバーとメインフレームの子を1つ持つ
2. マルチメインフレーム
	+ タイトルバー、サイドバー、メインフレームの3つの子を持つ
	+ メインフレームは画面によってさらに分割されるときがある

### 選択フレーム
[フレーム構造](#フレーム構造)を実装した子を持つ画面。タイトルバー、サイドバーを持たず、他のフレームと併用する。

## 機能別画面
### 一般
`基本的な情報`とは、名前、略称、読み、住所などの情報をもとに一意に識別できる情報。データの更新者、更新日、削除されているかの情報を含めない。
機能画面の機能単位のプロジェクトは`flutter-pms\packages\features`に保存する。
### 参照するモデル
`flutter-pms\packages\infra\model_providers の各モデルパッケージ\source\page.md`を画面の参照元とする。
以下の各画面はプロジェクトの単位として、当該情報を`CLAUDE.md`としてまとめ、実装の基準とする。
ログインしていない、画面に対して権限が有効になっていない場合、かつ通信可能でエラーでなければログイン画面に遷移する。

### AppCore

1. ブート画面
	+ シングルメインフレーム
		+ 読み込み中の表示。
2. ログイン・ログアウト画面(`auth_files`が持つ。`packages/features/auth_files/CLAUDE.md`)
	+ シングルメインフレーム(ログイン前後の画面。サイドバー・タイトルバーを出さない)
	+ ログイン: ユーザーIDまたはEメールとパスワード(PocketBase)。ログイン失敗のときは、同画面に失敗の表示。接続できないときは、エラー画面へ遷移
	+ ログアウト: 確認 → ログアウト処理 → 完了。5秒後、ログイン画面へ遷移。セッション切れのときも同じ画面で表示
3. エラー画面
	+ シングルメインフレーム
	+ アプリケーションエラーの表示
4. 設定
	+ マルチメインフレーム
	+ バージョン情報
		+ ライブラリではなくアプリケーションのバージョン
	+ 設定
		+ 使用者全体ではなく、使用ユーザーにだけ影響のある設定
		+ テーマの変更、テーマの取得
		+ 使用言語
			+ 原則/初期、アプリケーションの実行環境による（ISO3661/2）
		+ 各画面の列の表示/非表示/標準ソート列

### organization
プロジェクトは`flutter-pms\packages\features\organization`。
マルチメインフレームを使用する。
1. 単位
    +   単位台帳[UnitPage] [テーブル構造](#テーブル構造)
	+   単位情報[UnitPageEdit] [編集構造](#編集構造)
2. 会社
	1. 閲覧ページ [構造が該当しない]
	    +   会社の基本的な情報の表示[CompanyPage]
		    + 全ての事業所の基本的な情報の[リスト構造](#リスト構造)
			+ 従業員の人数
		    + 提供項目[ProvisionPage]
	2. 編集ページ[編集構造](#編集構造)
        + 会社情報[CompanyPageEdit]  [編集構造](#編集構造)
			+   提供リスト [リスト構造](#リスト構造)
			+   提供情報[ProvisionPageEdit] [編集構造](#編集構造) 
			+   役職リスト[PositionPage] [リスト構造](#リスト構造)
			+   役職情報[PositionPageEdit] [編集構造](#編集構造)
			+   役職割当明細[AssignPage] [リスト構造](#リスト構造)
			+   役職割当情報[AssignPageEdit] [編集構造](#編集構造)
3.  事業所
    +   事業所台帳[OfficePage] [テーブル構造](#テーブル構造)
	+   事業所情報[OfficePageEdit] [編集構造](#編集構造)

4.  部門・部署
	+   部署項目[DepartmentReadFields] [選択フレーム](#選択フレーム)
    +   部署区分台帳[DepartmentCategoryPage] [テーブル構造](#テーブル構造)
	+   部署区分情報[DepartmentCategoryPageEdit]
    +   部署体系[DepartmentPage] [ツリー構造](#ツリー構造)
	+   部署情報[DepartmentPageEdit] [編集構造](#編集構造) 
	+   部署体系情報[DepartmentTreePageEdit] [編集構造](#編集構造) 
	+   部署区分明細[DepartmentKindReadFields] [リスト構造](#リスト構造)
	+   部署区分割当情報[DepartmentKindEditFields] [編集構造](#編集構造)
5.  作業者
    +   作業者台帳[StaffPage] [テーブル構造](#テーブル構造)
	+   作業者情報[StaffPageEdit] [編集構造](#編集構造) 
	+   作業者力量明細[StaffCapabilityPage] [リスト構造](#リスト構造)
	+   作業者力量情報[StaffCapabilityPageEdit,StaffCapabilityEditFields] [編集構造](#編集構造) 
	+   作業者資格明細[StaffHeldLicensePage] [リスト構造](#リスト構造)
	+   作業者資格情報[StaffHeldLicensePageEdit,StaffLicenseEditFields] [編集構造](#編集構造) 
6.  承認
    +   承認パターン台帳[ApprovalOperationPage] [テーブル構造](#テーブル構造)
	+   承認パターン情報[ApprovalOperationPageEdit] [編集構造](#編集構造) 
	+   承認範囲明細[ApprovalScopePage] [テーブル構造](#テーブル構造)
	+   承認範囲情報[ApprovalScopePageEdit] [編集構造](#編集構造) 
	+   承認者明細[ApprovalReadFields] [テーブル構造](#テーブル構造)
	+   承認権限情報[ApprovalEditFields] [編集構造](#編集構造) 
### Html のトップメニューに対応する機能プロジェクト
`tools/open-design` のトップメニュー(ダッシュボード → 資源 → 業務グループ → 会社情報)の単位で、`flutter-pms\packages\features` に1メニュー1プロジェクトを置く。各プロジェクトの`CLAUDE.md`に画面・参照するモデルをまとめる。
| メニュー | プロジェクト |
|---|---|
| ダッシュボード・設定・エラー | `app_core`(ブート・ダッシュボード・エラー・設定。ログイン・ログアウトは`auth_files`) |
| メンテナンス中のページ | `maintenance`(サーバーの応答がメンテナンス中のときに表示。他のページへはリンクしない) |
| ダッシュボードのコンテナ(件数・グラフ) | `dashboard_container`(件数は Full・1/2・1/4、グラフは 1/1・1/2・範囲(時・日・月・年)。配置は設定として保存。グラフの部品は `packages/ui/graph_provider`) |
| 資源(力量・資格・場所・設備・保全) | `resource` |
| システム | `system` |
| 品目 | `item` |
| 工程 | `production_process` |
| 営業 | `sales` |
| 営業・購買に共通(配送区分・利害関係者) | `shared_master` |
| 購買 | `purchasing` |
| 計画変更の履歴・未処置一覧(キャンセル・停止・打ち切りのあと。読み取り専用) | `plan_change`(DB のビュー `v_plan_change`・`v_cancel_open_item`。種類・動き・処置は boolean の列で、列の名前にチェックで出す) |
| 生産計画 | `production_plan` |
| 作業実績 | `work_record` |
| 作業実績のバーコード(作業実績・受入検品・棚移動・設備点検。実績登録専用アプリでも使う) | `barcode_entry`(読み込みの流れは `lib/src/logic`、画面は `lib/src/page`。取得元は `IScanGateway`) |
| 品質共通 | `quality_common` |
| 品質管理文書 | `quality_document` |
| マニュアル(Wiki。品質管理文書のグループに並ぶ。Markdown が正本・管理者だけ編集・ルートは複数) | `manual`(閲覧・編集(Markdown / ビジュアル)・履歴・Markdown の書き出し。パスは `/manual`。決定の経緯は `issue/202611.md#20261120_0002`) |
| 承認スタンプ・PDF の設定(管理者だけ。`info_app.settings` の `stamp`・`pdf` の編集とプレビュー。品質管理文書のグループ) | `document_settings`(フォーム(承認スタンプ・PDF)+ JSON + 用紙のプレビュー。パスは `/auth/admin/document-settings`。決定の経緯は `issue/202611.md#20261121_0001`) |
| 承認一覧(各メニューの末尾の「承認一覧」。承認待ちの一覧・複数選択の一括承認・パスワードの再入力・ダッシュボードの承認待ち通知) | `approval`(パスは `/approval/<メニュー>`。決定の経緯は `issue/202611.md#20261121_0001`) |
| 通知(自分宛ての通知の一覧・既読・ダッシュボードの未読通知・ログイン時の監査の予定の通知づくり。メニューには出さない) | `announcement`(パスは `/announcements`。題名・本文は DB の言語別の値のまま。`packages/features/announcement/CLAUDE.md`) |
| 原価(標準原価の一覧・在庫評価額の一覧・ロットの評価額。読み取り専用。メニューは品目・作業実績のグループ) | `cost`(`packages/features/cost/CLAUDE.md`) |
| 帳票の出力(帳票の定義を選び、データを差してプレビュー・PDF。**MVVM(`screen_mvvm`)の機能。メニューは「帳票」**) | `report`(`packages/features/report/CLAUDE.md`。接続は `feature_shared` の `ScreenFeatureModule`) |
| 品質管理 | `quality` |
| 会社情報 | `organization` |
| 認証(PocketBase のログイン・ログアウト・登録申請・コード入力・管理者操作)と共有ファイルのアップロード/ダウンロード | `auth_files`(認証は `packages/infra/pbapi` を使う。遷移の仕様は `tools/docker/pocketbase/README.md`) |
| ユーザー情報の表示(顔写真・自分のイメージ) | `user_profile`(画像は PocketBase の `user_avatars`。標準はユーザーが変更できない。`isChangeUserImage` で変更可)|
| アプリケーションの裏設定(システム制作者だけ。接続先・ログのレベル・画像の変更可否など) | `backstage`(入口はログインページの特定のユーザーIDとパスワード。値は `feature_shared` の `backstageValuesProvider`。優先順位は 起動時の `--dart-define` > 保管庫 > アセットの既定値)|

### 裏設定の手作業(ツール)
裏設定(`backstage`)の入口の条件と設定ファイルは、リポジトリの `tools/` のコマンドラインのツール(ワークスペースの対象外。単独の Dart パッケージ。使い方は各 `doc/usage.md`、ヘルプは `dart run bin/<名前>.dart --help`)で作る。ID・パスワード・パスフレーズをソース・アセット・ログに書かない。
1.  `tools/config_user_generator`: 入口(ログインページの特定のユーザーIDとパスワード)の**ハッシュ**を作る(PBKDF2-HMAC-SHA256・ソルト付きの一方向。元の値は取り出せず、暗号化して保存しているのではない)。出力の `{"entry": {...}}` を `apps/pms_app/assets/backstage.json` の `entry` に貼り、アプリを再起動する。変えるときは作り直して貼り替える。
1.  `tools/config_generator`: 設定ファイル(JSON)を、**入口のパスワードをパスフレーズにして**暗号化する(AES-256-GCM)。平文を同じフォルダの `backstage_config.json` に置けばパスを省略して実行でき、`backstage_config.enc.json` ができる(いずれも Git に入れない)。これをアプリの exe と同じフォルダに置くと、入口を通ったときのパスワードで復号して裏設定に適用する。復号できないときは標準のまま(通知しない)。

### 契約(xxx_api)の置き方
別パッケージ `xxx_api` は作らない。1機能=1パッケージとし、`lib/xxx.dart`(実装の入口。アプリだけが読み込み、公開は `XxxModule` のみ)と `lib/xxx_api.dart`(遷移先・命令の型だけ。他の機能・アプリが読み込む)の2つのバレルに分ける。他の機能は `lib/src` や `xxx.dart` を読み込まない。

### 実体の画面(entity_screens)
1.  専用の画面を除く、台帳(配送区分も台帳)(テーブル構造/ツリー構造)と編集(編集構造)の画面は、実体の定義から作る。定義は`tools/open-design`の画面定義(`domains.base.js`・`schema.gen.js`)と手書きの定義(`tools/entity_gen/handwritten.js`、会社情報・資源)から`tools/entity_gen/gen.js`が生成する。再生成はリポジトリのルートで`node tools/entity_gen/gen.js`。
2.  生成物(各プロジェクトの`lib/src/entities`・`lib/src/i18n/ja.i18n.yaml`の生成部分・`lib/src/<名前>_module.dart`・`test/<名前>_entities_test.dart`、`example`の`main.dart`、`apps/pms_app/lib/entity_menu.dart`)は直接編集しない。直したいときは生成元(Htmlの画面定義、`handwritten.js`、`gen.js`)を直して再生成する。
3.  画面の作りは`packages/ui/entity_screens`、機能への組み込みは`feature_shared`の`EntityFeatureModule`(Template Method)。各機能のモジュールは、定義・サンプル・表示名を渡すだけにする。
4.  実体のキーは全体で一意。パスは台帳`/e/<キー>`、新規`/e/<キー>/new`、編集`/e/<キー>/<id>`。遷移は`feature_shared`の`EntityListDestination`・`EntityEditDestination`で行う。
5.  項目の種類は文字・複数行・数値・日付・選択・参照・条件・真偽・ファイル。ファイル(`FieldKind.file`)は、ファイルの実体を PocketBase にだけ置き、DB(`trans_file`)は名前・種類だけを持つ(バイナリは持たない)。値は `EntityFile`(`{id, name, mediaType}` の JSON の文字列。選んだだけの間は `id` が仮 = `EntityFile.isPending`)。台帳はファイル名をリンクで出し、押すとダウンロードする。編集は選ぶだけ(仮の ID。保存先へは上げない)。保存のとき、取得元が先に DB に `trans_file` の行を作って採番された ID を得て、その ID を PocketBase の `app_file_id` にして、バイナリと一緒に上げる(`IEntityFileTransfer.upload`。DB の主キーはトリガーが採番するため。`issue/C_20261117_0004.md`)。出し入れは窓口 `IEntityFileTransfer`(`feature_shared` の `entityFileTransferProvider`。実体はアプリが差し込む。`pms_app` は `PocketBaseEntityFileTransfer`)で、画面は保存先を知らない。DB の `trans_file` の行(名前・種類)は、取得元(GraphQL 版)が、値を保存するときに作る(基準の実装は `quality` の `ComplaintFileRepository`。文書階層・文書・成績書は読み取りだけ。ほかは未実装。展開の状況は `issue/C_20261117_0004.md`)。条件は、演算子(`=`・`≠`・`>`・`<`・`>=`・`<=`・範囲(`between`)・二値(`yesno`))をリストから選び、値を手で入力する。値は JSON の文字列(例 `{"operator":">=","value":"10"}`、範囲は値が2つ、二値は真偽)で持つ。項目は読み取り専用にできる(`FieldDefinition.readOnly`。DB のビューの集計列など)。数値の項目に `total` を付けると、台帳の下に、表示している行の合計を出す(例: 在庫評価額)。金額の項目は `money` を付けて、通貨の単位つきで出す(台帳の列・合計・編集の入力欄の前後・読み取り専用。値は変えず表示だけ。生成元は `gen.js` の `MONEY`。通貨の記号と位置は、アプリの設定 `info_app.settings` の JSON の `currency` から言語ごとに決め(`MoneyFormat`・`feature_shared` の `moneyFormatProvider`。DB の列は増やさない)、無いときは日本円(日本語は「1,200 円」、英語は「¥1,200」)。換算は扱わない(換算は DB のビュー)。行ごとに仮のレートで換算した値は `provisionalKey`(同じ行の真偽の項目)で、その行の値に「(仮)」を付け、台帳の合計に仮の行があれば「(一部仮)」を付ける。行ごとの通貨がある金額は `currencyKey`(同じ行の通貨の記号の項目)を付け、行の通貨の記号で出す(位置は設定の言語ごと。台帳の合計は、行の通貨がすべて同じときだけその記号)。通貨・為替レートは `system`(ルートの `CLAUDE.md` の「海外取引」)。一覧は `packages/ui/entity_screens/doc/contents/money_fields.md`)。編集画面では表示だけ、台帳では読み取り専用の列(`flgtable_lib` の `ColumnDefinition.readOnly`)にし、入力・検証・保存の対象にしない。真偽(`FieldKind.flag`)は、チェックボックスまたはトグル(`toggle`)で入力し、値は`flagOn`(`1`)または空で持つ。台帳の列は はい/いいえ。真偽がオンのとき別の項目を無効にして値を空にする(`disables`)、別の真偽がオンでなければ必須にする(`needUnless`)、数値の下限(`ge`:以上、`gt`:より大きい)、子が存在する間は外せない(`lockedBy`。理由は項目の下に表示する)を、項目の定義に持たせる。無効になった項目は、台帳で定義した文言(`f_<キー>__off`、例:言い値（都度確認）)を出す。必須・形式・選択肢の検証は取得元(リポジトリ)が行い、エラーは種類(enum)で返して画面が文字列にする。参照の選択肢、使用中・配下がある場合の削除不可、所有する子の台帳の連動削除は登録簿(`EntityCatalog`)が行う。
6.  参照先が別の機能にあっても、機能同士はコンパイル時に依存しない。各機能が実体を登録簿へ登録し、実行時にキーで引く。専用の画面を持つ実体は選択肢(lookup)だけを登録する。同じ実体を別名で参照させたいとき(利害関係者を顧客・外部供給者として)は、別名の選択肢を役割で絞って登録し、元の実体(`backing`)の削除の使用中判定に含める。`example`は、参照先の機能も一緒に載せる。
7.  取得元は暫定でメモリ上のサンプル(`InMemoryEntityRepository`)。GraphQL版は`IEntityRepository`を実装して差し替える。
8.  重複不可は、実体の定義の`uniqueKeys`(項目の組)で持たせ、取得元が保存時に検証する(所有される実体は同じ親の中、それ以外は全体)。出典はDBの一意制約と画面案の「重複不可」。一意性の真実はDB側にある。定義は、画面の事前検証とメモリ上のサンプルの検証に使う。GraphQL版は、DBの一意制約違反を重複のエラー(`EntityFieldError.duplicate`)に変換する。
9.  参照項目は、リストから選ぶ方式のほかに、参照先の台帳の画面で選んで戻る方式(`FieldDefinition.picker`)を持つ。参照先が多い・検索して選びたいときに使う(例: 設備の品目は品目の台帳で選ぶ)。選択は CommandBus の`EntityPickerDestination(entityKey, filter: …)`で行い、機能同士はコンパイル時に依存しない。選ぶ台帳は、項目の値で絞れる(`filter`。編集画面では、項目の`pickFilter`(選ぶ台帳の項目 → この画面の項目のキー)を、この画面の今の値で解く。値が空の項目は絞らない。例: 支給のロットを、同じ画面の品目のロットだけにする)。結果は選択の結果`Selection`(`packages/core/selection_result`。実体のキー・一意な id・表示名・追加の値。JSON の`encode`/`decode`でも受け渡せる)で、取り消しは null。選択画面は新規登録のボタンを持たず、行の操作(ダブルクリック・長押し)で選んで戻る。見出しは「<名称>の選択」(モジュールの`pickTitle`で差し替え)。実体のキーのほか、別名(`EntityFeatureModule.pickAliases`)で選べる。別名は実体の台帳を役割で絞って開き、台帳の画面をそのまま使う(例: `supplier`は利害関係者のうち外部供給者の台帳で「サプライヤーの選択」、`customer`は「顧客の選択」)。名称(`name`)を持たず、この方式の参照で名称を借りる実体は、他の実体から選ぶときの表示をコード + 参照先の表示にする。
10. ツリーの台帳の親の付け替え(ドラッグ&ドロップ)は、更新と検証(循環・権限)を利用者が実装するハンドラ(`EntityFeatureModule.reparentHandler`)で行う。ハンドラが無い実体では付け替えを有効にしない。ハンドラの完了(失敗を含む)後に台帳を再読み込みして、実際のデータに合わせる。
10-2. 台帳の行への操作(`EntityDefinition.rowActions`。`RowAction`)は、**行ごとにボタンを置かず**、行を選んで(`rowSelection: single`。`flgtable_lib` の `onSelectionChanged`)、台帳の上部の「操作」メニューから選ぶ(上下の行と間違えて押さないため。選んだ行の名前を上部に出し、行の種類に合う操作(`whenAny`)だけをメニューに出す)。開く先は、別の実体の新規登録(`target` = 実体のキー。`initialValues` は選んだ行の値)、または機能が処理する(`target` が空。`EntityFeatureModule.handleRowAction` を上書きして、別の機能の画面(契約 `xxx_api.dart` の遷移先)へ進む)。
10-3. 台帳・編集の見た目(画面案 `tools/open-design`)。**台帳**: 見出し(上の文字 = メニューのグループ名、見出し、右に「○ 時点」。戻れるときは文字つきの「戻る」ボタン)、検索の枠(検索窓と、選択肢の項目(最初の 1 つ)の種別のチップ。木の台帳は出さない)、一覧の枠(**カードに見出しを付けない**: ページの見出しと重ねないため。件数の文・表。見出しは「まとまりが 2 つ以上あるときだけ」の規則で、編集の子の台帳・参照の一覧は付ける)。パンくずの先頭(メニューのグループ)と項目は、アプリの枠が渡す(`app_shell` の `ScreenTrail`。画面は指定しない)。`EntityFeatureModule` の台帳は、**閲覧と編集の 2 つのモード**(`EntityListPage.twoModes`): はじめは閲覧(新規・行を開く操作は無い)で、「編集」を押すと、「新規」と行を開く操作(ダブルクリック・長押し)が使える。選択画面は、行を選ぶだけ(2 つのモードにしない)。木の台帳は、「配下」の件数の列を出す。**編集**: 幅を絞ったカードに、項目名を枠の上に置き(必須は「必須」のチップ)、保存の行が最後(操作ボタンは `app_shell` の `ActionButtons`: 保存 → 削除、中央・同じ幅・高さ 48。確認は `showConfirmDialog`)。子の台帳・参照している一覧は、見出しつきの枠で下に並べ、空のときは空の表を出さず短い文だけ。見出しは「○○の編集」「○○の登録」。専用の画面が要る台帳(会社情報の概要など)は、`EntityFeatureModule.customListPage` で差し替える。メニューは、グループごとにアイコンを付け、画面案の並び(資源 → 業務のグループ → 会社情報)にする(`pms_app` の `app_main_frame.dart`)。項目が 1 つの「会社情報」は、グループにせず、グループの後ろの 1 項目(`AppMenu.bottomItems`)にする。
11. 所有する子の台帳は、親の表の各行に子の表を入れた「表の中の表」で出せる(子の定義の`nest`。親の絞り込み`where`と、メニューのグループ`menuGroup`を持つ)。親も子も`flgtable_lib`の表で、親の行が持つ子を子テーブル(`FlgTable`の`childTable`・`ChildTableDefinition`。孫テーブルは対応しない)として展開する。行ごとに開閉でき、初期状態はすべて開く(`initiallyExpanded`)。親の検索・並べ替え・絞り込み・列幅の保存は台帳と同じ。画面の作りは台帳の定型(下の「台帳の定型」)に従う。編集モードで、親の行をダブルクリックして親の編集、子の行をダブルクリックして子の編集、親の行を選んで上部の「追加」でその親の子の登録ができる。画面案(`domains.js`)のタブの`nest`から生成する。
12. 他の実体から参照されている一覧(力量・資格の保持者、品目・利害関係者・設備・部署・場所・工程を参照している実体など)は、定義の`reverseLists`で持たせ、編集画面の下に読み取り専用で表示する。生成元は`tools/entity_gen/gen.js`の`REVERSE`。参照元の実体が別の機能にあっても、機能同士はコンパイル時に依存せず、実行時に登録簿から引く。`ReverseList.editable` を true にすると、所有する子ではない関連する実体(例: 監査標準の項目、リスクの注文への割り付け)を、見出しの右の「追加」(親を初期値にして新規登録)と行の編集で、親の画面から扱える(`EntityEditPage.onOpenRelated`。`feature_shared` の `withReverseList` で、生成された定義に手書きで足す)。親の画面から開ける実体は、メニューから外す。専用の部品を編集画面の下に並べたいとき(例: 承認パターンの承認の段)は、`EntityFeatureModule.editSection` を上書きする(新規のときは呼ばれない)。
13. 項目名は`schema.graphql`のコメントを使う。コメントで裏付けられない項目名(画面案の名称を日本語として推論したもの)は、生成時に`tools/entity_gen/out/labels_inferred.md`へ一覧にし、`doc/log`に記録する(後で差し替えるため)。
14. DB のビューなど、読み取り専用の実体は、定義の`viewOnly`(画面案の実体の属性`viewOnly`)で持たせる。台帳に「新規」を出さず、編集画面に保存・削除を出さない。項目はすべて読み取り専用(`readOnly`)で、必須にしない。例: 品目の在庫(`itemonhand`)、資材所要計算の結果(`mrppending`・`mrppurchase`・`mrpissue`・`mrpcoverage`)、ビジター品目(`mrpvisiter`)。

### 台帳の定型
台帳(`EntityListPage`)と、同じ見た目にする画面(表の中の表 `EntityNestedPage` など)は、次の構成にそろえる。画面を足す・直すときは、同種の既存画面を読んで構成を合わせ、表・子テーブルなど`flgtable_lib`にある機能は、自作の前にライブラリに無いか調べる。
1.  外枠は`app_shell`の`LedgerFrame`(台帳・表の中の表・専用の表の画面が共通で使う。検索窓・操作・件数・チップ・操作バー・表・合計の帯を渡す)。表は、`DataTable`・自作の行でなく、`flgtable_lib`の`FlgTable`を使う(チェックボックス・ボタンなどは`BuilderCellRenderer`、選択の操作は`FlgTableController`の`selectAll`・`clearSelection`)。外枠の構成: 画面の見出し(`ScreenScaffold`。戻る・時点の表示を含む)の下に、内容の幅いっぱい・左右 24・上 8・下 24 の余白でカードを 1 つ置く(カードの余白は 0・角は切り抜く)。カードの高さは画面に追随する(高さが決まらないときだけ行数に合わせる)。
1.  カードの中の上から: 見出し行(左は空き、右に検索窓(幅 `EntityListPage.searchWidth`)・「編集」「編集を終える」の切り替え・「新規」。余白は左右 20・上 16・下 4)、件数の文(「全 N 件」と、編集中のヒント。余白は左右 20・下 12)、種別のチップ(あるときだけ)、区切り線、(操作バー)、表、(合計の帯)。カードに見出しは付けない。
1.  表: 並べ替え・絞り込みを有効にし、先頭の列を固定し、列の幅・非表示を保存する(`columnLayouts`)。真偽の列は`compactFlags`なら ✓ で出し、行の書式(`dimWhen`)を当てる。文字列は多言語(slang)で、画面ごとに直接書かない。
1.  行への操作は、行ごとにボタンを置かず、行を選んで、表の上の操作バー(選んだ行の名前 + ボタン・メニュー)から行う。
1.  確認: 動作のテストに加えて、台帳と並べて構成(見出し行・件数・余白・カード)が同じことを確認する。

### 照会(閲覧のみの台帳)のタブ
メニューのグループの中の閲覧のみの台帳(`viewOnly`。絞り込みの無い台帳の項目)が **2 つ以上**あるとき、アプリの枠(`pms_app` の `AppMainFrame`)が、1 つの「〇〇の照会」にまとめる。遷移先は `feature_shared` の `InquiryDestination(グループ, tabs: [実体のキー…])`、パスは `/inquiry/<グループ>?tabs=a,b&tab=a&title=…`(`InquiryFeatureModule`。ルートと遷移先だけ)。タブの中身は、機能が登録する(`EntityFeatureModule` が登録時に全実体を `inquiryTabSourcesProvider` へ書く。機能同士はコンパイル時に依存しない)。タブは、開いたときに作り、切り替えても状態を保つ。1 つしかないグループは、これまでどおりサブメニューに残す。台帳の `/e/<キー>` は残す(アクセスパス・レポートマスタ・バーコード・リンクはそのまま)。権限: タブは許可された台帳だけで作り、`/inquiry/…` を直接開くときは、タブの台帳がすべて許可されているときだけ(`routeAllowed`)。帳票はタブごと(台帳の見出しの「プレビュー」「印刷」。決定は `issue/202612.md#20261202_0003`)。

### アプリの枠(app_shell)とメニュー
1.  タイトルバー・サイドバー・ハンバーガーメニュー・ログインユーザーは、見た目の部品として`packages/ui/app_shell`(1パッケージ)にまとめる。機能・認証の実体は知らず、表示用のモデル(`AppMenu`・`AppUser`)だけを受け取る。フレームは`MultiMainFrame`(タイトルバー + サイドバー + メイン)、`SingleMainFrame`、`SelectionFrame`。
2.  サイドバーとハンバーガーメニューは同じメニューを共有する。モバイルはハンバーガー、タブレットと設定が有効のときはアイコンだけのサイドバー、PCは通常のサイドバー。ログインしていない(ユーザーが無い)ときは、メニューもユーザーも出さない。
3.  メニューの項目は各機能が提供する(`feature_shared`の`MenuContributor`を`FeatureModule`と合わせて実装し、`MenuEntry`(グループの識別子・表示名・項目名・遷移先)を返す)。同じグループの識別子の項目は1つのグループにまとまる。グループの並びとアイコンはアプリ(`pms_app`の`shell_frame.dart`)が決める。権限の判定もアプリが行う。
4.  機能の画面は、`AppBar`を使わず、`app_shell`の`ScreenScaffold`(画面の見出し + 本体。戻れるときは戻るボタン)で作る。タイトルバーはアプリの枠(`AppTitleBar`)だけが持ち、枠の中に入れても二重にならない。`FeatureHost`の起点の一覧(example用)は例外とする。
5.  ログインユーザーの実体は`feature_shared`の`userSummaryProvider`(`UserSummaryNotifier`)で提供する。ログインの直後に、名前と所属を作る関数(`userSummaryResolverProvider`。既定は氏名またはユーザーID。アプリが担当者のモデルから氏名・所属の部署名を引く関数に差し替える)で作り、顔写真は`userPhotoProvider`で渡す。設定画面はユーザーパネル(大)で名前・所属・顔写真を出す。標準値はアプリが差し込む(認証(Keycloak)が無いあいだは固定の利用者)。設定画面でユーザー名・役割を設定値として与えられ、「標準に戻す」で標準値へ戻る。ログアウトでユーザーなしになり、メニューとユーザーは出さない。設定値(使用言語・サイドバーをアイコンだけにする設定・ユーザー名と役割)の保存と復元は`packages/core/settings_keeper`で行う。ライブラリは保存先を知らず、保存先(`SettingsStorage`)はアプリが`settingsStorageProvider`で決める(`pms_app`は`%APPDATA%\pms_app`のファイル)。起動時に復元してから、変更を保存し始める(`userSettingsAutoSaveProvider`、`app_core`が持つ)。ログアウト中はユーザーを保存しない。
6.  ユーザーメニューは「自分のイメージ」(`user_profile`)・「設定」・「ログアウト」を持つ。ログアウトは`auth_files`のログアウト画面(`LogoutDestination`)へ遷移し、確認 → ログアウト → 完了(5秒後にログイン画面へ)。ログイン画面も`auth_files`で、PocketBase の接続先が未設定のときも画面は通常のままで、裏設定の入口に一致しないログインは接続先未設定のエラーにする(`AuthMode.unconfigured`)。
7.  `app_core`は、ブート・ダッシュボード・エラー・設定(使用言語、サイドバーをアイコンだけにする設定、テーマ、ログインユーザー、バージョン情報)を持つ。ログイン・ログアウトの画面は`auth_files`が持つ。
9.  長時間の処理(例:資材所要計算)は、`feature_shared`の`busyProvider`(`BusyNotifier.run`)で包む。処理中は`BusyScope`(アプリは`MaterialApp`の`builder`に置く)が画面全体(メニュー・ハンバーガー・下部ナビを含む)の操作を無効にし、「計算中」と経過時間を出す。画面側も`PopScope`で戻る操作を止める。処理が終わる・失敗すると操作は元に戻る。
8.  アプリの枠のメニューの項目も CommandBus で開く(`feature_shared`の`TopLevelDestination`で包み、積まずに枠の中の画面を入れ替える)。`example`は CommandBus を通さずに開いてよい。

### 使用言語
1.  使用言語の既定は実行環境(OS)の言語。アプリが`localeProvider`を`SystemLocaleNotifier`へ差し替える。設定画面で「実行環境に従う」「日本語」「English」から選べる。対応していない言語は、各機能の文字列が基準言語(日本語)にする。
2.  各機能の文字列は、機能内の`lib/src/i18n`の言語ファイル(Yaml)に置く。`feature_shared`の`localeProvider`だけを共通の入口にする。

## GraphQL モデルの利用
1.  機能パッケージは、自分に対応する`packages/model_providers/<機能>_model`だけに依存する。他の機能のモデルパッケージには依存しない。
2.  機能をまたいで受け渡す(遷移先・命令・Baton経由を含む)のは ID(`String`)や基本型だけにする。生成された型(列挙型・入力型を含む)は、そのモデルパッケージと対応する機能の外に出さない。機能ごとに同名の型が生成されるため、このルールは必須とする。
3.  生成モデルは Git に入れない。モデルを使う前に`melos run gql:build`を実行する(本家スキーマは不要)。

## テスト
1.  データの取得元は`IDataRepository`(`data_strategist`)で受ける。テストの道具は`packages/infra/data_test_harness`だけを使い、`dev_dependencies`にだけ書く。接続先のURLをテストに書かない。
2.  GraphQLを使わない機能・部品の単体テストは、`RecordingDataRepository`で取得元を差し替え、GraphQLにもサーバーにも接続しない。
3.  GraphQLで取得する機能は、通信テストを書く(`test/xxx_connection_test.dart`)。
    1.  検証用サーバー(`serverTest`、読み取り専用)で、実際に取得できること。接続先は`http://192.168.1.100:5000/graphql`、接続できなければ`http://192.168.9.245:5000/graphql`、それも接続できなければ`http://192.168.1.103:5000/graphql`。いずれも接続できなければ中止(skip)。
    2.  通信の異常は代役サーバー(`FaultyGraphqlServer`)で再現する: 遅延(呼び出し側の制限時間でタイムアウト)、応答の途中・前の切断(例外として呼び出し元へ伝わる)、認証エラー(401/403)、認証ヘッダーの送信、切断からの復帰。
    3.  生成モデルの型は、機能の外へ出さない(テストの確認もこの機能が公開する型で行う)。
4.  サーバーのデータを変更するテストは書かない(読み取り専用)。

## テストデータ
検証用サーバー(DB)にはテストデータが入っている(`tools/docker/postgresql/script/07_dummy.sql`)。言語は `JA`(`shared_language_code` の `code`。DB の値は小文字 `ja`なので大文字小文字を区別せずに探す)でテストを進める。詳細は `packages/model_providers/CLAUDE.md` の「テストデータ」を参照。

## Issue: symbol によるショートカット(未実装)
`symbol`(`機能コード + 画面コード + symbol`)をバーコードで読み込み、該当の画面へリンクするショートカットにする。実装はしない。ここに方針だけを置く。
1.  機能コード(`production_plan` など、機能ごとの短いコード)をリストとして管理する。機能コード・画面コードの一覧は `doc/page_code_list.yml`(生成。上の「機能コード・画面コード」)。機能同士が依存しないよう、実行時に使う一覧の置き場所は `feature_shared` を第一候補とし、各機能の `XxxModule` が自分の機能コードと画面コードを登録する。
1.  読み込んだ文字列は、機能コード・画面コード・symbol に分けて、`baton_lib` の `Destination` に変換して遷移する(画面遷移は同じ入口 `CommandBus.execute` に通す)。
1.  `symbol` は各テーブルの `symbol` 列(MRP提案の品目・利害関係者・設備・受注明細・資材計画・生産計画・発注明細など)を使う。MRP提案の画面は、品目コード・品目名のほかに `symbol` を表示できるようにする。
1.  未確定: 区切りと桁数の形式、同じ `symbol` が複数の画面にある場合の解決。


## 規則: プロジェクト間をまたぐ指示
指示や実装が、プロジェクト(アプリ・ライブラリ)をまたいで行われるときの`issue`・`doc/log`の扱い。
1.  指示をしたプロジェクト
    1.  `doc/log`に、指示の内容・指示した先のプロジェクト・実施した結果を記録する。
2.  指示を受けたプロジェクト
    1.  指示の内容と、指示をしたプロジェクトを`issue`に追加する。
    2.  実施した結果を`doc/log`に記録する。

### 返品・支給(受注・発注の行の操作。分離型)
| メニュー | プロジェクト |
|---|---|
| 返品(受注明細の「返品」・発注明細の「仕入先へ返品」。DB の関数 `return_register`) | `trade_return`(`packages/features/trade_return/CLAUDE.md`) |
| ロットの選択(他の機能が実体のキー `lotvalpick` で選ぶ共通の台帳。DB のビュー `v_visiter_valuation`) | `lot_picker`(`packages/features/lot_picker/CLAUDE.md`) |
| 支給(受注明細の「支給予定」・発注明細の「支給(発注先へ)」。DB の関数 `supply_register`) | `trade_supply`(`packages/features/trade_supply/CLAUDE.md`) |
受注と発注の違いは、`packages/core/entity_operation` の `TradeSide` に閉じ込める(返品・支給のほか、受注と発注の両方に現れる追記のみの操作に使う)。操作は、アプリに入っているときだけ、`EntityFeatureModule.rowActionContributions` で受注明細・発注明細の台帳へ足される(`sales`・`purchasing` は、この機能を知らない。入れる・外すで機能の有効・無効を決める)。

### 出荷実績(出荷オーダー明細の行の操作。分離型)
| メニュー | プロジェクト |
|---|---|
| 出荷実績の登録(出荷オーダー明細の「出荷実績を登録」。DB の関数 `shipping_record_register`) | `trade_shipping`(`packages/features/trade_shipping/CLAUDE.md`) |

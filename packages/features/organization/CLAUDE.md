# organization

`packages/features/CLAUDE.md` の「organization」(単位・会社・事業所・部門部署・作業者・承認)を実装する機能プロジェクト。`packages/features/CLAUDE.md` の[規則/仕様]を必ず適用する。
画面の参照元は `tools/gql_yaml2graphql/doc/page.md`、列は `source/views/{system,company}`、モデルは `lib/src/graphql` のクラスとする。

<!-- entity_gen:begin -->
## 実体の画面(生成)
台帳(テーブル/ツリー)と編集の画面は、`tools/entity_gen/gen.js` が `tools/open-design` の画面定義から生成する(定義・サンプル・表示名・モジュール・テスト)。
生成物は直接編集しない(再生成: リポジトリのルートで `node tools/entity_gen/gen.js`)。画面の作りは `packages/ui/entity_screens`、機能への組み込みは `feature_shared` の `EntityFeatureModule`。
専用の画面が必要な実体は、生成の対象から外して手書きする(`shared_master` の配送区分を参考にする)。

| 実体 | キー | 構造 | 項目数 | 参照先 |
|---|---|---|---|---|
| 会社情報 | `company` | テーブル構造 | 13 |  |
| 提供 | `provision` | 子の台帳(親: 会社情報) | 4 |  |
| 役割(役職) | `position` | 子の台帳(親: 会社情報) | 4 |  |
| 割当 | `assignment` | 子の台帳(親: 役割(役職)) | 5 | `staff`, `site`, `department` |
| 事業所 | `site` | テーブル構造 | 11 |  |
| 部署区分 | `deptkind` | テーブル構造 | 2 |  |
| 部署 | `department` | ツリー構造 | 5 | `site` |
| 部署区分の割当 | `departmentkind` | 子の台帳(親: 部署) | 1 | `deptkind` |
| 作業者 | `staff` | テーブル構造 | 8 |  |
| 担当者のアイコン | `stafficon` | 子の台帳(親: 作業者) | 3 |  |
| 作業者の力量 | `staffcapability` | 子の台帳(親: 作業者) | 3 | `capability` |
| 作業者の資格 | `stafflicense` | 子の台帳(親: 作業者) | 8 | `license` |
| 承認パターン | `approvalpattern` | テーブル構造 | 3 |  |
| アクセスパスの承認 | `accesspathapproval` | テーブル構造 | 3 | `accesspath` |
| 承認の範囲 | `approvalscope` | 子の台帳(親: 承認パターン) | 2 | `accesspathapproval` |
<!-- entity_gen:end -->










## 会社情報の概要の画面
`/e/company`(メニューの「会社情報」。メニューには、この 1 項目だけを出す)は、表ではなく、概要の画面(`lib/src/page/company_home_page.dart` の `CompanyHomePage`。`OrganizationModule.customListPage`)。会社の情報(DB の列: 名称・読み・略称・代表者名・ホームページ・所在地・電話・FAX・備考)・サマリ(作業者・事業所・部署・役職の件数。押すと一覧)・事業所のタイル・部署の構成・提供サービス・製品・承認(承認パターンへ)。事業所・部署・承認パターン・作業者・会社の編集は、ここから開く(各台帳は `/e/<キー>` のまま)。**項目は DB の列だけ**(画面案の「従業員の区分の内訳」「外部委託業者数」「顧客数」「代表者の役職」「事業所の種別・在籍人数」は、DB に列が無いため出さない)。文字列は `home:`(`lib/src/i18n/*.i18n.yaml` の、生成の印より上の手書きの部分)。

## 承認の範囲
承認の範囲(`approvalscope`。承認パターンの子の台帳。DB の `mstr_approval_scope_pattern`)は、**承認パターンを、どのアクセスパスの承認に使うか**の対応(アクセスパスの承認 + 備考)。画面案の段階・承認する役職・対象の組織・配下を含むか、は DB に列が無いため持たない(DB を優先)。参照先の「アクセスパスの承認」(`accesspathapproval`。DB の `info_access_path_approval`。名称・アクセスパス・備考)も実体として持ち、会社情報の概要の「承認」の下から開く。どちらも GraphQL 版の取得元(書き込みできる。`lib/src/graphql/approval_scope_repositories.dart` の `AccessPathApprovalRepository`・`ApprovalScopeRepository`。モデルは `approval_pattern.yaml` の `AccessPathApprovalLedgerPage*`・`ApprovalScopeLedgerPage*`)。アクセスパスの承認の名称は共通関数 `shared_appellation_save`(言語 `ja`)、アクセスパスは ID で参照する(`access_control` の `accesspath`)。削除は論理削除で、承認の範囲が使っているアクセスパスの承認は削除できない(使用中)。承認の範囲は、同じ承認パターンに同じアクセスパスの承認を重ねて登録できない(重複)。更新者つき。

## 作業者・アクセス権(Issue 20261123_0001)
1.  **作業者(`staff`。DB の `info_staff`)は書き込みできる**(`lib/src/graphql/staff_repository.dart` の `StaffRepository`。モデルは `staff.yaml` の `StaffLedgerPageEdit`・`StaffLedgerPageCreate`)。名称・読みは共通関数 `shared_appellation_save`(言語 `ja`。変わった項目だけ送る)、本体は登録・更新(変えた列だけ)・論理削除。会社は 1 社だけの前提で最初の会社。コードの重複(`info_staff_ix_code_active`)は、コード(`no`)の重複エラー。更新者つき。**作業者の登録は DB(担当者)が先**で、PocketBase のユーザーを作るのは別の操作: 作業者の台帳の行の操作「ユーザーを作成」(`OrganizationModule.handleRowAction`)から、管理者のユーザー作成の画面(`auth_files` の `AdminCreateUserDestination`。担当者の ID と氏名を渡す)へ進む。
1.  **アクセス権は、会社情報の概要の「アクセス権」から開く**(担当者のアクセス権 `staffaccesspermission`・部署のアクセス権 `deptaccesspath`・実効アクセス権 `effectiveaccesspath`。実体と取得元は `access_control` 機能が持ち、`EntityListDestination` で遷移する。画面の置き場は会社情報のグループ(利用者の採択))。

## 承認パターンの台帳と承認の段(GraphQL 版。Issue 20261122_0001)
1.  承認パターン(`approvalpattern`。DB の `mstr_approval_pattern`)の台帳は、`ApprovalPatternRepository`(`lib/src/graphql/approval_pattern_repository.dart`。`organizationRepositories` が組み込む)で読み書きする。名称・読みは共通関数 `shared_appellation_save`(言語 `ja`)で作り、返った ID を本体の create・update の `names` に渡す。削除は論理削除。モデルは `organization_model/gql/approval_pattern.yaml`(`ApprovalPatternLedgerPage` ほか)。
1.  承認パターンの編集画面の下に、承認の段が**子の表**として並ぶ(`OrganizationModule.editSection`。`feature_shared` の編集画面の差し込み口。`ApprovalStepsPage(embedded: true)`。新規のときは出さない)。ドラッグ並べ替え・追加・編集・削除は、下の専用の画面と同じ部品。
1.  承認の段(部署・役職・順位。DB の承認パターン明細 `mstr_approval_pattern_detail` + 承認 `mstr_approval`)は、台帳の行の操作「承認の段」(`RowAction(key: 'steps')`。`OrganizationModule.handleRowAction`)で開く専用の画面 `/organization/approval-steps?id=…&name=…`(`ApprovalStepsPage`。契約 `organization_api.dart` の `ApprovalStepsDestination`)で編集する。実体 `approver`(承認できる人)は、この画面に置き換えて廃止した(画面案の「承認できる人」(段ごとの担当者)は DB に表・列が無い)。
1.  段の表は `flgtable_lib`(`TableConfig.dragEnabled`)。**行をドラッグして並べ替える**と、順位(`mstr_approval.priority`)を 1 から振り直して保存する(変わった段だけを更新。`renumberSteps`)。表は、ソート・絞り込みをしていないあいだ、渡した元のリストへ並べ替えの結果を書き戻すため、ドロップのあとにそのリストの順で保存する。保存に失敗したときは、読み直して元の並びに戻し、知らせる。行のダブルクリック・長押しで部署・役職の変更・段の削除(確認つき)、「段を追加」で最後の順位の段を足す(役職は必須。部署は指定なしにできる)。
1.  段の取得元は `IApprovalStepsGateway`(`approvalStepsGatewayProvider`。既定はメモリ上。`pms_app` が `GraphqlApprovalStepsGateway` に差し替える)。追加は「呼称 → 承認 → 承認パターン明細」の順(別のトランザクション)。
1.  通信テストは `test/approval_pattern_server_test.dart`(「変更する」テストは、登録した承認パターン・段を最後に論理削除する。呼称の行は残る)。

## 標準の承認パターン
`/organization/approval-defaults`(`ApprovalDefaultsPage`。契約 `organization_api.dart` の `ApprovalDefaultsDestination`。会社情報の概要の「承認」の「標準の承認パターン」から開く)。登録が申請になる対象(文書・受注・発注・非計上発注・出荷オーダー・異常・処置・再発防止)ごとに、使う承認パターンを選ぶ。DB の `info_app` の対象ごとの列(`document_approval_pattern_id` など。`mstr_approval_pattern` への外部キー、NULL = 承認不要)を読み書きする。DB のトリガー(`trg_05_approval_request`)が、その対象のテーブルの登録で、この列から承認パターンを引く。
1.  「承認不要(設定しない)」を選ぶと NULL。文書(マニュアルなど)は承認パターンが必須(NOT NULL)のため、未設定のときは案内を出す(承認が要らないときは、段が無いパターンを選ぶ。標準は `07_dummy.sql` の 7)。選択肢に無い ID が設定されていても、消さずに「(一覧に無いパターン) ID」として残す。変更は「保存」で反映(未保存の帯・「保存済みに戻す」)。
1.  取得元は `IApprovalDefaultsGateway`(`approvalDefaultsGatewayProvider`。既定はメモリ上)。GraphQL 版(`GraphqlApprovalDefaultsGateway`。`organization_model` の `ApprovalDefaultsPage`・`ApprovalDefaultsPageEdit`・`ApprovalPatternOptionPage`)は、保存で 8 列をすべて送る(NULL にするには、キーを残したまま null を送る。省略すると変わらない)。更新者つき。アプリ(`pms_app` の `graphql_overrides.dart`)が差し込む。
1.  変えられる人は、画面のアクセス権(アクセスパス `/organization/approval-defaults`)で決まる。DB のトリガーでは管理者に限らない(`info_app.settings` とは別)。
1.  対象が増えたら、`info_app` に列を足し(`history_info_app` と履歴のトリガーも)、`approvalDefaultKinds` と文字列(`approvalDefaults:`)に足す。
1.  テスト: `test/approval_defaults_test.dart`(画面・取得元。サーバー不要)、`test/approval_defaults_server_test.dart`(検証用サーバー。「変更する」テストは、保存して読み直したあと元の値に戻す。管理者の資格情報で実行する。画面のテストとは別のファイル = Flutter のテスト環境は通信を拒否するため)。

## example と多言語
1.  ビジュアルテスト用に`example`(Windows 向け)を持つ。`flutter run -d windows`で起動し、`lib/main.dart`の`entries`に遷移先を足す(`packages/features/CLAUDE.md`の「機能プロジェクト共通」)。
2.  表示する文字列は`lib/src/i18n`の言語ファイル(Yaml)に置く。画面を作るときに`slang.yaml`と言語ファイルを追加する(`sales`・`shared_master`を参考にする)。idは`String`(UUID)で扱う。

## 取得元(GraphQL 版。読み取り専用)
`lib/src/graphql/organization_repositories.dart` の `organizationRepositories(GraphQLClient)` が、職員(`staff`)・事業所(`site`)・部署(`department`。ツリー)の取得元を作る。アプリ(`pms_app` の `graphql_overrides.dart`)が `entityRepositoryOverridesProvider` に渡すと、サンプルの代わりに使われる(`GRAPHQL_URL` を指定したときだけ)。
1.  読み取り専用: 実体を `viewOnly`・各項目 `readOnly` にし、保存・削除は `UnsupportedError`。名称・読み・略称は多言語の辞書で、言語コード `ja` の値を読む。部署の親は部署ツリー(`info_department_tree`)の親の部署 ID(親ごとの絞り込みはサーバー側に無く、取得した中から選ぶ)。事業所の住所は、画面の項目を DB の住所(`info_address`)の列に合わせた: 国・郵便番号・住所1・住所2・建物・電話番号・FAX(画面案の都道府県・市区町村は、DB に列が無いため、住所1 = 都道府県と市区町村、住所2 = 町名・番地・号に統合した。住所1・住所2・建物は呼称(多言語の辞書)で、言語コード `ja` の値)。ほかの実体(会社・提供・役職・割当・部署区分・力量・資格など)は、サンプルのまま(作業者・承認パターン・アクセスパスの承認・承認の範囲は書き込みできる。下の「作業者・アクセス権」「承認パターンの台帳と承認の段」)。
1.  **【入れ替え: 呼称の DB 関数】** 書き込みは、共通関数(`shared_appellation_save`・`shared_text_save`)で呼称・文章を作り、返った ID を本体のミューテーションに渡す形で、職員・事業所・部署の取得元の `save` を入れ替え、`viewOnly` を外す(`issue/202611.md#C_202611` の 2-1)。
1.  **事業所は書き込みできる**(2026-11-19。`site_repository.dart`。通信テスト `test/site_test.dart`)。事業所(`info_office`)と住所(`info_address`)は 1 対 1 の入れ子のミューテーション: 呼称(事業所の名称・読み・略称、住所の住所1・住所2・建物)は共通関数、住所は先に登録・更新して返った ID を事業所に渡す。更新は変えた項目だけ。住所の入力が無く、住所も無い事業所は、住所を作らない(あとから足せる)。会社(`info_company_id` は必須)は、1 社だけの前提で最初の会社。別のトランザクションのため、事業所の登録が失敗すると住所・呼称が孤児として残る(許容)。コードの重複(`info_office_ix_code_active`)は、コードの項目の重複エラー。削除は論理削除(住所は残す)。**部署は未実施**(`TreeCycleGuard` による循環の検査と、親の付け替えが要る)。作業者は実施済み(下の「作業者・アクセス権」)。
1.  更新者の履歴の ID: `lib/src/graphql/staff_history_lookup.dart` の `staffHistoryLookup(GraphQLClient)` が、担当者の最新の履歴の ID(`history_info_staff` の `revision` が最大の行。生成モデル `organization_model` の `StaffHistoryLatestPage`)を引く関数を作る。アプリが `current_user` の `CurrentUserHolder` の `lookupHistory` に渡す(履歴が無いときは null、通信の失敗は投げる)。テストは `test/staff_history_lookup_test.dart`(通信は差し替えた Link)。
1.  検証用 DB には事業所・部署のデータが無いため、通信テストは職員の値を確認し、事業所・部署は取得できる(空)ことだけを確認する。事業所・部署の値の対応は、データが入ってから確認する。

## 規則/仕様
1.  ディリクトリ/ファイル
    1.  生成結果のレポートは`doc/log`ディリクトリにファイル名`年月日_4桁ゼロ埋の番号.md`として保存する。
        1.  同じ年月日、同じ番号に対する追加変更は`年月日_4桁ゼロ埋の番号_add_1からの連番.md`として保存する。
    2.  画面イメージ(HTML)や使い方などは`doc/contents`に保存する。
    3.  最終的にこの`CLAUDE.md`へ統合される追加、変更の指示は`issue`ディリクトリに`年月日_4桁ゼロ埋の番号.md`として保存する。
        1.  つまり`生成結果のレポート`と連動する。
        2.  `CLAUDE.md`への統合も指示に含める。統合時、削除指示が無い限り`issue`ディリクトリ`doc/log`ディリクトリの中を削除しない。`CLAUDE.md`には変更や追加、削除であることについて記録しない(生成時に`issue`ディリクトリ`doc/log`ディリクトリを参照するため)。
2.  命名規則
    1.  ファイル名、クラス名など名前付けのルールはFlutterの規則、慣例に従う。
    2.  クラス名はデザインパターンがわかる、または意味が通る英語の名詞とする。ただし、`はい/いいえ`のような`isXxxx`などの`is/as/has`の慣例を優先する。
        1.  `Command`などデザインパターンのみの名前だと誤解や衝突を招くため、機能、動きの名詞化したものと組み合わせる。
    3.  プリフィクスにライブラリ名をつけない(BatonLibXXのような)。
3.  バレルファイルを使用する
    1.  バレルファイルにまとめ、このライブラリを使用する側は1行を読み込むだけで解決できるようにする。ただし、相互に関連が無い独立した機能の場合はバレルファイルを分けて、仕様側が機能に応じて選択できるようにする。ただし、ユーザーの使用体験を優先する。ライブラリ全体の機能が少ない(10以下)ときにインポートするファイルを分ける必要はない。
4.  インスタンスのJSON化
    1.  生成するこのライブラリのインターフェイス、クラスのインスタンスをJSONにコンバートできる。ただし、エラー追跡のためであり、現時点で機能を復元する目的では使用しない。
5.  ログを残す
    1.  ライブラリは実行したときのログを残す。ただし、このライブラリ側のエラーログだけを残し、機能毎のライブラリ側なのかを切り分け可能にするために、適切に選別する。
    2.  ロガーはRiverpodから提供され、アプリケーション全体をとおして同じ仕様のログ出力を行う。
6.  GOFデザインパターン
    1.  クラス名やファイル名にデザインパターンを含めない場合は、コメントに該当するパターン名を追加する。
    2.  必ずしもデザインパターンに割り当てる必要はない。

## データ・デザイン
1.  データの取得は`riverpod`をとおして`packages/foundation/data_strategist`を使用する。
2.  デザインは`tools/open-design`のHtml、テーブル・ツリーは`packages/ui/flgtable_lib`、列・フィールドは`model_providers の各モデルパッケージ`を参照する。
3.  評価結果に対する提案、問題/課題は`doc/log`に追加し、プロジェクト毎に解決する。

## mock_up との対応
配置は `legacy/fultter_main/mock_up/lib/contents` を参考にする(コードの流用はしない)。

1.  ディレクトリ: `lib/<区分>/` に画面ごとのファイルと `route/` を置く。階層は2階層(`lib/xxx/xxx`)を限度とする。
    | 区分 | ディレクトリ | ファイル(接頭辞は構造を表す) |
    |---|---|---|
    | 単位 | `lib/unit/` | `list_unit.dart`, `edit_unit.dart` |
    | 会社 | `lib/company/` | `info_company.dart`(閲覧), `edit_company.dart`, `edit_provision.dart`, `list_position.dart`, `edit_position.dart`, `edit_assign.dart` |
    | 事業所 | `lib/office/` | `list_office.dart`, `edit_office.dart` |
    | 部門・部署 | `lib/department/` | `list_department_category.dart`, `edit_department_category.dart`, `tree_department.dart`, `edit_department.dart`, `edit_department_tree.dart`, `select_department.dart` |
    | 作業者 | `lib/staff/` | `list_staff.dart`, `edit_staff.dart`, `edit_staff_capability.dart`, `edit_staff_license.dart` |
    | 承認 | `lib/approval/` | `list_approval.dart`, `edit_approval.dart`, `edit_approval_scope.dart`, `edit_approval_authority.dart` |
    各区分の `route/` にルート定義(`xxx_router.dart`)、区分の入口に `_xxx.dart` のバレルを置く。
2.  接頭辞: `list_`=台帳・リスト、`tree_`=体系、`edit_`=情報、`info_`=閲覧(構造非該当)、`select_`=選択フレーム。
3.  フレーム: マルチメインフレームは `StatefulNavigationShell` を body に取る(`ControllerContentsFrame` 相当)。シングル/選択は body を直接取る(`UnControlContentsFrame` 相当)。どちらも `PopScope(canPop: false)` で戻る操作を制御し、認証済みのときだけメニューを持つ。読み込み中は `OverlayIndicator` を重ねる。
4.  メニュー: モバイルはハンバーガーで開く Drawer、タブレットはアイコンのみ、PC は常時表示のサイドバー(mock_up は Drawer のみ)。メニュー項目は区分(単位/会社/事業所/部門・部署/作業者/承認)。
5.  新規作成: 台帳・体系の「新規」は FloatingActionButton で行う(ツールバーのボタンにしない)。
6.  レスポンシブ: セルは `ResponsiveCellLayout`(PC/タブレット/モバイルの flex)を使う。入力フォームは3分割(PC 3 / タブレット 3 / モバイル 1)を既定とし、住所や備考など長い項目は広いセルにする。
7.  グリッド: 台帳は一覧(grid_list 相当)、体系はツリー(grid_tree 相当・ドラッグ&ドロップ制御・フィルタ式・集計)を flgtable_lib から使う。
8.  mock_up との差異: 役職は mock_up では独立した一覧だが、ここでは `page.md` に従い会社情報の内部(明細)に置く。承認・単位は mock_up に無いので同じ接頭辞規則で新設する。

## 構成
1.  レスポンシブは view_responsiveness(モバイル/タブレット/PC)、色・サイズは theme_lib を使う。
2.  すべてマルチメインフレーム(タイトルバー、サイドバー、メインフレーム)。ただし部署項目[DepartmentReadFields]は選択フレーム。
3.  ラベルは slang(riverpod 注入、日本語主)。列ラベルは `schema.graphql` のコメント。不足分は推論し、仮のものは `doc/log` に残す。
4.  更新者・更新日はイミュータブルで編集不可。削除は論理削除(`remove`)。台帳の既定絞り込みは `remove = false`。
5.  台帳の1行クリックで情報(編集構造)へ遷移する。明細は親の情報ページの部品であり独立ページではない。
6.  baton_lib の `Destination` で遷移し、機能間は他機能の `xxx_api.dart`(契約だけのバレル)の型だけに依存する。

## 画面一覧(ルート接頭辞 `/organization`)
| 区分 | 画面[ページID] | 構造 | ルート |
|---|---|---|---|
| 単位 | 単位台帳[UnitPage] | テーブル | `/unit` |
| | 単位情報[UnitPageEdit] | 編集 | `/unit/:id` |
| 会社 | 会社閲覧[CompanyPage] | 構造非該当(基本情報+事業所リスト+従業員数+提供項目[ProvisionPage]) | `/company` |
| | 会社情報[CompanyPageEdit] | 編集(提供リスト、提供情報[ProvisionPageEdit]、役職リスト[PositionPage]、役職情報[PositionPageEdit]、役職割当明細[AssignPage]、役職割当情報[AssignPageEdit]を内包) | `/company/edit` |
| 事業所 | 事業所台帳[OfficePage] / 事業所情報[OfficePageEdit] | テーブル / 編集 | `/office`, `/office/:id` |
| 部門・部署 | 部署区分台帳[DepartmentCategoryPage] / 情報[DepartmentCategoryPageEdit] | テーブル / 編集 | `/department/category`, `.../:id` |
| | 部署体系[DepartmentPage] | ツリー(遅延展開) | `/department` |
| | 部署情報[DepartmentPageEdit](部署区分明細[DepartmentKindReadFields]、割当情報[DepartmentKindEditFields]を内包) | 編集 | `/department/:id` |
| | 部署体系情報[DepartmentTreePageEdit] | 編集(親の付け替え D&D) | `/department/tree/:id` |
| | 部署項目[DepartmentReadFields] | 選択フレーム | `/department/select` |
| 作業者 | 作業者台帳[StaffPage] / 情報[StaffPageEdit] | テーブル / 編集 | `/staff`, `/staff/:id` |
| | 作業者力量明細[StaffCapabilityPage] / 情報[StaffCapabilityPageEdit,StaffCapabilityEditFields] | リスト / 編集 | 作業者情報内 |
| | 作業者資格明細[StaffHeldLicensePage] / 情報[StaffHeldLicensePageEdit,StaffLicenseEditFields] | リスト / 編集 | 作業者情報内 |
| 承認 | 承認パターン台帳[ApprovalOperationPage] / 情報[ApprovalOperationPageEdit] | テーブル / 編集 |
| | 承認者明細[ApprovalReadFields] / 承認権限情報[ApprovalEditFields](`mstr_approval`: 部署・役職・優先順位・名称) | 承認パターンの子の台帳 / 編集 | `/approval`, `/approval/:id` |

## 明細の操作
追加=既存子の割り当て(新規作成は子の情報へ遷移)、削除=解除または論理削除、順の変更(`sequence`)。削除方式と順は `page.md` の明細タグに従う。順を変更・追加・削除したら同じ親の `sequence` を1からの連番に振り直す。

## 画面イメージ
`doc/contents/organization_screens.html`(PC/タブレット/モバイルの切り替え付き)。実装はこのHTMLを基に `issue/` へ追加・変更をまとめてから行う。

## 契約の公開
他の機能・アプリに公開する遷移先・命令の型は、別パッケージ `organization_api` を作らず、`lib/organization_api.dart`(契約だけのバレル)から公開する。実装の入口 `lib/organization.dart` は `OrganizationModule` だけを公開し、アプリだけが読み込む。

## テスト
1.  共通の規則は`packages/features/CLAUDE.md`の「テスト」に従う。
2.  GraphQLで取得する(従業員数の元`StaffCountMetricSource`)。通信テストは`test/staff_count_connection_test.dart`(検証用サーバー+代役サーバーで遅延・切断・認証)。取得元の単体テストは`RecordingDataRepository`(`test/staff_count_metric_source_test.dart`)。
3.  サーバーを使うテストの`dart_test.yaml`に`server`タグの宣言がある。


## 規則: プロジェクト間をまたぐ指示
指示や実装が、プロジェクト(アプリ・ライブラリ)をまたいで行われるときの`issue`・`doc/log`の扱い。
1.  指示をしたプロジェクト
    1.  `doc/log`に、指示の内容・指示した先のプロジェクト・実施した結果を記録する。
2.  指示を受けたプロジェクト
    1.  指示の内容と、指示をしたプロジェクトを`issue`に追加する。
    2.  実施した結果を`doc/log`に記録する。

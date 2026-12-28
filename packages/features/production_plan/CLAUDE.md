# production_plan

生産計画 機能の実装(画面・ルート・ハンドラ)。`packages/features/CLAUDE.md` の[規則/仕様]を必ず適用する。
デザインは `tools/open-design` の Html のトップメニュー「生産計画」に従う(`pms_design.md` の該当章を参照)。
契約(遷移先・命令の型)が他の機能から必要になったら、`lib/production_plan_api.dart` に公開する(別パッケージ `production_plan_api` は作らない)。

## 画面(Html のメニュー)
1.  資材所要量計画: 資材計画台帳
2.  充当計画: 生産引当予約 / 購買引当予約
3.  工程計画: 品目工程台帳
4.  資材所要計算(MRP): `MrpDestination` → `/mrp`。メニューは「生産計画」の子項目。
    1.  「再MRPとして実行する」(チェックなしは受注MRP=`p_mode` 1、ありは再MRP=2)と「MRPを実行」。実行前に確認ダイアログで警告(処理が重い・影響が広範囲で他のユーザーにも及ぶ・再MRPはさらに大きい・実行中は操作も中断もできない)を出し、「実行する」を押したときだけ実行する。
    2.  実行中は画面全体の操作と戻る操作を無効にし(`busyProvider`)、「計算中」と経過時間を出す。
    3.  成功したら「MRPが成功しました」のお知らせ(実行日時・受注MRPか再MRPか・提案件数・要判断件数・遅れ件数)と、結果の表(対象・動き・判断を、列の名前にチェックで出す。品目コード・品目名・数量・在庫引当・必要日・発注日・着手日・納期・遅れ・メッセージ。判断(要判断・採用・却下・情報)での絞り込み・並べ替え・検索)を出す。提案の種類(文字列)・判断(整数)のコード値は持たず、DB のビュー `v_mrp_suggestion` の boolean の列を使う(`MrpSuggestion` の `isPurchase`・`isNew`・`undecided` など)。
    4.  失敗したら、エラーコードに関わらず「しばらく時間をおいて、もう一度実行してください」を出し、エラーコード(想定: 57014=タイムアウト、MRP00=引数エラー)を小さく添える。失敗後は操作が元に戻り、再実行できる。
    5.  実行は窓口(`IMrpGateway`、`mrpGatewayProvider`)で行う。実体は `GraphqlMrpGateway`(`lib/src/mrp/graphql_mrp_gateway.dart`。メソッド `mrpExecute` で計算し、`MrpSuggestionPage`(ビュー `v_mrp_suggestion`)で実行の提案を読む)で、アプリが `GraphQLClient` と品目名の言語(`languageCodeId`)を渡して差し込む。既定は実体なし(失敗にする)。実行者は `mrpStaffIdProvider`。失敗のコードは、サーバーの SQLSTATE(`MRP00` など。PostGraphile の `--extended-errors errcode` が付ける `extensions.exception.errcode`)、通信の制限時間 `57014`、認証エラー `HTTP_<ステータス>`、それ以外の通信の失敗 `NETWORK`。
    6.  通信テストは `test/graphql_mrp_gateway_test.dart`。検証用サーバーでは提案の読み込みだけ(`mrpExecute` はデータを変更するため実行しない)、実行・通信の異常は代役サーバーで確認する。
    7.  **手続き(調査 → 評価 → 判断 → 確定・破棄)**。MRP は重いため、利用者が押して実行する(受注の決定などで自動では起動しない。新しい受注は、次の受注MRP(`p_mode` 1)で、まだ計画していない受注として自動で対象になる)。画面は、次の順で進める。窓口 `IMrpGateway` の操作は、DB の関数 1 つに 1 対 1 に対応し、状態は DB の実行(`trans_mrp_run`。ビュー `v_mrp_run` の `is_calculated`・`is_committed`)が持つ。
        1.  調査(`check` = `mrp_check_items`。読み取りだけ): 品目のマスタの不備を調べる。MRP は、不備があっても実行でき(MRP の中で同じ検査をして「マスタ不備」の提案を出す)、これは早めに気づいて直すための確認。文は DB が持つ(画面で組み立てない)。重大度は並べ替えだけに使う。
        1.  評価: 「MRPを実行」(`execute` = `mrp_execute`。要判断が無ければ、そのまま確定する)、または「計算して確認する」(`calculate` = `mrp_run`。計算だけで、計画データは変わらない)。結果は「確定待ち」(`MrpRunResult.awaitingCommit`)になる。新しく計算すると、前の確定待ちは失効する。
        1.  判断(`decide` = `mrp_set_decision`): 表示中(検索・判断で絞った)の要判断の提案を、まとめて採用・却下する。画面は状態の値を持たず、`p_decision` の引数(採用 1・却下 2)にだけ使う。要判断が残る間は、「確定する」を押せない。
        1.  確定・破棄: 確定(`commit` = `mrp_commit`。採用された提案を計画データに反映する)、「要判断を却下して確定」(`p_force`。要判断を却下として確定し、計算後のデータ更新の確認も省く)、破棄(`discard` = `mrp_discard`。計画データは変わらない)。いずれも確認のダイアログを出す。確定の失敗は、`MRP01`(要判断が残っている)・`MRP03`(計算のあとにデータが更新された・失効した・確定済み)ごとに、取れる対応が分かる文を出す。
        1.  前回の計算で確定も破棄もしていない実行(`openRun`。`v_mrp_run` の `is_calculated`)は、画面を開いたときに引き継ぐ。
        1.  再MRP: 「再MRPとして実行する」のチェックで、受注MRP(`p_mode` 1)と切り替える。再MRP のときは、対象の受注明細を指定できる(`p_order_detail_ids`。指定すると、その受注明細と、その下位の資材計画だけを作り直す。指定しないときは、すべての需要)。受注明細は、受注明細の台帳を選択の画面(`EntityPickerDestination('orderdetail')`。機能同士が依存しない CommandBus)で開いて選ぶ。ほかの機能からは、`MrpDestination(redo: true, orderDetailIds: […])`(パスは `/mrp?redo=1&od=<id>,<id>`)で、対象つきで開ける。受注MRP のときは、受注明細を指定できない(指定しても使わない)。調査・評価・判断・確定・破棄は、受注MRP と共通。
        1.  `mrp_equipment_load`(設備の確定済みの負荷)・`mrp_check_order_import`(取り込み前の確認)は、この手続きに使わず、どちらも削除した。設備の空きの調査は、`mrp_run` の内部で行い、結果は `trans_mrp_load`(`MrpLoadPage`)に残る。
        1.  `mrp_purge`(破棄・失効して 30 日を過ぎた実行の削除)は、`mrp_run` の中で、新規 MRP(`p_mode` 1)のときだけ呼ぶ(失敗しても MRP は続ける)。画面は呼ばない。

## 参照するモデル
`packages/model_providers/*_model/gql/` の次を列・フィールドの参照元とし、モデルは `lib/src/graphql` のクラスを使う。
+  `production/plan.yaml`

## 実装の指針
1.  `ProductionPlanModule`(`lib/src/production_plan_module.dart`)は、実体の画面(生成。`ProductionPlanEntityModule`)と資材所要計算(`lib/src/mrp/`)を束ねる(Composite)。公開は `lib/production_plan.dart` のバレルから、`ProductionPlanModule` と MRP の窓口の型。遷移先は `lib/production_plan_api.dart`。アプリは `lib/app.dart` の `featureModules` に1行足して組み込む。
2.  データの取得は`riverpod`をとおして`packages/foundation/data_strategist`を使用する(取得元は `IDataRepository` を拡張し、Provider で差し替え可能にする)。`sales` の `lib/src/customer/customer_repository.dart` / `customers_provider.dart` を参考にする。
3.  テーブル構造・ツリー構造は`packages/ui/flgtable_lib`、色・サイズは`theme_lib`、レスポンシブは`view_responsiveness`を使用する。必要になった時点で pubspec に足す。
4.  ログは `logger_provider` の `loggerProvider` を `ref` から直接取得し、この機能が発生元のエラーだけを出す。
5.  ラベルは slang で多言語化し、列名は `schema.graphql` のコメントを使う。推論・仮置きしたラベルは `doc/log` に残す。

## 生産指示(1 つの生産品目の明細。編集する計画)
資材計画(`resplan`。名前は「生産指示」)1 件 = 生産する 1 つの品目。編集画面の下に、その品目の**生産計画(`opsplan`)と、それぞれの作業指示(`workplan`。作業・工程順・開始・完了)**を出す(`ProductionOrderSection`。`editSection`)。
1.  作業指示の行は、ドラッグで並べ替えられる。工程順(`sequence`)を 1 から振り直し、変わった行だけ保存する(失敗したら、読み直して元に戻す)。行を押すと作業指示の編集、「作業指示を追加」でその生産計画に足す。
1.  **閲覧のみの画面(「〜照会」)は含めない**。生産指示は編集する計画だけ(資材所要計算の結果・充足・マスタ不備などは、別の照会の画面)。
1.  取得元: 作業指示の GraphQL 版(`_WorkPlanRepository`)は、生産計画ごとの読み込み(有効な作業実績の件数 `record_count` = `v_work_plan_work_record_count` の `enable_count` を含む)と、登録済みの作業指示の開始・完了・備考の更新。**並べ替え・差し替えは DB の関数**(`IWorkPlanOrdering`。`work_plan_reorder`・`work_plan_replace`。1 回の呼び出し = 1 トランザクション。errcode は `WorkPlanOrderError` の種類にする)。**追加は DB の関数**(`IWorkPlanOrdering.add` = `work_plan_add`。工程順の最後に足し、版を 1 つ上げる。作業指示の編集画面の新規の保存が呼ぶ。打ち切り済みの生産計画は `OPR03`)。削除(論理削除)は、実績のある作業指示を DB が止める(`OPR03`)。
1.  **生産指示の新規登録**(最上位の資材計画。親の生産計画が無いとき)は DB の関数 `production_order_register`(資材計画・生産計画・作業指示を 1 トランザクションで作る。品目は需要の元の品目。`p_from_pattern` で品目の工程パターン(品目の工程の作業)を標準時間つきの作業指示にする。資材計画の新規保存はこれを指定して呼ぶ)。**需要の元は受注明細か非計上明細のどちらか 1 つが必須**(どちらも無いと `OPR02`。元の無い資材計画は MRP が安全在庫の枠と読むため)。全部キャンセル済みの受注明細は `OPR03`。打ち切った生産を続けるときは、打ち切りを戻さず、同じ受注明細・非計上明細に付けて新しく登録する(MRP は受注明細の最新の最上位の資材計画を使い、前のものは履歴として残る)。決定の経緯は `doc/log/20261209_0003.md`。
1.  **読み取り専用の行**: 作業実績がある作業指示(`record_count` が 1 以上)は、鍵の表示・ドラッグで動かせない・差し替えできない・行を押すと閲覧だけ(理由の表示)。位置が変わる並べ替えは、呼ばずにエラー(DB も止める)。
1.  **差し替え**(「作業を差し替え」): 作業を選び、新しい作業指示(新しい symbol)に差し替える。変更前の行は論理削除で残り、生産計画の版(`revision`。作業指示書の版)が上がる。版は、生産計画のカードに「作業指示書 第 N 版」で出す。生産計画(`opsplan`)の定義にも、読み取り専用の項目 `revision`(作業指示書の版)を持たせ、生産計画のレコードレポートに印字できる(印刷した版の比較は未実施。帳票の出力の記録 `packages/features/report/issue/20261209_0001.md`)。
1.  サンプル(メモリ上)の取得元(`InMemoryWorkPlanRepository`)も、同じ規則で並べ替え・差し替えができる。
1.  **DB の保護**: 有効な作業実績がある作業指示は、作業・工程順・生産計画の変更と削除を、DB のトリガー(`trg_00_work_plan_record_guard`。`OPR03`)が止める。日程・設備・外注・備考は、MRP の再計画のため止めない。工程順の入れ替えは DB 関数 `work_plan_reorder`(1 トランザクション。実績のある作業指示は動かせない)。画面は、読み取り専用の判定にビューの値(`v_work_plan_work_record_count` の `enable_count`)を使う(画面で数えない)。調査と決定は `doc/log/20261202_0001.md`・`20261202_0001_add_1.md`。
1.  決定の経緯は `issue/202612.md#20261201_0004`・`issue/202612.md#20261202_0001`。

## 資材所要計算の結果(読み取り専用)
資材所要計算の結果は、読み取り専用(`viewOnly`)の台帳として「生産計画」のメニューに出す: 要判断の提案(`mrppending`。ビュー `v_mrp_suggestion` の `run_open` かつ `undecided` で絞る。対象・動きは boolean の列。置き換え前は `v_mrp_pending_suggestion`)、発注予定(`mrppurchase`、`v_mrp_purchase_plan`)、マスタ不備(`mrpissue`、`v_mrp_master_issue`)、資材計画の充足状況(`mrpcoverage`、`v_resource_plan_coverage`)。資材所要計算の画面の結果の表には、提案の `symbol` の列がある。

<!-- entity_gen:begin -->
## 実体の画面(生成)
台帳(テーブル/ツリー)と編集の画面は、`tools/entity_gen/gen.js` が `tools/open-design` の画面定義から生成する(定義・サンプル・表示名・モジュール・テスト)。
生成物は直接編集しない(再生成: リポジトリのルートで `node tools/entity_gen/gen.js`)。画面の作りは `packages/ui/entity_screens`、機能への組み込みは `feature_shared` の `EntityFeatureModule`。
専用の画面が必要な実体は、生成の対象から外して手書きする(`shared_master` の配送区分を参考にする)。

| 実体 | キー | 構造 | 項目数 | 参照先 |
|---|---|---|---|---|
| 資材計画 | `resplan` | テーブル構造 | 10 | `orderdetail`, `unrecdetail`, `item`, `opsplan` |
| 生産計画 | `opsplan` | 子の台帳(親: 資材計画) | 5 |  |
| 生産計画明細 | `workplan` | 子の台帳(親: 生産計画) | 7 | `task`, `purdetail` |
| 生産引き当て予約 | `prodrez` | テーブル構造 | 2 | `workplan` |
| 購買引き当て予約 | `purrez` | テーブル構造 | 2 | `purdetail` |
| 要判断の提案 | `mrppending` | テーブル構造 | 18 | `item` |
| 発注予定 | `mrppurchase` | テーブル構造 | 8 | `supplier` |
| マスタ不備 | `mrpissue` | テーブル構造 | 5 | `item` |
| 資材計画の充足状況 | `mrpcoverage` | テーブル構造 | 8 | `item` |
| 引当予約 | `stockrez` | テーブル構造(読み取り専用) | 11 | `item`, `purdetail`, `workplan` |
<!-- entity_gen:end -->














## 取得元(GraphQL 版)
要判断の提案(`mrppending`)・発注予定(`mrppurchase`。最新の MRP の実行の分)・マスタ不備(`mrpissue`)・資材計画の充足状況(`mrpcoverage`)は、実際の取得元(読み取り専用)と、生産引当予約(`prodrez`)・購買引当予約(`purrez`)の読み込み(親なしの `ProductRezLedgerPage`・`PurchaseRezLedgerPage`)を持つ。この 2 つは読み取り専用の定義(`viewOnly`。新規・保存・削除を出さない): 引当予約の親(購買引当・生産引当)は、MRP の確定(DB の関数 `mrp_commit`)が作るため、画面からは書かない。引当予約(`stockrez`)は、手で作らない(MRP が作る)読み取り専用の台帳(`viewOnly`)で、取得元は DB のビュー `v_inventory_request`(`InventoryReservePage`。1 行 = 引当予約。引当元は boolean の列 `from_purchase`・`from_production`、引当済みは `applied`。品目・発注明細・作業指示・ロットの symbol を持つ)。手動の予約の操作(`reserve`)は、生産計画・発注明細・在庫状況のどの行の操作にも無い。
`lib/src/graphql/production_plan_repositories.dart` の `productionPlanRepositories(GraphQLClient, {AuditUserSource? auditUser})` が、資材計画(`resplan`)・生産計画(`opsplan`)の取得元を作る。アプリ(`pms_app` の `graphql_overrides.dart`)が `entityRepositoryOverridesProvider` に渡すと、サンプルの代わりに使われる(`GRAPHQL_URL` を指定したときだけ)。
1.  書き込み: 資材計画・生産計画は、登録・更新・削除(論理削除。`remove = true`)ができる。履歴ID+IDの参照(品目)は、画面の ID から最新の履歴(`revision` が最大)を引いて送る。更新者(`update_user_id`・`update_user_history_id`)は、ログイン中の担当者(アプリの認証のセッションの担当者の ID と、その最新の履歴の ID。`pms_graphql` の `AuditUserResolver`)を、アプリが `auditUser` として渡し、登録・更新・論理削除で送る(渡されていない・ログインしていないときは送らない)。必須・数値・日付の検証は取得元が行い、`EntityValidationException` で返す。キャンセル・停止・打ち切り・残など操作の DB 関数やビューで決まる項目は読み取り専用で、ここから書かない。
1.  生産計画は、停止・打ち切りを読み取り専用の項目で持つ。停止・打ち切りの操作は、DB の関数(`operations_plan_set_stop`・`operations_plan_discontinue`)で行い、画面は別に作る。
1.  生産計画の行の操作(停止・再開・打ち切り)は、生産指示の編集画面の生産計画のカード(`ProductionOrderSection`)の「操作」メニューから行う(生産計画は台帳・表の中の表に出ないため)。出し分けは状態の列(`stop`・`discontinue`)で決め、開く先の実体は `plan_change` が持つ(`plan_change/CLAUDE.md` の「発注明細・生産計画の操作」)。取得元の定義の作り直しは、`rowActions` を引き継ぐ。
1.  実体の定義(項目・表示名)は、DB に合わせて生成する(`tools/open-design/tools/gen-schema.js` が、`packages/model_providers` の YAML と `06_cteate_test.sql` から画面案を生成し、`tools/entity_gen/gen.js` が各機能の定義にする)。顧客・発注先・品目などの履歴ID+IDの参照は、IDの項目(`stakeholder_id`・`item_id`)として定義に入る。キャンセル数量・停止・打ち切り・残など、操作の DB 関数や DB のビューで決まる項目は、`gen.js` の `FIELD_ADDITIONS` が読み取り専用の項目として足す。生成物は直接編集しない。
1.  生成された型は、この中だけで使い、外へ出さない。抽出条件・並び順は無視する(絞り込みと並べ替えはテーブル側)。言語コード `ja` の ID は、最初の1回だけ引く。
## example と多言語
1.  ビジュアルテスト用に`example`(Windows 向け)を持つ。`flutter run -d windows`で起動し、`lib/main.dart`の`entries`に遷移先を足す(`packages/features/CLAUDE.md`の「機能プロジェクト共通」)。
2.  表示する文字列は`lib/src/i18n`の言語ファイル(Yaml)に置く。画面を作るときに`slang.yaml`と言語ファイルを追加する(`sales`・`shared_master`を参考にする)。idは`String`(UUID)で扱う。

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

## テスト
1.  共通の規則は`packages/features/CLAUDE.md`の「テスト」に従う。
2.  取得元(GraphQL 版)の通信テストは `test/production_plan_connection_test.dart`(検証用サーバー。読み取りに加え、資材計画・生産計画の登録・更新・削除を行い、後始末で論理削除する。更新者の記録(更新者を渡さない取得元で登録した行を、渡す取得元で更新・論理削除すると記録される)も確認する。一般ユーザーの資格情報を渡して実行する。`packages/infra/data_test_harness/CLAUDE.md`)。`dart_test.yaml` に `server` タグを宣言してある。
3.  サンプル(メモリ上)の取得元の単体テストは `RecordingDataRepository` で差し替える。


## 規則: プロジェクト間をまたぐ指示
指示や実装が、プロジェクト(アプリ・ライブラリ)をまたいで行われるときの`issue`・`doc/log`の扱い。
1.  指示をしたプロジェクト
    1.  `doc/log`に、指示の内容・指示した先のプロジェクト・実施した結果を記録する。
2.  指示を受けたプロジェクト
    1.  指示の内容と、指示をしたプロジェクトを`issue`に追加する。
    2.  実施した結果を`doc/log`に記録する。

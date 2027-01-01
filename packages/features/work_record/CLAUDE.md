# work_record

作業実績 機能の実装(画面・ルート・ハンドラ)。`packages/features/CLAUDE.md` の[規則/仕様]を必ず適用する。
デザインは `tools/open-design` の Html のトップメニュー「作業実績」に従う(`pms_design.md` の該当章を参照)。
契約(遷移先・命令の型)が他の機能から必要になったら、`lib/work_record_api.dart` に公開する(別パッケージ `work_record_api` は作らない)。

## 画面(Html のメニュー)
1.  コンテナ: コンテナ体系 [ツリー構造]
2.  購入受入: 受入登録 / コンテナへの投入
3.  成績書: 成績書台帳
4.  引当実績: 引当実績台帳 / 投入台帳
5.  作業実績: 作業実績台帳 / 投入台帳 / 成績書台帳

## 参照するモデル
`packages/model_providers/*_model/gql/` の次を列・フィールドの参照元とし、モデルは `lib/src/graphql` のクラスを使う。
+  `work/work_record.yaml`(購入受入は `purchase/purchase.yaml` も参照)

## 実装の指針
1.  `XxxModule implements FeatureModule` を `lib/src/work_record_module.dart` に置き、公開は `lib/work_record.dart` のバレルから `WorkRecordModule` だけにする。アプリは `lib/app.dart` の `featureModules` に1行足して組み込む。
2.  データの取得は`riverpod`をとおして`packages/foundation/data_strategist`を使用する(取得元は `IDataRepository` を拡張し、Provider で差し替え可能にする)。`sales` の `lib/src/customer/customer_repository.dart` / `customers_provider.dart` を参考にする。
3.  テーブル構造・ツリー構造は`packages/ui/flgtable_lib`、色・サイズは`theme_lib`、レスポンシブは`view_responsiveness`を使用する。必要になった時点で pubspec に足す。
4.  ログは `logger_provider` の `loggerProvider` を `ref` から直接取得し、この機能が発生元のエラーだけを出す。
5.  ラベルは slang で多言語化し、列名は `schema.graphql` のコメントを使う。推論・仮置きしたラベルは `doc/log` に残す。

## 実績登録(`/wr`。メニューの先頭。`WorkRegisterDestination`)
生産計画(工程計画)が中心の画面(画面案 `pms_design.md` の 6.5)。`lib/src/register/`: `register_page.dart`(画面)・`register_dialogs.dart`(開始・終了・登録結果のダイアログ)・`container_picker_page.dart`(コンテナの選択)・`register_gateway.dart`(取得元の窓口 `IWorkRegisterGateway`。既定は `InMemoryWorkRegisterGateway`)。
1.  **表の中の表**: 生産計画の表(`flgtable_lib` の `FlgTable`)の子の表に、工程計画明細を出す(別の表に分けない)。明細の行に、対になる実績(回数・担当者・コンテナ・開始・完了の最新)と、ボタン(開始・探して開始・終了・実績)を置く。子の表は 1 階層までのため、実績の履歴は「実績」ボタンのダイアログに出す。**計画と明細は変更も追加もできない**。登録できるのは実績だけ。
1.  **開始**(ダイアログ 1 つ。既定のままなら「開始(コンテナ払出)」を 1 回押すだけ): 担当者(前回の担当者)・開始数量(既定は取り出せる最大 = コンテナの在庫と計画の残りの小さい方。−/＋・全量・数字入力)・取り出すコンテナ。コンテナの既定は、引当があるものを優先し、次に、最初の工程は同じ注文に紐づく材料が入ったコンテナ、2 工程目以降は同じ生産計画で前工程の完了品を入庫したコンテナ(数量の多い順)。
1.  **コンテナの検索・選択**: 「コンテナを変更・検索」「探して開始」で、コンテナの選択画面(`entity_screens` の台帳の画面 `EntityListPage`。行をダブルクリックで選ぶ)へ移る。生産計画の明細を引数にして、材料・仕掛り(前工程の完了品)のコンテナを検索する。取り出せないコンテナも理由つきで並べ、選べない。
1.  **終了**: 完了数量(既定は取り出した数量)と払出先のコンテナ(既定は払出元)。完了数量が取り出した数量より少ないときは、意図的(理由を選ぶ。差を払出元へ返す。次の開始は引継ぎ)か、不適合(工程異常。数量・理由・コンテナ。満たない差は払出元へ返す)かを選ぶ。取り出した数量を超える完了数量は登録できない。
1.  **登録結果**: 登録できたら、DB の更新結果(実績番号・払い出した数量とコンテナ・工程異常の番号・返却・工程の完了・更新件数)をダイアログに出し、表を再読み込みする。失敗したときは理由を出し、入力を残して再試行できる。
1.  **ダイアログの幅**: ボタンの文字がはみ出さないように、最大 760 で画面の幅に合わせ、ボタンは 1 行の文字で、並びきらないときは折り返す(`RegisterDialogFrame`)。
1.  状態(未着手・実施中・完了)は、列挙型にせず、完了(DB の判定)・終了していない実績の有無から出す(R1)。
1.  **取得元**: 既定はサンプル(メモリ上。`InMemoryWorkRegisterGateway`)。`pms_app` は、GraphQL の接続先があるとき `GraphqlWorkRegisterGateway`(`lib/src/graphql/graphql_register_gateway.dart`)に差し替える(`workRegisterGatewayProvider`)。読み込みは、生産計画(`trans_operations_plan`)・工程計画明細(`trans_work_plan`。残り・実施中・登録できるかは DB のビュー `v_register_target` の列)・作業実績・取り出した数量(作業実績につないだ払出の − の行)・不適合の数量(工程異常)。登録は DB 関数: 開始 = `work_record_start`、終了 = `inspection_register`(`work_record_model` の `register.yaml`)。理由(不合格・意図的な差)は自由な文(マスタを足さない。決定 2026-11-20)。**制限**: コンテナの候補は取り出せるロット(`v_visiter_issuable`)から作り、最初の工程は「生産計画の品目とは別の品目(材料)のロット」、2 工程目以降は「前の工程の作業実績が入庫したロット」(同じ注文の材料への絞り込み・引当の優先・分割や移動したロットのたどりは未対応)。コンテナの在庫数は、取り出せるロットの合計(開始はコンテナを渡し、DB 関数 `work_record_start` が複数のロットから払い出す)。引継ぎは DB に列が無く、常に false。通信テスト `test/register_connection_test.dart`(読み取りだけ。登録は DB の検査 `tools/docker/postgresql/test/20261120_0001_register_tests.sql` で確認)。
1.  モジュール(`work_record_module.dart`)の `routes`・`locationOf`・`menuEntries` は手書き。`node tools/entity_gen/gen.js` で上書きされたら `git checkout` で戻す。

## ビジター品目(読み取り専用)
MRP のビジター品目(`mrpvisiter`、`v_mrp_visiter_item`)は、読み取り専用(`viewOnly`)の台帳として出す。項目は品目・品目数・完了・数量。

## 選択用の実体(作業実績・ロット。手書き)
異常の登録(`quality`。Issue 20261123_0001 C-1)などで、対象の作業実績・ロットを選ぶための、読み取り専用の台帳(`lib/src/pick/pick_definitions.dart`。`inMenu: false`)。**キーは契約**: 作業実績 `workrecpick`・ロット `lotpick`(他の機能は `EntityPickerDestination` でキーだけで選ぶ)。表示は シンボル + 数量(先頭から文字・数値の 2 つ)。取得元(`lib/src/graphql/pick_repositories.dart`。`work_record_model` の `WorkRecordPickPage`・`LotPickPage`。軽い読み取り)は、作業実績 = `trans_work_record`、ロット = `trans_visiter` の数量が正で、調整でない行。生成の対象外で、モジュールが生成された定義に足す(`workRecordDefinitions` + `pickDefinitions`)。名称は手書きの文字(`pick`。ja・en)を `ExtraFieldLabels` で足す。アクセスパスは `/e/workrecpick`・`/e/lotpick`。

<!-- entity_gen:begin -->
## 実体の画面(生成)
台帳(テーブル/ツリー)と編集の画面は、`tools/entity_gen/gen.js` が `tools/open-design` の画面定義から生成する(定義・サンプル・表示名・モジュール・テスト)。
生成物は直接編集しない(再生成: リポジトリのルートで `node tools/entity_gen/gen.js`)。画面の作りは `packages/ui/entity_screens`、機能への組み込みは `feature_shared` の `EntityFeatureModule`。
専用の画面が必要な実体は、生成の対象から外して手書きする(`shared_master` の配送区分を参考にする)。

| 実体 | キー | 構造 | 項目数 | 参照先 |
|---|---|---|---|---|
| コンテナ | `container` | ツリー構造 | 3 |  |
| 引き当て | `invapply` | テーブル構造 | 4 | `invreq`, `staff` |
| 引き当て予約 | `invreq` | テーブル構造 | 8 | `purrez`, `prodrez`, `resplan`, `staff` |
| 成績書 | `certificate` | テーブル構造 | 5 |  |
| 作業実績 | `workrec` | テーブル構造 | 7 | `workplan`, `staff` |
| 作業成績書 | `wrcert` | 子の台帳(親: 作業実績) | 2 | `certificate` |
| ビジター品目照会 | `mrpvisiter` | テーブル構造 | 4 | `item` |
| 在庫状況照会 | `stockstatus` | テーブル構造 | 7 | `location`, `container`, `item` |
<!-- entity_gen:end -->










## example と多言語
1.  ビジュアルテスト用に`example`(Windows 向け)を持つ。`flutter run -d windows`で起動し、`lib/main.dart`の`entries`に遷移先を足す(`packages/features/CLAUDE.md`の「機能プロジェクト共通」)。
2.  表示する文字列は`lib/src/i18n`の言語ファイル(Yaml)に置く。画面を作るときに`slang.yaml`と言語ファイルを追加する(`sales`・`shared_master`を参考にする)。idは`String`(UUID)で扱う。

## 取得元(GraphQL 版。読み取り専用)
`lib/src/graphql/work_record_repositories.dart` の `workRecordRepositories(GraphQLClient)` が、コンテナ(`container`)・成績書(`certificate`)・作業実績(`workrec`)の取得元を作る。アプリ(`pms_app` の `graphql_overrides.dart`)が `entityRepositoryOverridesProvider` に渡すと、サンプルの代わりに使われる(`GRAPHQL_URL` を指定したときだけ)。
1.  読み取り専用: 実体を `viewOnly`・各項目 `readOnly` にし、保存・削除は `UnsupportedError`。名称は多言語のラベル(`trans_label`)で、言語コード `ja` の値を読む。コンテナは、DB に親子の列が無いため、すべてトップに並べる。作業実績の台帳(`workrec`)は、作業指示を必須にしない読み込み `WorkRecordLedgerPage`(`trans_work_record` の全件。`work_record_model` の `work_record.yaml`)で読み、作業指示・作業者は ID のまま持ち、名称は参照先の台帳(`workplan`・`staff`)から引く(子の件数・状態の列は読まない。既存の `WorkRecordPage` は作業指示を必須にしているため台帳には使えない)。在庫の状況(`stockstatus`。DB のビューの列が画面案の項目と合わない)・引当申請・引当要求・ビジター品目は、サンプルのまま。
1.  **【入れ替え: 呼称の DB 関数】** 書き込みは、ラベル(`trans_label`・`trans_label_value`)を複数の表へ登録する関数を足して適用したら、`~PageCall` で `save` を入れ替え、`viewOnly` を外す(`issue/202611.md#C_202611` の 2-1。`doc/query/20261114_0002` の補助は辞書用で、ラベルは別の表のため、同じ方式の補助を足す)。
1.  検証用 DB には、コンテナ 2 件(名称のラベルは `ja` の値が無く空)・成績書 0 件。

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
2.  取得元(GraphQL 版)の通信テストは `test/work_record_connection_test.dart`(検証用サーバー。読み取りだけ。一般ユーザーの資格情報を渡して実行する。`packages/infra/data_test_harness/CLAUDE.md`)。`dart_test.yaml` に `server` タグを宣言してある。
3.  サンプル(メモリ上)の取得元の単体テストは`RecordingDataRepository`で差し替える。


## 規則: プロジェクト間をまたぐ指示
指示や実装が、プロジェクト(アプリ・ライブラリ)をまたいで行われるときの`issue`・`doc/log`の扱い。
1.  指示をしたプロジェクト
    1.  `doc/log`に、指示の内容・指示した先のプロジェクト・実施した結果を記録する。
2.  指示を受けたプロジェクト
    1.  指示の内容と、指示をしたプロジェクトを`issue`に追加する。
    2.  実施した結果を`doc/log`に記録する。

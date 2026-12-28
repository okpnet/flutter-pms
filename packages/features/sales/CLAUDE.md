# sales

営業 機能の実装(画面・ルート・ハンドラ)。`packages/features/CLAUDE.md` の[規則/仕様]を必ず適用する。
デザインは `tools/open-design` の Html のトップメニュー「営業」に従う(`pms_design.md` の該当章を参照)。

## 画面(Html のメニュー)
1.  配送区分: 共有プロジェクト `shared_master` が持つ(購買と共通)
2.  顧客台帳 [テーブル構造](子: 担当者): 利害関係者(`stakeholder`)のうち顧客のフラグ(`is_customer`)がオンの行。利害関係者は共有プロジェクト `shared_master` が持ち、このメニューの項目はそこへ遷移する(`shared_master_api.dart` の `customerLedgerDestination`)
3.  受注: 受注台帳 [テーブル構造](子: 受注明細)。実体の画面(生成)で実装済み。参照する顧客(`customer`)・配送区分(`shipkind`)は、`shared_master` が選択肢を登録簿へ登録する

## 構成
| 種別 | ファイル | 内容 |
|---|---|---|
| 実装の入口 | `lib/sales.dart` | 公開は `SalesModule` だけ。アプリだけが読み込む |
| モジュール | `lib/src/sales_module.dart` | 実体の画面(生成。`EntityFeatureModule`) |

専用の画面・契約(`sales_api.dart`)は持たない。顧客は `shared_master_api.dart` の型で開く。

## 参照するモデル
`packages/model_providers/*_model/gql/` の `sales/order.yaml` を列・フィールドの参照元とし、モデルは `lib/src/graphql` のクラスを使う(顧客・利害関係者は `shared_master`)。

## 実装の指針
1.  他の機能の画面は `xxx_api.dart` の型だけを使う。遷移・連携は `baton_lib` の `Destination` / `Command` で行い、文字列のパスを公開しない。`lib/src` を直接 import しない。
2.  データの取得は`riverpod`をとおして`packages/foundation/data_strategist`を使用する。
3.  テーブル構造・ツリー構造は`packages/ui/flgtable_lib`、色・サイズは`theme_lib`、レスポンシブは`view_responsiveness`を使用する。
4.  ラベルは slang で多言語化し、列名は `schema.graphql` のコメントを使う。推論・仮置きしたラベルは `doc/log` に残す。

<!-- entity_gen:begin -->
## 実体の画面(生成)
台帳(テーブル/ツリー)と編集の画面は、`tools/entity_gen/gen.js` が `tools/open-design` の画面定義から生成する(定義・サンプル・表示名・モジュール・テスト)。
生成物は直接編集しない(再生成: リポジトリのルートで `node tools/entity_gen/gen.js`)。画面の作りは `packages/ui/entity_screens`、機能への組み込みは `feature_shared` の `EntityFeatureModule`。
専用の画面が必要な実体は、生成の対象から外して手書きする(`shared_master` の配送区分を参考にする)。

| 実体 | キー | 構造 | 項目数 | 参照先 |
|---|---|---|---|---|
| 受注 | `order` | テーブル構造 | 7 | `customer` |
| 受注明細 | `orderdetail` | 子の台帳(親: 受注) | 19 | `item` |
| 出荷予定 | `shipplan` | テーブル構造 | 6 | `order`, `carrier` |
| 出荷指示 | `shipline` | 子の台帳(親: 出荷予定) | 5 | `orderdetail` |
<!-- entity_gen:end -->













## 取得元(GraphQL 版)
`lib/src/graphql/sales_repositories.dart` の `salesRepositories(GraphQLClient, {AuditUserSource? auditUser})` が、受注(`order`)・受注明細(`orderdetail`)・出荷予定(`shipplan`。DB の出荷オーダー)・出荷指示(`shipline`。出荷オーダー明細)の取得元を作る。アプリ(`pms_app` の `graphql_overrides.dart`)が `entityRepositoryOverridesProvider` に渡すと、サンプルの代わりに使われる(`GRAPHQL_URL` を指定したときだけ)。
1.  書き込み: 受注・受注明細は、登録・更新・削除(論理削除。`remove = true`)ができる(`OrderPageCreate`・`OrderPageEdit`・`OrderPageRemove`、`OrderDetailPage*`)。顧客・品目の履歴ID+IDは、画面の ID から最新の履歴(`revision` が最大)を引いて送る。更新者(`update_user_id`・`update_user_history_id`)は、ログイン中の担当者(アプリの認証のセッションの担当者の ID と、その最新の履歴の ID。`pms_graphql` の `AuditUserResolver`)を、アプリが `auditUser` として渡し、登録・更新・論理削除で送る(渡されていない・ログインしていないときは送らない)。必須・数値・日付の検証は取得元が行い、`EntityValidationException` で返す。キャンセル・停止・残など操作の DB 関数やビューで決まる項目は読み取り専用で、ここから書かない(操作は DB の関数。画面は別に作る)。
1.  受注明細は、キャンセル数量・停止・顧客所有・残・受注残・全部キャンセル済み・精算額(DB のビュー `v_order_detail_balance` の列。画面で計算しない)を読み取り専用の項目で持つ。出荷予定の運送業者は、利害関係者のうち運送業者のフラグ(`is_logistics`)がオンの行(別名 `carrier`。`shared_master` が選択肢を登録する)。梱包サイズ・品目は、受注明細(出荷指示の `orderdetail`)の品目から分かるため持たない。出荷の完了・進捗は出荷実績(`trans_shipping_order_detail_record`)から求める値で、定義に無い。出荷オーダーは、1 つの受注を複数回に分けて出荷できる(受注 1 件に複数件。DB の一意制約は外した。`tools/docker/postgresql/issue/20261114_0002.md`)。日付は、時刻の変換(UTC)をせず、そのまま送る。
1.  受注明細の台帳は、行の操作として「キャンセル」「停止」「再開」を持つ(上部の「操作」メニュー。開く先の実体は `plan_change` が持つ。`plan_change/CLAUDE.md` の「受注明細の操作」)。キャンセルのあとの生産計画・品物の処置は、未処置一覧から別に行う。
1.  実体の定義(項目・表示名)は、DB に合わせて生成する(`tools/open-design/tools/gen-schema.js` が、`packages/model_providers` の YAML と `06_cteate_test.sql` から画面案を生成し、`tools/entity_gen/gen.js` が各機能の定義にする)。顧客・発注先・品目などの履歴ID+IDの参照は、IDの項目(`stakeholder_id`・`item_id`)として定義に入る。キャンセル数量・停止・打ち切り・残など、操作の DB 関数や DB のビューで決まる項目は、`gen.js` の `FIELD_ADDITIONS` が読み取り専用の項目として足す。生成物は直接編集しない。
1.  生成された型は、この中だけで使い、外へ出さない。抽出条件・並び順は無視する(絞り込みと並べ替えはテーブル側)。受注明細・発注明細の取得元は `IQueryableEntityRepository`(親を問わない台帳の読み込み `OrderDetailLedgerPage`。検索窓の文字はシンボル・品目コード・品目の名称と読み=ビューの `item_search_text`、列の並べ替え、品目の絞り込み、続きの読み込み)。親を決めない `find` は 1 回の読み込みで、親ごとの 200 件の上限は無い。ただし台帳は表の中の表のため、検索・並べ替えは親を持たない一覧(参照の選択肢)でだけ使われる。言語コード `ja` の ID は、最初の1回だけ引く。
## example と多言語
1.  ビジュアルテスト用に`example`(Windows 向け)を持つ。`flutter run -d windows`で起動し、顧客台帳・顧客の選択を開く。画面を足したら`example/lib/main.dart`の`entries`に1行足す。
2.  文字列は`lib/src/i18n`の言語ファイル(`ja.i18n.yaml`が基準、`en.i18n.yaml`)に置き、`slang.yaml`の`class_name: SalesStrings`で生成する(`dart run slang`)。`salesStringsProvider`が`feature_shared`の`localeProvider`に従って返す。
3.  idは`String`(UUID)。契約の遷移先・命令・パスもすべて`String`。
4.  顧客の編集画面を拡張するときは、配送区分の選択を`EntityPickerDestination('shipkind')`(`feature_shared`)で接続する(`shared_master`の実装は参照しない)。
5.  顧客の取得は、GraphQL版(`CustomerPage`)のリポジトリに差し替える。サンプルのメモリ実装は暫定。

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
2.  取得元(GraphQL 版)の通信テストは `test/sales_connection_test.dart`(検証用サーバー。読み取りに加え、受注・受注明細の登録・更新・削除を行い、後始末で論理削除する。更新者の記録(更新者を渡さない取得元で登録した行を、渡す取得元で更新・論理削除すると記録される)も確認する。一般ユーザーの資格情報を渡して実行する。`packages/infra/data_test_harness/CLAUDE.md`)。`dart_test.yaml` に `server` タグを宣言してある。
3.  サンプル(メモリ上)の取得元の単体テストは `RecordingDataRepository` で差し替える。


## 規則: プロジェクト間をまたぐ指示
指示や実装が、プロジェクト(アプリ・ライブラリ)をまたいで行われるときの`issue`・`doc/log`の扱い。
1.  指示をしたプロジェクト
    1.  `doc/log`に、指示の内容・指示した先のプロジェクト・実施した結果を記録する。
2.  指示を受けたプロジェクト
    1.  指示の内容と、指示をしたプロジェクトを`issue`に追加する。
    2.  実施した結果を`doc/log`に記録する。

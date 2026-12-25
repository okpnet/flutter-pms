# purchasing

購買 機能の実装(画面・ルート・ハンドラ)。`packages/features/CLAUDE.md` の[規則/仕様]を必ず適用する。
デザインは `tools/open-design` の Html のトップメニュー「購買」に従う(`pms_design.md` の該当章を参照)。
契約(遷移先・命令の型)が他の機能から必要になったら、`lib/purchasing_api.dart` に公開する(別パッケージ `purchasing_api` は作らない)。

## 画面(Html のメニュー)
1.  配送区分: 共有プロジェクト `shared_master` が持つ(営業と共通。重複実装しない)
2.  サプライヤー台帳 [テーブル構造](子: 担当者)
3.  非計上発注台帳 / 発注台帳 / 検品(受入登録)

## 参照するモデル
`packages/model_providers/*_model/gql/` の次を列・フィールドの参照元とし、モデルは `lib/src/graphql` のクラスを使う。
+  `purchase/supplier.yaml`, `purchase/purchase.yaml`, `purchase/unrecognized.yaml`, `sales/shipping_kind.yaml`

## 実装の指針
1.  `XxxModule implements FeatureModule` を `lib/src/purchasing_module.dart` に置き、公開は `lib/purchasing.dart` のバレルから `PurchasingModule` だけにする。アプリは `lib/app.dart` の `featureModules` に1行足して組み込む。
2.  データの取得は`riverpod`をとおして`packages/foundation/data_strategist`を使用する(取得元は `IDataRepository` を拡張し、Provider で差し替え可能にする)。`sales` の `lib/src/customer/customer_repository.dart` / `customers_provider.dart` を参考にする。
3.  テーブル構造・ツリー構造は`packages/ui/flgtable_lib`、色・サイズは`theme_lib`、レスポンシブは`view_responsiveness`を使用する。必要になった時点で pubspec に足す。
4.  ログは `logger_provider` の `loggerProvider` を `ref` から直接取得し、この機能が発生元のエラーだけを出す。
5.  ラベルは slang で多言語化し、列名は `schema.graphql` のコメントを使う。推論・仮置きしたラベルは `doc/log` に残す。

## 品目仕入先
購買メニューの「サプライヤー」の次に「品目仕入先」を出す。実体は`item`の`itemsupplier`(`item/CLAUDE.md`)。購入品にチェックの入った品目の表の各行に、サプライヤーの表(サプライヤー・デリバリータイム(日)・最小発注ロット・単価(円)・言い値区分。言い値のときは単価に「言い値（都度確認）」)を入れる(表の中の表。行ごとに開閉、初期状態はすべて開く)。編集モードで「サプライヤーを追加」と、行から編集画面への遷移ができる。削除は確認を出してから行う。更新者・更新日は表示だけ。

<!-- entity_gen:begin -->
## 実体の画面(生成)
台帳(テーブル/ツリー)と編集の画面は、`tools/entity_gen/gen.js` が `tools/open-design` の画面定義から生成する(定義・サンプル・表示名・モジュール・テスト)。
生成物は直接編集しない(再生成: リポジトリのルートで `node tools/entity_gen/gen.js`)。画面の作りは `packages/ui/entity_screens`、機能への組み込みは `feature_shared` の `EntityFeatureModule`。
専用の画面が必要な実体は、生成の対象から外して手書きする(`shared_master` の配送区分を参考にする)。

| 実体 | キー | 構造 | 項目数 | 参照先 |
|---|---|---|---|---|
| 非計上 | `unrec` | テーブル構造 | 5 |  |
| 非計上明細 | `unrecdetail` | 子の台帳(親: 非計上) | 9 | `item` |
| 発注 | `purchase` | テーブル構造 | 7 | `supplier` |
| 発注明細 | `purdetail` | 子の台帳(親: 発注) | 17 | `resplan`, `item` |
| 受入実績 | `purchaserec` | テーブル構造 | 4 | `purdetail` |
| 受入明細 | `purchaseline` | 子の台帳(親: 受入実績) | 3 | `item`, `unit` |
| 発注品目成績書 | `purcert` | 子の台帳(親: 受入実績) | 2 | `certificate` |
<!-- entity_gen:end -->











## 取得元(GraphQL 版)
`lib/src/graphql/purchasing_repositories.dart` の `purchasingRepositories(GraphQLClient, {AuditUserSource? auditUser})` が、発注(`purchase`)・発注明細(`purdetail`)の取得元を作る。アプリ(`pms_app` の `graphql_overrides.dart`)が `entityRepositoryOverridesProvider` に渡すと、サンプルの代わりに使われる(`GRAPHQL_URL` を指定したときだけ)。
1.  書き込み: 発注・発注明細は、登録・更新・削除(論理削除。`remove = true`)ができる。履歴ID+IDの参照(仕入先・品目)は、画面の ID から最新の履歴(`revision` が最大)を引いて送る。更新者(`update_user_id`・`update_user_history_id`)は、ログイン中の担当者(アプリの認証のセッションの担当者の ID と、その最新の履歴の ID。`pms_graphql` の `AuditUserResolver`)を、アプリが `auditUser` として渡し、登録・更新・論理削除で送る(渡されていない・ログインしていないときは送らない)。必須・数値・日付の検証は取得元が行い、`EntityValidationException` で返す。キャンセル・停止・打ち切り・残など操作の DB 関数やビューで決まる項目は読み取り専用で、ここから書かない。
1.  発注明細は、キャンセル数量・停止・受入済み・残・発注残・全部キャンセル済み(DB のビュー `v_purchase_detail_balance` の列。画面で計算しない)を読み取り専用の項目で持つ。発注の金額(`purchase_amount`・`received_amount`)は別のビュー(`v_purchase_amount`)の集計のため、項目から外した。
1.  発注明細は、読み込みが発注を必須にしているため、発注を指定しない一覧(`find`)は、発注ごとに完全な値を読んでまとめる(表の中の表は、先に `find` を呼ぶ。軽い値を返すと、停止・単価などの列が空になり、行の操作の出し分けも効かない)。行の操作(キャンセル・停止・再開)の開く先の実体は `plan_change` が持つ(`plan_change/CLAUDE.md` の「発注明細・生産計画の操作」)。
1.  実体の定義(項目・表示名)は、DB に合わせて生成する(`tools/open-design/tools/gen-schema.js` が、`packages/model_providers` の YAML と `06_cteate_test.sql` から画面案を生成し、`tools/entity_gen/gen.js` が各機能の定義にする)。顧客・発注先・品目などの履歴ID+IDの参照は、IDの項目(`stakeholder_id`・`item_id`)として定義に入る。キャンセル数量・停止・打ち切り・残など、操作の DB 関数や DB のビューで決まる項目は、`gen.js` の `FIELD_ADDITIONS` が読み取り専用の項目として足す。生成物は直接編集しない。
1.  生成された型は、この中だけで使い、外へ出さない。抽出条件・並び順は無視する(絞り込みと並べ替えはテーブル側)。発注明細の取得元は `IQueryableEntityRepository`(親を問わない台帳の読み込み `PurchaseDetailLedgerPage`。検索窓の文字はシンボル・品目コード・品目の名称と読み=ビューの `item_search_text`、列の並べ替え、品目の絞り込み、続きの読み込み)。親を決めない `find` は 1 回の読み込みで、親ごとの 200 件の上限は無い。ただし台帳は表の中の表のため、検索・並べ替えは親を持たない一覧(参照の選択肢)でだけ使われる。言語コード `ja` の ID は、最初の1回だけ引く。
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
2.  取得元(GraphQL 版)の通信テストは `test/purchasing_connection_test.dart`(検証用サーバー。読み取りに加え、発注・発注明細の登録・更新・削除を行い、後始末で論理削除する。更新者の記録(更新者を渡さない取得元で登録した行を、渡す取得元で更新・論理削除すると記録される)も確認する。一般ユーザーの資格情報を渡して実行する。`packages/infra/data_test_harness/CLAUDE.md`)。`dart_test.yaml` に `server` タグを宣言してある。
3.  サンプル(メモリ上)の取得元の単体テストは `RecordingDataRepository` で差し替える。


## 規則: プロジェクト間をまたぐ指示
指示や実装が、プロジェクト(アプリ・ライブラリ)をまたいで行われるときの`issue`・`doc/log`の扱い。
1.  指示をしたプロジェクト
    1.  `doc/log`に、指示の内容・指示した先のプロジェクト・実施した結果を記録する。
2.  指示を受けたプロジェクト
    1.  指示の内容と、指示をしたプロジェクトを`issue`に追加する。
    2.  実施した結果を`doc/log`に記録する。

# item

品目 機能の実装(画面・ルート・ハンドラ)。`packages/features/CLAUDE.md` の[規則/仕様]を必ず適用する。
デザインは `tools/open-design` の Html のトップメニュー「品目」に従う(`pms_design.md` の該当章を参照)。
契約(遷移先・命令の型)が他の機能から必要になったら、`lib/item_api.dart` に公開する(別パッケージ `item_api` は作らない)。

## 画面(Html のメニュー)
1.  品目区分 [テーブル構造] / [編集構造]
2.  品目: 品目体系 [ツリー構造] / 大きさ区分 [テーブル構造] / HSコード [テーブル構造]。品目配下に HSコード・品目大きさ・梱包サイズ・品目工程運用・製造元の子(リスト構造)

## 参照するモデル
`packages/model_providers/*_model/gql/` の次を列・フィールドの参照元とし、モデルは `lib/src/graphql` のクラスを使う。
+  `provision/item.yaml`, `provision/item_size.yaml`, `provision/manufacture.yaml`

## 実装の指針
1.  `XxxModule implements FeatureModule` を `lib/src/item_module.dart` に置き、公開は `lib/item.dart` のバレルから `ItemModule` だけにする。アプリは `lib/app.dart` の `featureModules` に1行足して組み込む。
2.  データの取得は`riverpod`をとおして`packages/foundation/data_strategist`を使用する(取得元は `IDataRepository` を拡張し、Provider で差し替え可能にする)。`sales` の `lib/src/customer/customer_repository.dart` / `customers_provider.dart` を参考にする。
3.  テーブル構造・ツリー構造は`packages/ui/flgtable_lib`、色・サイズは`theme_lib`、レスポンシブは`view_responsiveness`を使用する。必要になった時点で pubspec に足す。
4.  ログは `logger_provider` の `loggerProvider` を `ref` から直接取得し、この機能が発生元のエラーだけを出す。
5.  ラベルは slang で多言語化し、列名は `schema.graphql` のコメントを使う。推論・仮置きしたラベルは `doc/log` に残す。

## 部品表
1.  部品表(`bom`。DB の `mstr_item_tree`。1 行 = 親の品目の下の部品 1 つ)の編集。台帳は親の品目・部品・所要量(親 1 つあたり)・備考。直せるのは所要量(0 より大きく、小数 6 桁まで = DB の `numeric(14,6)`)と備考だけ。`fixedRows: true`(台帳に「新規」、編集画面に削除を出さない)。取得元 `BomRepository`(モデルは `item_model` の `BomPage`・`BomPageEdit`。更新者つき)。
1.  未実装: 部品の追加・削除・親子の付け替え(部品表の行は名称(`names`)を持つため、品目体系の登録と一緒に行う必要がある。品目の取得元が読み取り専用の間は作らない)。

## 購入品と品目仕入先
1.  品目に「購入品」(`catalog_item`。DB の `mstr_item.catalog_item`、コメント『購入品』)のチェックボックスがある。品目の台帳には はい/いいえ の列。品目に仕入先(品目仕入先`itemsupplier`)が登録されている間は、チェックを外せない(理由を項目の下に表示してエラーにする)。
2.  品目仕入先(`itemsupplier`、品目が所有する子の台帳。DB の `mstr_item_supplier`)の項目は、サプライヤー(参照、同じ品目に二重登録不可。サプライヤー(外部供給者)の台帳の画面で選んで戻る方式(`picker`)。見出しは「サプライヤーの選択」)、デリバリータイム(日)(必須、0以上)、最小発注ロット(必須、0より大きい)、単価(円)(言い値でなければ必須、0以上)、言い値区分(トグル。オンにすると単価を無効にして空にする)。優先順位(`priority`)・仕入先品番(`supplier_item_code`)・標準検品時間(`quality_inspection_time`)は実装しない。
3.  品目仕入先の台帳は購買のメニュー(サプライヤーの次)に出す(表の中の表。`purchasing/CLAUDE.md`)。

## 品目の作業単価と在庫
1.  品目の作業単価(`itemtaskcost`。DB の `mstr_item_task_cost`)は、品目が所有する子の台帳(品目の編集画面の下)。項目は工程場所(参照。工程の機能の `taskres`)・作業単価(円、0以上)・備考。
2.  品目の在庫(`itemonhand`。DB のビュー `v_item_on_hand`)は読み取り専用(`viewOnly`)の台帳。項目は品目・現在庫・ビジター数。品目のメニューに出す。

<!-- entity_gen:begin -->
## 実体の画面(生成)
台帳(テーブル/ツリー)と編集の画面は、`tools/entity_gen/gen.js` が `tools/open-design` の画面定義から生成する(定義・サンプル・表示名・モジュール・テスト)。
生成物は直接編集しない(再生成: リポジトリのルートで `node tools/entity_gen/gen.js`)。画面の作りは `packages/ui/entity_screens`、機能への組み込みは `feature_shared` の `EntityFeatureModule`。
専用の画面が必要な実体は、生成の対象から外して手書きする(`shared_master` の配送区分を参考にする)。

| 実体 | キー | 構造 | 項目数 | 参照先 |
|---|---|---|---|---|
| 品目区分 | `itemkind` | テーブル構造 | 5 |  |
| HSコード | `hscode` | テーブル構造 | 4 | `item` |
| 品目 | `item` | ツリー構造 | 12 | `itemkind`, `unit` |
| HSコード | `itemhs` | 子の台帳(親: 品目) | 1 | `hscode` |
| 品目大きさ区分 | `itemsizekind` | テーブル構造 | 6 | `unit` |
| 品目大きさ | `itemsize` | 子の台帳(親: 品目) | 3 | `itemsizekind` |
| 梱包サイズ | `itempack` | 子の台帳(親: 品目) | 5 | `unit` |
| 品目工程運用 | `itemop` | 子の台帳(親: 品目) | 7 | `operation` |
| 製造元 | `itemmaker` | 子の台帳(親: 品目) | 2 |  |
| 品目工程運用明細 | `itemoptask` | 子の台帳(親: 品目工程運用) | 4 | `item` |
| 品目仕入先 | `itemsupplier` | 子の台帳(親: 品目) | 8 | `supplier` |
| 品目の作業単価 | `itemtaskcost` | 子の台帳(親: 品目) | 3 | `taskres` |
| 品目の在庫照会 | `itemonhand` | テーブル構造 | 4 | `item`, `unit` |
<!-- entity_gen:end -->












## 取得元(GraphQL 版。読み取り専用)
`lib/src/graphql/item_repositories.dart` の `itemRepositories(GraphQLClient)` が、品目区分(`itemkind`)・品目(`item`)の取得元を作る。アプリ(`pms_app` の `graphql_overrides.dart`)が `entityRepositoryOverridesProvider` に渡すと、サンプルの代わりに使われる(`GRAPHQL_URL` を指定したときだけ)。
1.  読み取り専用: 実体を `viewOnly`・各項目 `readOnly` にし、保存・削除は `UnsupportedError`。名称・読み・略称は多言語の辞書、詳細は多言語の文章(先頭の文)で、言語コード `ja` の値を読む。品目の親は品目ツリー(`mstr_item_tree`)の親の品目 ID(親ごとの絞り込みはサーバー側に無く、取得した中から選ぶ)。ほかの実体(品目HS・工程・サイズ・仕入先・作業単価・在庫など)は、サンプルのまま。
1.  **品目区分は書き込みできる**(2026-11-19。`item_kind_repository.dart`。通信テスト `test/item_kind_test.dart`)。名称・読み・略称は共通関数 `shared_appellation_save`(`ja` の値だけ入れ替わる)、本体は登録(`ItemKindPageCreate`)・更新(`ItemKindPageEdit`。変えた項目だけ)・論理削除(`ItemKindPageRemove`)。更新者は `auditUser`(`itemRepositories(client, auditUser:)`)。コードは任意で、重複を止める一意索引は無い。**品目(ツリー)は未実施**(親の付け替え・循環の検査・区分や単位の参照が要る)。
1.  生成された型は、この中だけで使い、外へ出さない。言語コード `ja` の ID は、最初の1回だけ引く。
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
2.  取得元(GraphQL 版)の通信テストは `test/item_connection_test.dart`(検証用サーバー。読み取りだけ。一般ユーザーの資格情報を渡して実行する。`packages/infra/data_test_harness/CLAUDE.md`)。`dart_test.yaml` に `server` タグを宣言してある。
3.  サンプル(メモリ上)の取得元の単体テストは`RecordingDataRepository`で差し替える。


## 規則: プロジェクト間をまたぐ指示
指示や実装が、プロジェクト(アプリ・ライブラリ)をまたいで行われるときの`issue`・`doc/log`の扱い。
1.  指示をしたプロジェクト
    1.  `doc/log`に、指示の内容・指示した先のプロジェクト・実施した結果を記録する。
2.  指示を受けたプロジェクト
    1.  指示の内容と、指示をしたプロジェクトを`issue`に追加する。
    2.  実施した結果を`doc/log`に記録する。

# resource

資源 機能の実装(画面・ルート・ハンドラ)。`packages/features/CLAUDE.md` の[規則/仕様]を必ず適用する。
デザインは `tools/open-design` の Html のトップメニュー「資源」に従う(`pms_design.md` の該当章を参照)。
契約(遷移先・命令の型)が他の機能から必要になったら、`lib/resource_api.dart` に公開する(別パッケージ `resource_api` は作らない)。

## 画面(Html のメニュー)
1.  力量(保持者) / 資格(保持者) [テーブル構造] / [編集構造]
2.  場所 [ツリー構造]
3.  設備: 設備分類 / 設備(設備点検の運用・点検実績)
4.  保全: 点検整備区分 / 点検整備項目台帳 / 設備点検整備運用台帳 / 点検予定

## 参照するモデル
`packages/model_providers/*_model/gql/` の次を列・フィールドの参照元とし、モデルは `lib/src/graphql` のクラスを使う。
+  `resource/capability.yaml`, `resource/license.yaml`, `resource/location.yaml`, `resource/equipment.yaml`, `resource/maintenance.yaml`, `resource/transaction_file.yaml`

## 実装の指針
1.  `XxxModule implements FeatureModule` を `lib/src/resource_module.dart` に置き、公開は `lib/resource.dart` のバレルから `ResourceModule` だけにする。アプリは `lib/app.dart` の `featureModules` に1行足して組み込む。
2.  データの取得は`riverpod`をとおして`packages/foundation/data_strategist`を使用する(取得元は `IDataRepository` を拡張し、Provider で差し替え可能にする)。`sales` の `lib/src/customer/customer_repository.dart` / `customers_provider.dart` を参考にする。
3.  テーブル構造・ツリー構造は`packages/ui/flgtable_lib`、色・サイズは`theme_lib`、レスポンシブは`view_responsiveness`を使用する。必要になった時点で pubspec に足す。
4.  ログは `logger_provider` の `loggerProvider` を `ref` から直接取得し、この機能が発生元のエラーだけを出す。
5.  ラベルは slang で多言語化し、列名は `schema.graphql` のコメントを使う。推論・仮置きしたラベルは `doc/log` に残す。

## 稼働カレンダー
稼働カレンダー(`workcalendar`、DB の `mstr_work_calendar`)は台帳と編集。項目は稼働日・設備(空は全体の稼働日)・開始時刻・稼働時間(HH:MM)・休業日(真偽)・備考。
画面(`/e/workcalendar`)は、表ではなく、実際のカレンダー表示(`packages/ui/calendar_lib`。`ResourceModule.customListPage` → `WorkCalendarPage`)。日を選ぶ・ドラッグ(Shift + 押す)で範囲を選び、休日・始業時刻・稼働時間・備考を一括で反映する(日ごとの保存。保存できなかった日は件数で知らせる。1 つのトランザクションにしない)。「既定に戻す」は登録の削除。設備を選ぶと、その設備だけの特別な日(上書き)を扱う。「祝日を取り込む」は、表示中の年の日本の祝日(`japaneseHolidays`)を休日として登録する(登録済みの日は変えない)。週の最初の曜日・表示する曜日は設定画面の値(`calendarFirstWeekdayProvider`・`calendarVisibleWeekdaysProvider`)。取得元は `WorkCalendarSource`(`IEntityRepository` を `ICalendarSource` にする Adapter)で、メモリでも GraphQL でも同じに動く(稼働カレンダーの GraphQL の取得元は未作成。モデル `resource_model` の `WorkCalendarPage`・`WorkCalendarPageEdit` がある)。

<!-- entity_gen:begin -->
## 実体の画面(生成)
台帳(テーブル/ツリー)と編集の画面は、`tools/entity_gen/gen.js` が `tools/open-design` の画面定義から生成する(定義・サンプル・表示名・モジュール・テスト)。
生成物は直接編集しない(再生成: リポジトリのルートで `node tools/entity_gen/gen.js`)。画面の作りは `packages/ui/entity_screens`、機能への組み込みは `feature_shared` の `EntityFeatureModule`。
専用の画面が必要な実体は、生成の対象から外して手書きする(`shared_master` の配送区分を参考にする)。

| 実体 | キー | 構造 | 項目数 | 参照先 |
|---|---|---|---|---|
| 力量 | `capability` | テーブル構造 | 9 |  |
| 資格 | `license` | テーブル構造 | 8 |  |
| 場所 | `location` | ツリー構造 | 9 |  |
| 設備分類 | `equipmentcategory` | テーブル構造 | 6 |  |
| 設備 | `equipment` | テーブル構造 | 9 | `item`, `equipmentcategory`, `location` |
| 点検整備区分 | `inspectionkind` | テーブル構造 | 5 |  |
| 点検整備項目 | `inspectionitem` | テーブル構造 | 4 | `inspectionkind` |
| 点検整備算式 | `inspectionformula` | 子の台帳(親: 点検整備項目) | 1 |  |
| 設備点検整備運用 | `inspectionoperation` | テーブル構造 | 8 | `equipment`, `inspectionkind` |
| 運用明細 | `operationline` | 子の台帳(親: 設備点検整備運用) | 3 | `inspectionitem` |
| 点検予定 | `inspectionschedule` | テーブル構造 | 10 | `inspectionoperation` |
| 予定明細 | `scheduledetail` | 子の台帳(親: 点検予定) | 4 | `inspectionitem`, `staff` |
| 点検実施 | `inspectionresult` | 子の台帳(親: 予定明細) | 5 | `staff` |
| ファイル | `inspectionfile` | 子の台帳(親: 点検実施) | 2 |  |
| 設備タグ | `equiptag` | テーブル構造 | 3 |  |
| 稼働カレンダー | `workcalendar` | テーブル構造 | 6 | `equipment` |
<!-- entity_gen:end -->










## example と多言語
1.  ビジュアルテスト用に`example`(Windows 向け)を持つ。`flutter run -d windows`で起動し、`lib/main.dart`の`entries`に遷移先を足す(`packages/features/CLAUDE.md`の「機能プロジェクト共通」)。
2.  表示する文字列は`lib/src/i18n`の言語ファイル(Yaml)に置く。画面を作るときに`slang.yaml`と言語ファイルを追加する(`sales`・`shared_master`を参考にする)。idは`String`(UUID)で扱う。

## 取得元(GraphQL 版。読み取り専用)
`lib/src/graphql/resource_repositories.dart` の `resourceRepositories(GraphQLClient)` が、力量(`capability`)・資格(`license`)・場所(`location`。ツリー)・設備(`equipment`)の取得元を作る。アプリ(`pms_app` の `graphql_overrides.dart`)が `entityRepositoryOverridesProvider` に渡すと、サンプルの代わりに使われる(`GRAPHQL_URL` を指定したときだけ)。
1.  読み取り専用: 実体を `viewOnly`・各項目 `readOnly` にし、保存・削除は `UnsupportedError`。名称・読み・詳細は多言語の辞書・文章(先頭の文)で、言語コード `ja` の値を読む。場所の親は場所ツリーの親の場所 ID(親ごとの絞り込みはサーバー側に無く、取得した中から選ぶ)。場所の「使用中/使用停止」は DB の `available`。設備は名称を持たず、コード・品目・区分・場所を持つ。ほかの実体(設備区分・点検・カレンダーなど)は、サンプルのまま。
1.  **力量・資格は書き込みできる**(2026-11-19。`capability_repository.dart`・`license_repository.dart`。通信テスト `test/capability_test.dart`・`license_test.dart`)。名称・読み(呼称)と詳細(文章)は共通関数(`shared_appellation_save`・`shared_text_save`。`ja` の値だけ入れ替わる)、本体は登録(`~PageCreate`)・更新(`~PageEdit`。変えた項目だけ)・論理削除(`~PageRemove`)のミューテーション。更新者は `auditUser`。コードの重複(`mstr_*_ix_code_active`)は、コードの項目の重複エラー。**場所は未実施**(ツリーの親の付け替え・循環の検査が要る)。設備は呼称が無いため、自動 CRUD の登録・更新で足せる(履歴ID+IDの解決が要る)。
1.  検証用 DB には力量・資格・場所のデータが無い(設備は 6 件)。通信テストは、データのある実体だけ値を確認し、ほかは取得できる(空)ことを確認する。値の対応は、データが入ってから確認する。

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
2.  現在はGraphQLで取得していないため、通信テストは無い。取得元の単体テストは`RecordingDataRepository`で差し替える。
3.  GraphQLで取得するようにしたら、通信テスト(`test/xxx_connection_test.dart`)を追加し、`dart_test.yaml`に`server`タグを宣言する。


## 規則: プロジェクト間をまたぐ指示
指示や実装が、プロジェクト(アプリ・ライブラリ)をまたいで行われるときの`issue`・`doc/log`の扱い。
1.  指示をしたプロジェクト
    1.  `doc/log`に、指示の内容・指示した先のプロジェクト・実施した結果を記録する。
2.  指示を受けたプロジェクト
    1.  指示の内容と、指示をしたプロジェクトを`issue`に追加する。
    2.  実施した結果を`doc/log`に記録する。

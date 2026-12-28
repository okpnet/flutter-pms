# quality_common

品質共通 機能の実装(画面・ルート・ハンドラ)。`packages/features/CLAUDE.md` の[規則/仕様]を必ず適用する。
デザインは `tools/open-design` の Html のトップメニュー「品質共通」に従う(`pms_design.md` の該当章を参照)。
契約(遷移先・命令の型)が他の機能から必要になったら、`lib/quality_common_api.dart` に公開する(別パッケージ `quality_common_api` は作らない)。

## 画面(Html のメニュー)
1.  修正処置(修正処置明細) / 再発防止(再発防止明細) / 処置再発防止監視
2.  リスク(リスク台帳)
3.  監査標準項目

## 参照するモデル
`packages/model_providers/*_model/gql/` の次を列・フィールドの参照元とし、モデルは `lib/src/graphql` のクラスを使う。
+  `quality/corrective.yaml`, `quality/risk.yaml`, `quality/audit.yaml`

## 実装の指針
1.  `XxxModule implements FeatureModule` を `lib/src/quality_common_module.dart` に置き、公開は `lib/quality_common.dart` のバレルから `QualityCommonModule` だけにする。アプリは `lib/app.dart` の `featureModules` に1行足して組み込む。
2.  データの取得は`riverpod`をとおして`packages/foundation/data_strategist`を使用する(取得元は `IDataRepository` を拡張し、Provider で差し替え可能にする)。`sales` の `lib/src/customer/customer_repository.dart` / `customers_provider.dart` を参考にする。
3.  テーブル構造・ツリー構造は`packages/ui/flgtable_lib`、色・サイズは`theme_lib`、レスポンシブは`view_responsiveness`を使用する。必要になった時点で pubspec に足す。
4.  ログは `logger_provider` の `loggerProvider` を `ref` から直接取得し、この機能が発生元のエラーだけを出す。
5.  ラベルは slang で多言語化し、列名は `schema.graphql` のコメントを使う。推論・仮置きしたラベルは `doc/log` に残す。

<!-- entity_gen:begin -->
## 実体の画面(生成)
台帳(テーブル/ツリー)と編集の画面は、`tools/entity_gen/gen.js` が `tools/open-design` の画面定義から生成する(定義・サンプル・表示名・モジュール・テスト)。
生成物は直接編集しない(再生成: リポジトリのルートで `node tools/entity_gen/gen.js`)。画面の作りは `packages/ui/entity_screens`、機能への組み込みは `feature_shared` の `EntityFeatureModule`。
専用の画面が必要な実体は、生成の対象から外して手書きする(`shared_master` の配送区分を参考にする)。

| 実体 | キー | 構造 | 項目数 | 参照先 |
|---|---|---|---|---|
| 異常処置 | `disposal` | テーブル構造 | 8 | `complaint`, `department`, `staff` |
| 再発防止処置 | `recur` | テーブル構造 | 6 | `disposal`, `staff` |
| 処置監視 | `obsdisp` | テーブル構造 | 5 | `staff` |
| 再発防止監視 | `obsprev` | テーブル構造 | 3 | `obsdisp`, `recur` |
| リスク | `risk` | テーブル構造 | 7 | `risk` |
| 未然防止 | `prevention` | 子の台帳(親: リスク) | 4 |  |
| 未然防止処置 | `preventiondetail` | 子の台帳(親: 未然防止) | 8 | `risk`, `department` |
| 監査標準項目 | `auditstdcheck` | テーブル構造 | 11 | `auditstd` |
<!-- entity_gen:end -->







## example と多言語
1.  ビジュアルテスト用に`example`(Windows 向け)を持つ。`flutter run -d windows`で起動し、`lib/main.dart`の`entries`に遷移先を足す(`packages/features/CLAUDE.md`の「機能プロジェクト共通」)。
2.  表示する文字列は`lib/src/i18n`の言語ファイル(Yaml)に置く。画面を作るときに`slang.yaml`と言語ファイルを追加する(`sales`・`shared_master`を参考にする)。idは`String`(UUID)で扱う。

## 取得元(GraphQL 版。読み取り専用)
`lib/src/graphql/quality_common_repositories.dart` の `qualityCommonRepositories(GraphQLClient)` が、リスク(`risk`)の取得元を作る。アプリ(`pms_app` の `graphql_overrides.dart`)が `entityRepositoryOverridesProvider` に渡すと、サンプルの代わりに使われる(`GRAPHQL_URL` を指定したときだけ)。
1.  読み取り専用: 実体を `viewOnly`・各項目 `readOnly` にし、保存・削除は `UnsupportedError`。題名は多言語のラベル(`trans_label`)、詳細は多言語の文章(`trans_text`。先頭の文)で、言語コード `ja` の値を読む。処置・再発防止(読み込みが親の苦情・処置を必須にしている)・予防・予防明細・観察・監査基準の確認項目は、サンプルのまま。
1.  **【入れ替え: 呼称の DB 関数】** 書き込みは、ラベル・文章(`trans_label`・`trans_text` と値の表)を複数の表へ登録する関数を足して適用したら、`~PageCall` で `save` を入れ替え、`viewOnly` を外す(`issue/202611.md#C_202611` の 2-1。`doc/query/20261114_0002` の補助は辞書用で、ラベル・文章は別の表のため、同じ方式の補助を足す)。

## 監査標準の項目(Issue 20261123_0001)
監査標準の項目(`auditstdcheck`。DB の `mstr_audit_std_checkitem`)は、**設備の点検整備項目と同じ構造**: 項目(コード・管理コード・名称・読み・略称・詳細・監査標準)+ 判定の式 `expr`(`FieldKind.condition`。条件 = 演算子 + 値の JSON。`entity_screens` の `ConditionValue`)。
1.  式は DB の `arg_class` に条件の JSON を書く(設備の点検整備の式 `mstr_inspection_formula` と同じ形。ダミーの `{"operator":"<=","value":0.5}` も読める)。**判定は `arg_class` の JSON だけで行う**(コード値で判定しない)。`formula_class`・`type_class` は DB の NOT NULL の列のため、`AuditCheckExpr`(`lib/src/graphql/audit_check_expr.dart`)が `arg_class` から導いて書く(`formula_class` = 演算子の番号(1 から。`ConditionOperator` の宣言順)、`type_class` = 1 数・2 文字・3 はい/いいえ。式が無いときは 0)。
1.  取得元は `AuditCheckitemRepository`(書き込みできる。名称・読み・略称は `shared_appellation_save`、詳細は `shared_text_save`、論理削除。詳細は先頭の文だけを読むため、変えたときだけ保存)。定義は `QualityCommonModule.definitions` が、生成の定義(型・式・引数の数値の項目)を `expr` の定義(`auditCheckitemDefinition`)に差し替える。
1.  実施した監査の項目は、履歴(ID + 履歴 ID)で参照するため、項目を変えても過去の監査の基準は、そのときのまま。監査の実施の値の入力欄を、式(`expr`)の種類ごと(数・範囲・はい/いいえ・文字)に分けるのは、次の作業。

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
2.  取得元(GraphQL 版)の通信テストは `test/quality_common_connection_test.dart`(検証用サーバー。読み取りだけ。一般ユーザーの資格情報を渡して実行する。`packages/infra/data_test_harness/CLAUDE.md`)。`dart_test.yaml` に `server` タグを宣言してある。
3.  サンプル(メモリ上)の取得元の単体テストは`RecordingDataRepository`で差し替える。


## 規則: プロジェクト間をまたぐ指示
指示や実装が、プロジェクト(アプリ・ライブラリ)をまたいで行われるときの`issue`・`doc/log`の扱い。
1.  指示をしたプロジェクト
    1.  `doc/log`に、指示の内容・指示した先のプロジェクト・実施した結果を記録する。
2.  指示を受けたプロジェクト
    1.  指示の内容と、指示をしたプロジェクトを`issue`に追加する。
    2.  実施した結果を`doc/log`に記録する。

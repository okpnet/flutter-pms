# quality_document

品質管理文書 機能の実装(画面・ルート・ハンドラ)。`packages/features/CLAUDE.md` の[規則/仕様]を必ず適用する。
デザインは `tools/open-design` の Html のトップメニュー「品質管理文書」に従う(`pms_design.md` の該当章を参照)。
契約(遷移先・命令の型)が他の機能から必要になったら、`lib/quality_document_api.dart` に公開する(別パッケージ `quality_document_api` は作らない)。

## 画面(Html のメニュー)
1.  文書レベル台帳
2.  コンテンツ: 文書体系 [ツリー構造]
3.  レポート: レポートひな形台帳

## 参照するモデル
`packages/model_providers/*_model/gql/` の次を列・フィールドの参照元とし、モデルは `lib/src/graphql` のクラスを使う。
+  `quality/document.yaml`, `quality/report.yaml`

## 実装の指針
1.  `XxxModule implements FeatureModule` を `lib/src/quality_document_module.dart` に置き、公開は `lib/quality_document.dart` のバレルから `QualityDocumentModule` だけにする。アプリは `lib/app.dart` の `featureModules` に1行足して組み込む。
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
| 文書階層 | `doctier` | テーブル構造 | 9 |  |
| 文書 | `doc` | ツリー構造 | 9 | `doctier` |
| 文書コンテンツ | `doccontent` | ツリー構造 | 10 | `doc` |
| レポート | `report` | テーブル構造 | 7 |  |
<!-- entity_gen:end -->


## 本文の画面(文書コンテンツ)
文書コンテンツの本文(Markdown)の閲覧・編集。パスは `/quality-document/body?id=<文書コンテンツの ID>`(編集の状態で開くときは `edit=1`)。遷移先は契約 `quality_document_api.dart` の `DocumentBodyDestination`。機能コード `G`・画面コード `B`。
1.  入口: 文書コンテンツの台帳で行を選び、「操作」メニューの「本文を編集」(`QualityDocumentModule` が生成された定義に操作 `edit_body` を足す。生成物は直接編集しない)。
1.  画面(`DocumentBodyPage`)は組み合わせるだけ。閲覧 = `markdown_view`(`MarkdownView`)、編集 = `wysiwyg_editor`(`WysiwygEditor`。ビジュアル / Markdown)。Markdown の読み取り・変換・表示・編集は `packages/foundation` の Markdown 系のパッケージが持ち、この機能には持たない。保存・取り消し(変更があれば確認)・読み込み・権限だけを持つ。
1.  編集は管理者だけ(`documentBodyIsAdminProvider`。既定は閲覧のみ。アプリが認証の結果で差し込む)。変更が無いまま保存しても、保存しない。
1.  取得元は `IDocumentBodyGateway`(`documentBodyGatewayProvider`。既定はメモリ上)。GraphQL 版(`GraphqlDocumentBodyGateway`)は、文書コンテンツの `contents`(共有テキストの ID)から本文を読み(`DocumentContentBodyPage`。言語 `ja` の値)、保存は共通関数 `shared_text_save`(`DocumentContentTextSavePageCall`)で `ja` の値だけを入れ替える(他の言語は残る。担当者は関数が JWT から決める)。履歴は DB の履歴の表(`history_shared_text_value`)が持つ。
1.  **PDF の出力・承認の表示**(`lib/src/body/document_pdf.dart`): 本文の画面の「PDF」で、本文(Markdown)を `markdown_pdf` で PDF にし、「名前を付けて保存」で保存する(`manual` と同じ形。出力に使った設定は PDF のメタデータに残る)。設定は `documentAppSettingsProvider`(`info_app.settings`。既定は標準)、承認の状態は `documentApprovalSourceProvider`(`IDocumentApprovalSource`。既定は承認なし = 公開・スタンプなし。アプリが DB のビュー `v_document_publication`・`v_document_approval_stamp` の値に差し替える)、保存先は `documentFileSaverProvider`、フォントは `documentPdfFontsProvider`、出力者・日時は `documentPrinterNameProvider`・`documentClockProvider`。承認待ちは帯を出し、読めない(`readable = false`)ときは本文の代わりに案内を出す。判定は DB のビューの値で、画面・PDF では判定しない。承認スタンプは承認の段があるときだけ付ける。**アプリ側の差し込み(GraphQL 版の承認の取得元)は未実施**。
1.  テスト: `test/document_body_test.dart`(画面・取得元。サーバーには接続しない)・`test/document_pdf_test.dart`(PDF・承認待ち)。通信テストは読み取りだけで、本文の保存はサーバーでは試していない。

## example と多言語
1.  ビジュアルテスト用に`example`(Windows 向け)を持つ。`flutter run -d windows`で起動し、`lib/main.dart`の`entries`に遷移先を足す(`packages/features/CLAUDE.md`の「機能プロジェクト共通」)。
2.  表示する文字列は`lib/src/i18n`の言語ファイル(Yaml)に置く。画面を作るときに`slang.yaml`と言語ファイルを追加する(`sales`・`shared_master`を参考にする)。idは`String`(UUID)で扱う。

## 取得元(GraphQL 版。読み取り専用)
`lib/src/graphql/quality_document_repositories.dart` の `qualityDocumentRepositories(GraphQLClient)` が、文書階層(`doctier`)・文書(`doc`。ツリー)の取得元を作る。アプリ(`pms_app` の `graphql_overrides.dart`)が `entityRepositoryOverridesProvider` に渡すと、サンプルの代わりに使われる(`GRAPHQL_URL` を指定したときだけ)。
1.  読み取り専用: 実体を `viewOnly`・各項目 `readOnly` にし、保存・削除は `UnsupportedError`。名称(文書は題名)・読み・略称は多言語の辞書で、言語コード `ja` の値を読む。文書の親は文書ツリーの親の文書 ID(親ごとの絞り込みはサーバー側に無く、取得した中から選ぶ)。文書コンテンツ(読み込みが文書を必須にしている)・レポートは、サンプルのまま。
1.  **【入れ替え: 呼称の DB 関数】** 書き込みは、共通関数(`shared_appellation_save`・`shared_text_save`)で呼称・文章を作り、返った ID を本体のミューテーションに渡す形で、文書階層・文書の取得元の `save` を入れ替え、`viewOnly` を外す(`issue/202611.md#C_202611` の 2-1)。
1.  検証用 DB には文書階層・文書のデータが無い(0 件)。通信テストは取得できる(空)ことだけを確認する。値の対応は、データが入ってから確認する。

## レポート(レポートマスタ)の台帳
画面(アクセスパス)ごとに、標準のレポート 1 件と使えるレポート(複数)を管理する台帳(`report`。システムメニュー)。取得元は `ReportMasterRepository`(`lib/src/graphql/report_master_repository.dart`。`report_model` を使う。書き込める。管理者だけ=DB のトリガーが止める)。
1.  定義は手書き(`lib/src/entities/report_master_definition.dart`。生成された `report` の定義の代わりに、モジュールが差し替える。生成物は直接編集しない)。項目: 画面(`accesspath`。アクセスパスの台帳を参照)・コード(画面ごとに一意)・名前・版(読み取り専用。ファイルを付け替えると 1 つ上がる)・標準(読み取り専用)・ファイル(帳票作成アプリで書き出した JSON。実体は PocketBase、DB は `trans_file` の名前・種類)・備考。
1.  保存の順は共有ファイルの基準と同じ(名称の共通関数 → PocketBase へアップロード → `trans_file` とレポートの行を 1 トランザクションで登録)。`is_default` は登録・更新で送らない。
1.  行の操作「この画面の標準にする」(`set_default`)は、DB 関数 `report_set_default`(同じ画面の標準を外して付ける)。結果は画面下の通知。サンプル(DB に接続しない)では何もしない。
1.  使う側(各画面の「帳票」)は `packages/features/report`(`CLAUDE.md`)。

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
2.  取得元(GraphQL 版)の通信テストは `test/quality_document_connection_test.dart`(検証用サーバー。読み取りだけ。一般ユーザーの資格情報を渡して実行する。`packages/infra/data_test_harness/CLAUDE.md`)。`dart_test.yaml` に `server` タグを宣言してある。
3.  サンプル(メモリ上)の取得元の単体テストは`RecordingDataRepository`で差し替える。


## 規則: プロジェクト間をまたぐ指示
指示や実装が、プロジェクト(アプリ・ライブラリ)をまたいで行われるときの`issue`・`doc/log`の扱い。
1.  指示をしたプロジェクト
    1.  `doc/log`に、指示の内容・指示した先のプロジェクト・実施した結果を記録する。
2.  指示を受けたプロジェクト
    1.  指示の内容と、指示をしたプロジェクトを`issue`に追加する。
    2.  実施した結果を`doc/log`に記録する。

## メニュー(運用と改善)
文書(`doc`)と文書コンテンツ(`doccontent`)の閲覧・編集・PDF は、`manual`(文書 = ルート、コンテンツ = ページの木)に統合した。メニュー(グループ「運用と改善」。`operationsMenuGroupId`)には、文書階層(`doctier`)とレポート(`report`)だけを出す。台帳(`/e/doc`・`/e/doccontent`)と本文の画面(`DocumentBodyPage`)は、リンク・承認の対象の画面として残す。文書の属性(版・階層・ファイル)の編集は、マニュアルにまだ無い(台帳の画面から)。

# dashboard_container ソフトウェア要求仕様(SRS)

> このファイルは `tools/doc_gen`(`dart run tools/doc_gen/bin/doc_gen.dart`)が、ソース・pubspec・CLAUDE.md・テストから生成した。手で足す内容は、末尾の「補足(手書き)」の枠の中に書く(再生成しても残る)。

## 1. はじめに

### 1.1 目的

dashboard_container: ダッシュボードに置く件数のコンテナ。レコード数の合計を、幅(Full・1/2・1/4)に応じた数だけ表示し、配置は設定として保存・復元する。

ダッシュボードに表示するためのコンテナ(ウィジェット)。件数のコンテナ(レコード数の合計を、幅(Full・1/2・1/4)に応じた数だけ表示する)と、グラフのコンテナ(幅 1/1・1/2。種類は元が決める。範囲は時・日・月・年)を持つ。`packages/features/CLAUDE.md` の[規則/仕様]を必ず適用する。 プロジェクト名は、ダッシュボードに置くコンテナであることから `dashboard_container` とした。ダッシュボードのページ(`app_core`)は、この領域(`DashboardContainerArea`)を置く。

### 1.2 範囲

- 場所: `packages/features/dashboard_container`(features(1 機能 = 1 パッケージの画面・ルート・ハンドラ))
- 種類: Flutter パッケージ
- 参照: ワークスペースのルート `CLAUDE.md`(アーキテクチャ・規則)、`doc/SRS.md`(システム全体)、このライブラリの `doc/SDD.md`(設計)、`CLAUDE.md`(規則・仕様)。

## 2. 全体説明

### 2.1 利用元(このライブラリを使うもの)

`pms_app`(アプリ)、`app_core`(パッケージ)、`app_core/example`(example)、`organization`(パッケージ)、`plan_change`(パッケージ)、`production_plan`(パッケージ)、`purchasing`(パッケージ)、`quality`(パッケージ)、`resource`(パッケージ)、`sales`(パッケージ)

### 2.2 依存先(ワークスペース内)

`feature_shared`、`page_mediator_extension`、`settings_keeper`、`graph_provider`、`data_strategist`、`logger_provider`

テスト用: `theme_lib`、`data_test_harness`

依存は上から下への一方向だけ(`apps → features → core → ui / model_providers / infra → foundation`)。逆向き・同じ層どうし(features どうしなど)の依存を持たない。

### 2.3 制約

- 規則は `CLAUDE.md`(ルート・層・パッケージ)に従う。名前は Flutter の慣習、クラス名は意味が通る英語の名詞。
- 生成物(`*.g.dart`・`*.graphql.dart`・`strings*.g.dart` ほか)は手で編集しない。
- GraphQL へ通信する前に、メンテナンス中・セッション切れを確認する(アプリ側。`GraphqlAccessGuard`)。

## 3. 機能要件

このライブラリは、次の公開面(型・関数)を提供する。

| ID | 名前 | 種類 | 要求(ドキュメントコメントより) |
|---|---|---|---|
| FR-01 | `BaseAmountGraphRow` | クラス | 基準通貨に換算した金額の 1 行(出荷実績・受入実績など)。換算は DB のビューが済ませている。 |
| FR-02 | `baseAmountContent` | 関数 | 基準通貨の金額の時系列(バー+ライン)。棒は区切りごとの金額を「確定のレート」と「仮のレート」に積み、 |
| FR-03 | `CountContainerSize` | 列挙型 | コンテナの大きさ。ダッシュボードの横幅に対する割合で、表示できる件数の項目(タイル)の数が決まる。 |
| FR-04 | `CountTileSpec` | クラス | コンテナに並べる件数の項目(タイル)。1つにつき、フィルタグループ(区分・利害関係者など)を1つ対にする。 |
| FR-05 | `CountContainerSpec` | クラス | ダッシュボードに置く件数のコンテナ。 |
| FR-06 | `CountFilterOption` | クラス | フィルタグループの選択肢(例: 区分の「製品」、利害関係者の「顧客」)。 |
| FR-07 | `CountFilterGroup` | クラス | 件数の項目と対にするフィルタグループ(例: 区分、利害関係者(顧客・外部))。 |
| FR-08 | `ICountSource` | インターフェイス | 件数の元(出荷オーダー・進捗遅延など)。機能・アプリが提供し、`countSourcesProvider` で差し込む。 |
| FR-09 | `RepositoryCountSource` | クラス | `IDataRepository<int>`(件数を返す取得元)から数える標準の実装。 |
| FR-10 | `GraphContainerSize` | 列挙型 | グラフのコンテナの大きさ。ダッシュボードの横幅に対する割合(1/1・1/2)。高さは幅の 1/3 を基準にする(グラフの枠が決める)。 |
| FR-11 | `GraphContainerSpec` | クラス | ダッシュボードに置くグラフのコンテナ(カスタマイズできるウィジェット)。 |
| FR-12 | `GraphKind` | 列挙型 | グラフの種類。元([IGraphSource])が決める(グラフにできるものに限る)。 |
| FR-13 | `GraphContent` | クラス | グラフに出す中身(元が返す)。生成モデルの型は含めず、グラフの部品([graph_provider])の値だけを持つ。 |
| FR-14 | `RadarContent` | クラス | レーダー。[panels] は、レーダー 1 つ分のデータ(サブタイトルつき)。 |
| FR-15 | `BarLineContent` | クラス | バー+ライン。 |
| FR-16 | `BoxLineContent` | クラス | 箱ひげ+ライン。 |
| FR-17 | `IGraphSource` | インターフェイス | グラフの元(担当者の力量・金額・良品率など)。機能・アプリが提供し、`graphSourcesProvider` で差し込む(Strategy)。 |
| FR-18 | `graphSourcesProvider` | Riverpod プロバイダ | グラフの元の一覧。機能・アプリが提供して差し込む。既定は空。 |
| FR-19 | `GraphLocale` | クラス | グラフの文字の言語(元が表題・凡例・軸の名前を、使用言語の文字で作るときに使う)。 |
| FR-20 | `GraphRowPage` | クラス | 取得した 1 ページ分の行と、条件に合う全件数。生成モデルの型を機能の外へ出さないための型。 |
| FR-21 | `GraphRowFetch` | 型の別名 | 範囲で絞って 1 ページ読む関数。[filter] は PostGraphile の `filter`(列 → 演算子)。 |
| FR-22 | `graphRangeFilter` | 関数 | 範囲([GraphPeriod.from] 以上 [GraphPeriod.to] 未満)で、列 [field] を絞る `filter`。 |
| FR-23 | `parseGraphDate` | 関数 | 日付・日時の文字を読む(読めない・無いときは null)。日時の文字は端末の時刻にする。 |
| FR-24 | `graphNum` | 関数 | 数値(DB の BigFloat は文字列で届く)を読む。読めない・無いときは 0。 |
| FR-25 | `RowGraphSource` | クラス | 日付の列で範囲に絞って行を読み、グラフの中身を作る標準の元(Template Method)。 |
| FR-26 | `MetricValue` | クラス | 集計値(金額・人数・率など)。生成モデルの型は含めず、数値と単位と内訳だけを持つ値オブジェクト(Value Object)。 |
| FR-27 | `IMetricSource` | インターフェイス | 集計値の元(従業員数・売り上げ実績など)。機能が提供し、`metricSourcesProvider` で差し込む(Strategy)。 |
| FR-28 | `metricSourcesProvider` | Riverpod プロバイダ | 集計値の元の一覧。機能・アプリが提供して差し込む。既定は空。 |
| FR-29 | `DashboardContainerStrings` | 定数・その他 |  |
| FR-30 | `dashboardContainerStringsProvider` | 定数・その他 |  |
| FR-31 | `countSourcesProvider` | Riverpod プロバイダ | 件数の元の一覧。機能・アプリが提供して差し込む。既定は空。 |
| FR-32 | `DashboardContainersNotifier` | クラス |  |
| FR-33 | `CountQuery` | クラス | 件数を数える対象(件数の元・フィルタグループの項目)。 |
| FR-34 | `countProvider` | Riverpod プロバイダ | 件数。元が無いとき(`countSourcesProvider` に無い)は null。 |
| FR-35 | `DashboardGraphsNotifier` | クラス |  |
| FR-36 | `GraphQuery` | クラス | グラフを取り出す対象(グラフの元・範囲の単位・基準の日時)。基準は分まで(同じ分のあいだは同じ取得)。 |
| FR-37 | `DashboardContainerSettings` | クラス | ダッシュボードのコンテナの配置を保存する形(JSON)。 |
| FR-38 | `DashboardContainerOriginator` | クラス | コンテナの配置を保存・復元する持ち主。保存先は知らない(アプリが `settingsStorageProvider` で選ぶ)。 |
| FR-39 | `DashboardGraphSettings` | クラス | ダッシュボードのグラフのコンテナの配置を保存する形(JSON)。件数のコンテナとは別の保存先(別のキー)。 |
| FR-40 | `DashboardGraphOriginator` | クラス | グラフのコンテナの配置を保存・復元する持ち主。ユーザーごとに別の配置(件数のコンテナと同じ規則のキー)。 |
| FR-41 | `CountContainerView` | クラス | 件数のコンテナ。大きさ([CountContainerSize])に応じた数だけ、件数の項目を横に並べる |
| FR-42 | `CountTileView` | クラス | 件数の項目 1 つ。名前・レコード数の合計・対にするフィルタグループの選択。 |
| FR-43 | `DashboardContainerArea` | クラス | ダッシュボードに置く、コンテナの領域。 |
| FR-44 | `DashboardContainerEditor` | クラス | 配置の編集。コンテナと項目(タイル)の追加・削除、コンテナの並び替え・大きさを変える。 |
| FR-45 | `GraphContainerEditorSection` | クラス | グラフのコンテナの配置の編集(追加・削除・並び替え・元・大きさ・範囲)。変更はすぐに設定として保存する。 |
| FR-46 | `graphUnitLabel` | 関数 | 範囲の単位の表示名(使用言語)。 |
| FR-47 | `GraphContainerView` | クラス | グラフのコンテナ。上に範囲(時・日・月・年。選ぶと設定として保存)、下にグラフ(種類は元が決める)。 |

### 3.1 仕様の要点(`CLAUDE.md` より)

- **仕様**: 大きさは Full・1/2・1/4(`CountContainerSize`)。1つのコンテナに並べる件数の項目(タイル)は、Full が3つ、1/2 が2つ、1/4 が1つまで表示する(並べた項目の先頭から)。
- **構成**: | 種別 | ファイル | 内容 |
- **example**: `example/`に確認用アプリを置き、実装済みの機能の外観と動作を確認する。機能を追加したら、exampleとそのテスト(`example/test`)にも追加する。

## 4. 非機能要件

| ID | 要求 | このライブラリでの状態 |
|---|---|---|
| NFR-01 | ログ: 実行したときの、このライブラリが発生元のエラーだけを残す。ロガーは Riverpod(`loggerProvider`)から受ける | 該当の処理が無い、または呼び出し側が受け持つ |
| NFR-02 | 多言語: 表示する文字列は言語ファイル(slang)に置き、`localeProvider` で選ぶ | `slang.yaml` あり(`lib/src/i18n`) |
| NFR-03 | バレルファイル: 使う側は 1 行の import で解決できる | `lib/dashboard_container.dart` ほか |
| NFR-04 | JSON 化: 公開するクラスのインスタンスを、エラー追跡のために JSON にできる(復元の目的では使わない) | 必要な型だけ(各型の `toJson`) |
| NFR-05 | テスト: 通常のテストを持つ。サーバーを使うテストは `--exclude-tags server` で除外できる | 31 件(5 節) |
| NFR-06 | 依存の向き: 上から下への一方向だけ | 2.2 のとおり |
| NFR-07 | 生成物は手で編集しない | 生成の入口(`gql/*.yaml`・`tools/entity_gen`・`dart run slang`)から再生成する |

## 5. 検証(テストが確かめている要求)

テストファイル 8 件、テストケース 31 件。

- `test/base_amount_graph_test.dart`
  - 基準通貨の金額: 確定と仮のレートを別に積み、換算できない件数を折れ線にする
  - 範囲の外の行は数えない
- `test/dashboard_container_editor_test.dart`
  - コンテナを追加・並び替え・大きさの変更・削除でき、保存される
  - 項目の追加は上限(3つ)まで。元・フィルタグループ・項目の削除ができる
- `test/dashboard_container_test.dart`
  - 大きさごとに、表示できる件数の項目は 3・2・1
  - JSON にして読み戻せる。読めない項目は捨てる
  - 件数を返す取得元から、抽出条件つきで数える(page_mediator_extension のデータ取得)
  - 表示するタイミングで設定から読み込み、大きさに応じた数の項目を出す
  - コンテナの幅は、大きさの割合(Full は全幅、1/2、1/4)
  - 狭い画面では、どのコンテナも全幅。項目の数は大きさのとおり
  - フィルタグループの項目を選ぶと件数が変わり、設定として保存される
  - 元が登録されていない項目は、未設定と表示する
- `test/dashboard_owner_test.dart`
  - 配置の保存先の識別子は、ユーザーごとに違い、保存先の規則に合う
  - 持ち主を指定した持ち主は、その識別子で保存する
- `test/graph_container_test.dart`
  - JSON の往復。読めない値は捨て、単位・大きさが不明なら標準(月・1/2)
  - 件数のコンテナとは別のキー(ユーザーごと)で保存・復元する
  - 並び替え・削除
  - 3 種類のグラフが出る。範囲(標準は月)を選ぶと、その範囲で読み直して保存する
  - 幅 1/2 のレーダーは 1 行 2 つ(4 つなら 2 × 2)。元が無いときは「未設定」
  - 狭い画面では、1/2 も横幅いっぱい
  - 追加・元/大きさ/範囲の変更・並び替え・削除ができ、保存される
  - 元が無いときは追加できない
- `test/metric_source_test.dart`
  - 集計値の元は既定で空で、差し込める
- `test/row_graph_helpers_test.dart`
  - sumByBucket: 範囲外は数えず、同じ区切りは足す
  - ratioBoxLine: 折れ線は区切りごとの全体の率、行の無い区切りは全体の率で補う
  - ratioBoxLine: 行が無いときは 0
- `test/row_graph_source_test.dart`
  - 範囲の絞り込み: 日付の列は yyyy-MM-dd、日時の列は UTC の ISO 8601
  - 日付・数値の読み取り。読めないものは null・0
  - 言語: 日本語以外は英語の文字
  - 全ページを、全件数まで読み進めて、範囲の絞り込みを渡す
  - 空のページで止まる(無限に読まない)

## 補足(手書き)

<!-- manual:begin -->
<!-- manual:end -->

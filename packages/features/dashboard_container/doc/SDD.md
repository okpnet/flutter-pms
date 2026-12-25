# dashboard_container ソフトウェア設計記述(SDD)

> このファイルは `tools/doc_gen`(`dart run tools/doc_gen/bin/doc_gen.dart`)が、ソース・pubspec・CLAUDE.md・テストから生成した。手で足す内容は、末尾の「補足(手書き)」の枠の中に書く(再生成しても残る)。

## 1. 概要

dashboard_container: ダッシュボードに置く件数のコンテナ。レコード数の合計を、幅(Full・1/2・1/4)に応じた数だけ表示し、配置は設定として保存・復元する。

- 層: features(1 機能 = 1 パッケージの画面・ルート・ハンドラ)
- 要求は `doc/SRS.md`(同じフォルダ)に書く。システム全体の設計は、ルートの `doc/SDD.md`。

## 2. 構成

| 項目 | 内容 |
|---|---|
| 場所 | `packages/features/dashboard_container` |
| Dart ファイル(生成物を除く) | 20 |
| `lib/src` の分け方 | `graph(0)`、`i18n(1)`、`model(10)`、`settings(2)`、`view(5)` |
| 多言語(slang) | あり |
| example(単体で画面を確認するアプリ) | あり |
| 使い方・画面イメージ(`doc/contents`) | なし |

## 3. 公開面と主要な型

### 3.1 手書きの公開面

| 名前 | 種類 | 責務 | 定義 |
|---|---|---|---|
| `BaseAmountGraphRow` | クラス | 基準通貨に換算した金額の 1 行(出荷実績・受入実績など)。換算は DB のビューが済ませている。 | `lib/src/model/base_amount_graph.dart` |
| `baseAmountContent` | 関数 | 基準通貨の金額の時系列(バー+ライン)。棒は区切りごとの金額を「確定のレート」と「仮のレート」に積み、 | `lib/src/model/base_amount_graph.dart` |
| `CountContainerSize` | 列挙型 | コンテナの大きさ。ダッシュボードの横幅に対する割合で、表示できる件数の項目(タイル)の数が決まる。 | `lib/src/model/count_container_spec.dart` |
| `CountTileSpec` | クラス | コンテナに並べる件数の項目(タイル)。1つにつき、フィルタグループ(区分・利害関係者など)を1つ対にする。 | `lib/src/model/count_container_spec.dart` |
| `CountContainerSpec` | クラス | ダッシュボードに置く件数のコンテナ。 | `lib/src/model/count_container_spec.dart` |
| `CountFilterOption` | クラス | フィルタグループの選択肢(例: 区分の「製品」、利害関係者の「顧客」)。 | `lib/src/model/count_source.dart` |
| `CountFilterGroup` | クラス | 件数の項目と対にするフィルタグループ(例: 区分、利害関係者(顧客・外部))。 | `lib/src/model/count_source.dart` |
| `ICountSource` | インターフェイス | 件数の元(出荷オーダー・進捗遅延など)。機能・アプリが提供し、`countSourcesProvider` で差し込む。 | `lib/src/model/count_source.dart` |
| `RepositoryCountSource` | クラス | `IDataRepository<int>`(件数を返す取得元)から数える標準の実装。 | `lib/src/model/count_source.dart` |
| `GraphContainerSize` | 列挙型 | グラフのコンテナの大きさ。ダッシュボードの横幅に対する割合(1/1・1/2)。高さは幅の 1/3 を基準にする(グラフの枠が決める)。 | `lib/src/model/graph_container_spec.dart` |
| `GraphContainerSpec` | クラス | ダッシュボードに置くグラフのコンテナ(カスタマイズできるウィジェット)。 | `lib/src/model/graph_container_spec.dart` |
| `GraphKind` | 列挙型 | グラフの種類。元([IGraphSource])が決める(グラフにできるものに限る)。 | `lib/src/model/graph_source.dart` |
| `GraphContent` | クラス | グラフに出す中身(元が返す)。生成モデルの型は含めず、グラフの部品([graph_provider])の値だけを持つ。 | `lib/src/model/graph_source.dart` |
| `RadarContent` | クラス | レーダー。[panels] は、レーダー 1 つ分のデータ(サブタイトルつき)。 | `lib/src/model/graph_source.dart` |
| `BarLineContent` | クラス | バー+ライン。 | `lib/src/model/graph_source.dart` |
| `BoxLineContent` | クラス | 箱ひげ+ライン。 | `lib/src/model/graph_source.dart` |
| `IGraphSource` | インターフェイス | グラフの元(担当者の力量・金額・良品率など)。機能・アプリが提供し、`graphSourcesProvider` で差し込む(Strategy)。 | `lib/src/model/graph_source.dart` |
| `graphSourcesProvider` | Riverpod プロバイダ | グラフの元の一覧。機能・アプリが提供して差し込む。既定は空。 | `lib/src/model/graph_sources_provider.dart` |
| `GraphLocale` | クラス | グラフの文字の言語(元が表題・凡例・軸の名前を、使用言語の文字で作るときに使う)。 | `lib/src/model/row_graph_source.dart` |
| `GraphRowPage` | クラス | 取得した 1 ページ分の行と、条件に合う全件数。生成モデルの型を機能の外へ出さないための型。 | `lib/src/model/row_graph_source.dart` |
| `GraphRowFetch` | 型の別名 | 範囲で絞って 1 ページ読む関数。[filter] は PostGraphile の `filter`(列 → 演算子)。 | `lib/src/model/row_graph_source.dart` |
| `graphRangeFilter` | 関数 | 範囲([GraphPeriod.from] 以上 [GraphPeriod.to] 未満)で、列 [field] を絞る `filter`。 | `lib/src/model/row_graph_source.dart` |
| `parseGraphDate` | 関数 | 日付・日時の文字を読む(読めない・無いときは null)。日時の文字は端末の時刻にする。 | `lib/src/model/row_graph_source.dart` |
| `graphNum` | 関数 | 数値(DB の BigFloat は文字列で届く)を読む。読めない・無いときは 0。 | `lib/src/model/row_graph_source.dart` |
| `RowGraphSource` | クラス | 日付の列で範囲に絞って行を読み、グラフの中身を作る標準の元(Template Method)。 | `lib/src/model/row_graph_source.dart` |
| `MetricValue` | クラス | 集計値(金額・人数・率など)。生成モデルの型は含めず、数値と単位と内訳だけを持つ値オブジェクト(Value Object)。 | `lib/src/model/metric_source.dart` |
| `IMetricSource` | インターフェイス | 集計値の元(従業員数・売り上げ実績など)。機能が提供し、`metricSourcesProvider` で差し込む(Strategy)。 | `lib/src/model/metric_source.dart` |
| `metricSourcesProvider` | Riverpod プロバイダ | 集計値の元の一覧。機能・アプリが提供して差し込む。既定は空。 | `lib/src/model/metric_sources_provider.dart` |
| `DashboardContainerStrings` | 定数・その他 |  | `lib/src/i18n/strings_provider.dart` |
| `dashboardContainerStringsProvider` | 定数・その他 |  | `lib/src/i18n/strings_provider.dart` |
| `countSourcesProvider` | Riverpod プロバイダ | 件数の元の一覧。機能・アプリが提供して差し込む。既定は空。 | `lib/src/model/count_sources_provider.dart` |
| `DashboardContainersNotifier` | クラス |  | `lib/src/settings/dashboard_container_providers.dart` |
| `CountQuery` | クラス | 件数を数える対象(件数の元・フィルタグループの項目)。 | `lib/src/settings/dashboard_container_providers.dart` |
| `countProvider` | Riverpod プロバイダ | 件数。元が無いとき(`countSourcesProvider` に無い)は null。 | `lib/src/settings/dashboard_container_providers.dart` |
| `DashboardGraphsNotifier` | クラス |  | `lib/src/settings/dashboard_container_providers.dart` |
| `GraphQuery` | クラス | グラフを取り出す対象(グラフの元・範囲の単位・基準の日時)。基準は分まで(同じ分のあいだは同じ取得)。 | `lib/src/settings/dashboard_container_providers.dart` |
| `DashboardContainerSettings` | クラス | ダッシュボードのコンテナの配置を保存する形(JSON)。 | `lib/src/settings/dashboard_container_settings.dart` |
| `DashboardContainerOriginator` | クラス | コンテナの配置を保存・復元する持ち主。保存先は知らない(アプリが `settingsStorageProvider` で選ぶ)。 | `lib/src/settings/dashboard_container_settings.dart` |
| `DashboardGraphSettings` | クラス | ダッシュボードのグラフのコンテナの配置を保存する形(JSON)。件数のコンテナとは別の保存先(別のキー)。 | `lib/src/settings/dashboard_container_settings.dart` |
| `DashboardGraphOriginator` | クラス | グラフのコンテナの配置を保存・復元する持ち主。ユーザーごとに別の配置(件数のコンテナと同じ規則のキー)。 | `lib/src/settings/dashboard_container_settings.dart` |
| `CountContainerView` | クラス | 件数のコンテナ。大きさ([CountContainerSize])に応じた数だけ、件数の項目を横に並べる | `lib/src/view/count_container_view.dart` |
| `CountTileView` | クラス | 件数の項目 1 つ。名前・レコード数の合計・対にするフィルタグループの選択。 | `lib/src/view/count_container_view.dart` |
| `DashboardContainerArea` | クラス | ダッシュボードに置く、コンテナの領域。 | `lib/src/view/dashboard_container_area.dart` |
| `DashboardContainerEditor` | クラス | 配置の編集。コンテナと項目(タイル)の追加・削除、コンテナの並び替え・大きさを変える。 | `lib/src/view/dashboard_container_editor.dart` |
| `GraphContainerEditorSection` | クラス | グラフのコンテナの配置の編集(追加・削除・並び替え・元・大きさ・範囲)。変更はすぐに設定として保存する。 | `lib/src/view/graph_container_editor.dart` |
| `graphUnitLabel` | 関数 | 範囲の単位の表示名(使用言語)。 | `lib/src/view/graph_container_view.dart` |
| `GraphContainerView` | クラス | グラフのコンテナ。上に範囲(時・日・月・年。選ぶと設定として保存)、下にグラフ(種類は元が決める)。 | `lib/src/view/graph_container_view.dart` |

## 4. デザインパターン

| 型 | パターン(コメントの記述) | 定義 |
|---|---|---|
| `DashboardContainerOriginator` | Memento の Originator(settings_keeper) | `lib/src/settings/dashboard_container_settings.dart` |
| `DashboardGraphOriginator` | Memento の Originator(settings_keeper) | `lib/src/settings/dashboard_container_settings.dart` |

## 5. 依存関係

- 依存先(ワークスペース内): `feature_shared`、`page_mediator_extension`、`settings_keeper`、`graph_provider`、`data_strategist`、`logger_provider`
- テスト用: `theme_lib`、`data_test_harness`
- 利用元: `pms_app`(アプリ)、`app_core`(パッケージ)、`app_core/example`(example)、`organization`(パッケージ)、`plan_change`(パッケージ)、`production_plan`(パッケージ)、`purchasing`(パッケージ)、`quality`(パッケージ)、`resource`(パッケージ)、`sales`(パッケージ)
- 外部パッケージ: `flutter_riverpod`、`slang`

## 6. 設計上の決定(`CLAUDE.md` より)

- **仕様**: 大きさは Full・1/2・1/4(`CountContainerSize`)。1つのコンテナに並べる件数の項目(タイル)は、Full が3つ、1/2 が2つ、1/4 が1つまで表示する(並べた項目の先頭から)。
- **構成**: | 種別 | ファイル | 内容 |
- **example**: `example/`に確認用アプリを置き、実装済みの機能の外観と動作を確認する。機能を追加したら、exampleとそのテスト(`example/test`)にも追加する。

## 7. エラー処理・ログ

- このライブラリは、ログを直接出さない(エラーは例外・結果の型で呼び出し側へ返す)。
- エラーは、文字列ではなく種類(列挙型・例外の型)で持ち、画面が表示するときに文字にする。

## 8. テスト方針

テストファイル: `test/base_amount_graph_test.dart`(2)、`test/dashboard_container_editor_test.dart`(2)、`test/dashboard_container_test.dart`(8)、`test/dashboard_owner_test.dart`(2)、`test/graph_container_test.dart`(8)、`test/metric_source_test.dart`(1)、`test/row_graph_helpers_test.dart`(3)、`test/row_graph_source_test.dart`(5)

データの取得元は `IDataRepository`(`data_strategist`)で受け、テストは `data_test_harness`(`dev_dependencies` だけ)の代役を使う。サーバーを使うテストは `serverTest`(接続できなければ中止)で、サーバーのデータは変えない。

## 補足(手書き)

<!-- manual:begin -->
<!-- manual:end -->

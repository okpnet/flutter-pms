# graph_provider ソフトウェア設計記述(SDD)

> このファイルは `tools/doc_gen`(`dart run tools/doc_gen/bin/doc_gen.dart`)が、ソース・pubspec・CLAUDE.md・テストから生成した。手で足す内容は、末尾の「補足(手書き)」の枠の中に書く(再生成しても残る)。

## 1. 概要

graph_provider: ダッシュボードなどに置くグラフ(レーダー・累積バー+ライン・箱ひげ+ライン)の部品。fl_chart を使い、見た目は ThemeExtension(GraphTheme)で差し替える。theme_lib には依存しない。

- 層: ui(UI 基盤)
- 要求は `doc/SRS.md`(同じフォルダ)に書く。システム全体の設計は、ルートの `doc/SDD.md`。

## 2. 構成

| 項目 | 内容 |
|---|---|
| 場所 | `packages/ui/graph_provider` |
| Dart ファイル(生成物を除く) | 10 |
| `lib/src` の分け方 | (分けていない、または `lib/src` が無い) |
| 多言語(slang) | なし |
| example(単体で画面を確認するアプリ) | あり |
| 使い方・画面イメージ(`doc/contents`) | 1 件 |

## 3. 公開面と主要な型

### 3.1 手書きの公開面

| 名前 | 種類 | 責務 | 定義 |
|---|---|---|---|
| `AxisScale` | クラス | 軸の目盛り(0 から始まる最大値と間隔)。 | `lib/src/axis_scale.dart` |
| `compactNumber` | 関数 | 軸の数値を短くする(1,200 → 1.2K、3,400,000 → 3.4M)。通貨・単位は呼び出し側が付ける。 | `lib/src/axis_scale.dart` |
| `BarLineGraph` | クラス | バー+ライン(金額など)。棒は区分ごとの積み上げ(左の軸)、折れ線はその区切り(時点)の値(マーク付き。累計ではない)。 | `lib/src/bar_line_graph.dart` |
| `BoxLineGraph` | クラス | 箱ひげ+ライン(率など)。箱は四分位(Q1〜Q3)、中央値の線、ひげは最小〜最大(偏差の見え方)。 | `lib/src/box_line_graph.dart` |
| `GraphSeries` | クラス | 系列(1 本の線・1 つの区分)。[values] は軸・分類の順の値。 | `lib/src/graph_data.dart` |
| `RadarData` | クラス | レーダーチャートのデータ(担当者の力量など)。軸は 3 つ以上(2 つ以下では描けない)。 | `lib/src/graph_data.dart` |
| `BarLineData` | クラス | バー+ラインのデータ(金額など)。 | `lib/src/graph_data.dart` |
| `BoxStat` | クラス | 箱ひげ 1 件の統計(偏差)。`min ≤ q1 ≤ median ≤ q3 ≤ max`。 | `lib/src/graph_data.dart` |
| `BoxLineData` | クラス | 箱ひげ+ラインのデータ(率など)。分類ごとの箱ひげ(偏差)と、重ねる折れ線(平均・目標など)。 | `lib/src/graph_data.dart` |
| `GraphLegendEntry` | クラス | 凡例の 1 件。[line] が true のときは線(折れ線)、false は四角(棒・面)の印。 | `lib/src/graph_frame.dart` |
| `GraphLegendPosition` | 列挙型 | 凡例を置く位置(枠の上・左・右)。左・右は縦に並べる。 | `lib/src/graph_frame.dart` |
| `GraphFrame` | クラス | グラフの枠。**高さは幅の 1/3**(幅は置く側が決める。ダッシュボードでは全幅の 1/1・1/2)。 | `lib/src/graph_frame.dart` |
| `GraphRangeUnit` | 列挙型 | グラフの範囲の単位。範囲の長さと、横軸の区切り(分類)は単位で決まる。 | `lib/src/graph_period.dart` |
| `GraphPeriod` | クラス | グラフの範囲(時・日・月・年)。[end] を含む直前の 1 単位。標準は 1 か月([GraphPeriod.defaultPeriod])。 | `lib/src/graph_period.dart` |
| `GraphTheme` | クラス | グラフの見た目。`ThemeData.extensions` に入れて差し替える。 | `lib/src/graph_theme.dart` |
| `RadarGraph` | クラス | レーダーチャート(担当者の力量など)。複数のデータ([panels])を、横に並べた複数のレーダーチャートで出す。 | `lib/src/radar_graph.dart` |

## 4. デザインパターン

| 型 | パターン(コメントの記述) | 定義 |
|---|---|---|
| `GraphTheme` | Strategy(見た目の決め方を、テーマの側が差し替える) | `lib/src/graph_theme.dart` |

## 5. 依存関係

- 依存先(ワークスペース内): なし
- 利用元: `dashboard_container`(パッケージ)、`dashboard_container/example`(example)、`organization`(パッケージ)、`plan_change`(パッケージ)、`production_plan`(パッケージ)、`purchasing`(パッケージ)、`quality`(パッケージ)、`sales`(パッケージ)、`simulation`(パッケージ)、`theme_lib`(パッケージ)
- 外部パッケージ: `fl_chart`

## 6. 設計上の決定(`CLAUDE.md` より)

- **設計**: 種類は 3 つ(例からの出発。種類・出来映えの基準は、`example` の見本を見て決める)。
- **構成**: | 場所 | 内容 |
- **example とテスト**: `example/`(Windows 向け。`flutter run -d windows`)。範囲(時・日・月・年。標準は月)・幅(1/1・1/2)・表示モード(システム・ライト・ダーク)を切り替えて、3 種類を並べる(データは範囲から作る見本)。見た目の評価はこの見本で行う。

## 7. エラー処理・ログ

- このライブラリは、ログを直接出さない(エラーは例外・結果の型で呼び出し側へ返す)。
- エラーは、文字列ではなく種類(列挙型・例外の型)で持ち、画面が表示するときに文字にする。

## 8. テスト方針

テストファイル: `test/graph_provider_test.dart`(25)

データの取得元は `IDataRepository`(`data_strategist`)で受け、テストは `data_test_harness`(`dev_dependencies` だけ)の代役を使う。サーバーを使うテストは `serverTest`(接続できなければ中止)で、サーバーのデータは変えない。

## 補足(手書き)

<!-- manual:begin -->
<!-- manual:end -->

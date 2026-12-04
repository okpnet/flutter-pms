# graph_provider

ダッシュボードなどに置くグラフの部品(`fl_chart`)。ルートの `CLAUDE.md` と `packages/features/CLAUDE.md` の[規則/仕様]を適用する。
グラフの見た目を変えるときは、ここ(と `GraphTheme`)だけを直す。ダッシュボードに置く「カスタマイズできるウィジェット」(範囲・種類の設定・保存)は、このライブラリを使う側(`dashboard_container` の拡張)が持つ。

## 設計
1.  種類は 3 つ(例からの出発。種類・出来映えの基準は、`example` の見本を見て決める)。
    | 部品 | 用途の例 | 描き方 |
    |---|---|---|
    | `RadarGraph` | 担当者の力量 | `fl_chart` の `RadarChart`。データごとに 1 つのレーダーを横に並べる(1 行に 幅 1/2 で 2 つ・1/1 で 4 つ。`columns`)。1 つのレーダーに 1 つのサブタイトル。系列 = 現在・目標など。凡例は左・右・上を選ぶ。軸は 3 つ以上 |
    | `BarLineGraph` | 金額 | 区分ごとの**積み上げ棒**(左の軸)+ **その区切り(時点)の値の折れ線**(マーク付き。累計ではない)。折れ線が棒と同じ単位なら軸を共有(`sharedAxis`)、別の単位なら右に別の軸 |
    | `BoxLineGraph` | 率 | **箱ひげ**(Q1〜Q3 の箱・中央値・最小〜最大のひげ)+ 平均などの折れ線(マーク付き) |
1.  `fl_chart` は、棒と折れ線を 1 つのグラフにできず、箱ひげも持たない。棒・箱は `BarChart`、折れ線・ひげ・中央値は `LineChart` を**同じ大きさで重ねて**描く(`OverlayAxes`。軸の予約幅・X の範囲をそろえ、上のグラフは目盛りの文字を出さずに幅だけを予約する)。触れる操作(吹き出し)は下の棒のグラフだけ。上は `IgnorePointer`。
1.  枠は `GraphFrame`: **高さ = 幅の 1/3**(`heightRatio`。幅は置く側が決める。ダッシュボードでは全幅の 1/1・1/2)、**上部の中央に表題**、その下に凡例(区分を色だけで伝えないため)。
1.  見た目は `GraphTheme`(`ThemeExtension`)で決める。系列の色(`palette`・`seriesColor`)・棒の太さ(`barWidth`)・線の太さ(`lineWidth`)・点の大きさ(`pointRadius`)・ひげ・箱の枠・罫線・レーダーの塗りと目盛りの数・表題と軸の文字様式。`ThemeData.extensions` に入れて差し替える(依存の注入。`LoadingTheme` と同じ)。入れなければ、現在の `ColorScheme` から作る(`GraphTheme.fromScheme`)。**`theme_lib` には依存しない**。`theme_lib` の `ThemeBuilder` が、すべてのテーマに `GraphTheme.fromScheme` を入れる(系列の色 = primary・secondary・tertiary + primary の色相をずらした 3 色)。区分の色が足りない・別の色にしたいテーマが出たら、テーマの色の個別上書きに足す。
1.  範囲(`GraphPeriod`・`GraphRangeUnit`): 時(5 分ごと 12 区切り)・日(1 時間ごと 24 区切り)・月(1 日ごと)・年(1 か月ごと 12 区切り)。**標準は 1 か月**(`GraphPeriod.defaultPeriod`)。範囲から横軸の区切りと時間の幅を決めるだけ。範囲の設定の保存と、データの取得は使う側。
1.  データの型(`RadarData`・`BarLineData`・`BoxLineData`・`BoxStat`・`GraphSeries`)は純粋な値で、JSON にできる(`toJson`。エラーの追跡用)。棒の合計は `BarLineData` が計算する(折れ線は呼び出し側が渡した値のまま)。箱ひげの四分位は `BoxStat.fromValues`(線形補間)。
1.  **小さいときの扱い**: 枠の各行(表題・凡例・軸名・サブタイトル)は固定の高さで、あふれない(凡例は収まるように縮小)。幅が最小幅(`minWidth`。標準 200)より狭い、または表題・凡例・軸名を除いたグラフの高さが `GraphFrame.minChartHeight`(48)に満たないときは、グラフの代わりに「表示できません」(`unavailableText`。ローカライズした文字を渡す)を出す。どんな大きさでも例外を出さない(テストで幅 1〜1400 を確認)。レーダーは、1 つ 150 以上の幅で並べられる数だけを 1 行に並べ、収まらない分は**折り返す**(1 行の数は `columns` が上限で、多いデータは折り返して全部出す。幅 1/2 は 1 行 2 つで 4 つなら 2×2、幅 1/1 は 1 行 4 つ)。縦横が同じ形のため、枠の高さは「幅の 1/3」と「行数 × 1 行の高さ(セルの幅を 150〜220 に収めた値)」の大きいほう(`GraphFrame.chartHeight`。4 つ横 1 列は従来どおり幅の 1/3)。幅 500 未満では凡例を上にする。幅 1/2 をタブレット・スマートフォンで 1/1 にするのは、使う側(カスタマイズ Widget。`view_responsiveness`)の役目(example は幅 840 未満で 1/1)。
1.  棒・箱の角は標準でシャープ(`barRadius` = 0)。折れ線のマークの標準は半径 2(`pointRadius`)で、`markRadius` で変えられる。
1.  文言は持たない(表題・サブタイトル・凡例・軸の名前は、呼び出し側が多言語にして生成の前に渡す。軸・吹き出しの値の書式は `valueFormat`)。ログは持たない。

## 構成
| 場所 | 内容 |
|---|---|
| `lib/graph_provider.dart` | 公開のバレル |
| `lib/src/graph_theme.dart` | `GraphTheme`(`ThemeExtension`) |
| `lib/src/graph_data.dart` | データの型 |
| `lib/src/graph_period.dart` | 範囲 |
| `lib/src/graph_frame.dart` | 枠(表題・凡例・高さ = 幅の 1/3) |
| `lib/src/overlay_axes.dart` | 棒と折れ線を重ねるときの軸・点(マーク) |
| `lib/src/axis_scale.dart` | きりのよい目盛り・数値の短縮(1.2K) |
| `lib/src/radar_graph.dart`・`bar_line_graph.dart`・`box_line_graph.dart` | 3 種類のグラフ |

## example とテスト
1.  `example/`(Windows 向け。`flutter run -d windows`)。範囲(時・日・月・年。標準は月)・幅(1/1・1/2)・表示モード(システム・ライト・ダーク)を切り替えて、3 種類を並べる(データは範囲から作る見本)。見た目の評価はこの見本で行う。
1.  `test/graph_provider_test.dart`(データ・範囲・軸・テーマ・描画・高さ = 幅の 1/3)、`example/test/widget_test.dart`。サーバーには接続しない。`packages/ui/theme_lib/test/graph_theme_test.dart` が、全テーマへの登録を確認する。

## 規則/仕様
1.  ディリクトリ/ファイル
    1.  生成結果のレポートは`doc/log`ディリクトリにファイル名`年月日_4桁ゼロ埋の番号.md`として保存する。
        1.  同じ年月日、同じ番号に対する追加変更は`年月日_4桁ゼロ埋の番号_add_1からの連番.md`として保存する。
    2.  使い方などは`doc/contents`に保存する(`usage.md`)。
    3.  最終的にこの`CLAUDE.md`へ統合される追加、変更の指示は`issue`ディリクトリに`年月日_4桁ゼロ埋の番号.md`として保存する。統合時、削除指示が無い限り`issue`・`doc/log`の中を削除しない。
2.  命名規則: Flutter の規則に従う。クラス名はデザインパターンがわかる、または意味が通る英語の名詞。プリフィクスにライブラリ名をつけない。
3.  バレルファイルにまとめる(`lib/graph_provider.dart`)。
4.  インスタンスの JSON 化: データの型は `toJson` を持つ(復元は目的にしない)。
5.  GoF デザインパターン: 名前に含めない場合は、コメントにパターン名を書く(`GraphTheme` は Strategy)。

## 規則: プロジェクト間をまたぐ指示
指示や実装が、プロジェクト(アプリ・ライブラリ)をまたいで行われるときの`issue`・`doc/log`の扱い。
1.  指示をしたプロジェクト: `doc/log`に、指示の内容・指示した先のプロジェクト・実施した結果を記録する。
2.  指示を受けたプロジェクト: 指示の内容と、指示をしたプロジェクトを`issue`に追加し、実施した結果を`doc/log`に記録する。

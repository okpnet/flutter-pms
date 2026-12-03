/// ダッシュボードなどに置くグラフの部品(`fl_chart`)。
///
/// グラフは [GraphFrame](表題・凡例・高さ = 幅の 1/3)に、種類ごとのグラフ(レーダー・累積バー+ライン・
/// 箱ひげ+ライン)を入れる。見た目は [GraphTheme](`ThemeData.extensions`)で差し替える。使い方は `doc/contents/usage.md`。
library;

export 'src/axis_scale.dart' show AxisScale, compactNumber;
export 'src/bar_line_graph.dart';
export 'src/box_line_graph.dart';
export 'src/graph_data.dart';
export 'src/graph_frame.dart';
export 'src/graph_period.dart';
export 'src/graph_theme.dart';
export 'src/radar_graph.dart';

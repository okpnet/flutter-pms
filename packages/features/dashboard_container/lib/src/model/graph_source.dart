import 'package:graph_provider/graph_provider.dart';

/// グラフの種類。元([IGraphSource])が決める(グラフにできるものに限る)。
enum GraphKind {
  /// レーダー(例: 担当者の力量)。
  radar,

  /// 積み上げバー+折れ線(例: 金額)。
  barLine,

  /// 箱ひげ+折れ線(例: 率)。
  boxLine,
}

/// グラフに出す中身(元が返す)。生成モデルの型は含めず、グラフの部品([graph_provider])の値だけを持つ。
///
/// 文字(軸の名前・凡例・サブタイトル)は、元が使用言語に合わせて作って渡す(このライブラリは文言を持たない)。
sealed class GraphContent {
  const GraphContent();

  GraphKind get kind;
}

/// レーダー。[panels] は、レーダー 1 つ分のデータ(サブタイトルつき)。
class RadarContent extends GraphContent {
  const RadarContent({required this.panels});

  final List<RadarData> panels;

  @override
  GraphKind get kind => GraphKind.radar;
}

/// バー+ライン。
class BarLineContent extends GraphContent {
  const BarLineContent({
    required this.data,
    this.valueFormat,
    this.valueAxisName,
    this.lineAxisName,
    this.categoryAxisName,
  });

  final BarLineData data;

  /// 値の表示(軸・吹き出し)。通貨の記号などは元が付ける。
  final String Function(double)? valueFormat;
  final String? valueAxisName;
  final String? lineAxisName;
  final String? categoryAxisName;

  @override
  GraphKind get kind => GraphKind.barLine;
}

/// 箱ひげ+ライン。
class BoxLineContent extends GraphContent {
  const BoxLineContent({
    required this.data,
    this.valueFormat,
    this.boxLabel = '',
    this.valueAxisName,
    this.categoryAxisName,
  });

  final BoxLineData data;
  final String Function(double)? valueFormat;

  /// 凡例に出す箱の名前。
  final String boxLabel;
  final String? valueAxisName;
  final String? categoryAxisName;

  @override
  GraphKind get kind => GraphKind.boxLine;
}

/// グラフの元(担当者の力量・金額・良品率など)。機能・アプリが提供し、`graphSourcesProvider` で差し込む(Strategy)。
/// 件数の元(`ICountSource`)・集計値の元(`IMetricSource`)と並ぶ。データは view・照会から取る。
abstract interface class IGraphSource {
  String get key;

  /// 表題(使用言語の文字)。
  String get label;

  /// グラフの種類。
  GraphKind get kind;

  /// [period](範囲)のデータ。横軸の区切りは [GraphPeriod.bucketCount]・[GraphPeriod.bucketLabels]。
  Future<GraphContent> load(GraphPeriod period);
}

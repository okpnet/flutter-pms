import 'package:graph_provider/graph_provider.dart' show GraphRangeUnit;

/// グラフのコンテナの大きさ。ダッシュボードの横幅に対する割合(1/1・1/2)。高さは幅の 1/3 を基準にする(グラフの枠が決める)。
enum GraphContainerSize {
  /// 横幅いっぱい(1/1)。
  full('full', 1),

  /// 横幅の 1/2。
  half('half', 0.5);

  const GraphContainerSize(this.code, this.fraction);

  /// 保存する値。
  final String code;

  /// 横幅に対する割合。
  final double fraction;

  static GraphContainerSize fromCode(Object? code) =>
      GraphContainerSize.values.where((s) => s.code == code).firstOrNull ??
      GraphContainerSize.half;
}

/// ダッシュボードに置くグラフのコンテナ(カスタマイズできるウィジェット)。
/// 1 つにつき、グラフの元([sourceKey])・大きさ・範囲(時・日・月・年)を持つ。種類(レーダー・バー+ライン・
/// 箱ひげ+ライン)は元が決める(グラフにできるものに限る)。
class GraphContainerSpec {
  const GraphContainerSpec({
    required this.id,
    required this.sourceKey,
    this.size = GraphContainerSize.half,
    this.unit = GraphRangeUnit.month,
  });

  final String id;

  /// グラフの元(`IGraphSource.key`)。
  final String sourceKey;

  final GraphContainerSize size;

  /// 範囲の単位。標準は月(1 か月)。
  final GraphRangeUnit unit;

  GraphContainerSpec copyWith({
    String? sourceKey,
    GraphContainerSize? size,
    GraphRangeUnit? unit,
  }) => GraphContainerSpec(
    id: id,
    sourceKey: sourceKey ?? this.sourceKey,
    size: size ?? this.size,
    unit: unit ?? this.unit,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'sourceKey': sourceKey,
    'size': size.code,
    'unit': unit.name,
  };

  /// 読めない値は null(そのコンテナは捨てる)。単位・大きさが読めないときは標準(月・1/2)。
  static GraphContainerSpec? tryFromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    final sourceKey = json['sourceKey'];
    if (id is! String || sourceKey is! String) return null;
    return GraphContainerSpec(
      id: id,
      sourceKey: sourceKey,
      size: GraphContainerSize.fromCode(json['size']),
      unit:
          GraphRangeUnit.values
              .where((u) => u.name == json['unit'])
              .firstOrNull ??
          GraphRangeUnit.month,
    );
  }
}

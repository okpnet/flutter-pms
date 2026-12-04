import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:graph_provider/graph_provider.dart';

import '../i18n/strings_provider.dart';
import '../model/graph_container_spec.dart';
import '../model/graph_source.dart';
import '../model/graph_sources_provider.dart';
import '../settings/dashboard_container_providers.dart';

/// 範囲の単位の表示名(使用言語)。
String graphUnitLabel(DashboardContainerStrings t, GraphRangeUnit unit) =>
    switch (unit) {
      GraphRangeUnit.hour => t.graph.unit.hour,
      GraphRangeUnit.day => t.graph.unit.day,
      GraphRangeUnit.month => t.graph.unit.month,
      GraphRangeUnit.year => t.graph.unit.year,
    };

/// グラフのコンテナ。上に範囲(時・日・月・年。選ぶと設定として保存)、下にグラフ(種類は元が決める)。
///
/// 幅は置く側が決める(1/1・1/2)。高さは幅の 1/3 を基準にグラフの枠が決める(レーダーは行数で高くなる)。
/// 表題・軸の名前・凡例は、元が使用言語の文字にして渡す。
class GraphContainerView extends ConsumerWidget {
  const GraphContainerView({super.key, required this.spec});

  final GraphContainerSpec spec;

  /// レーダーを 1 行に並べる数(幅 1/1 は 4、1/2 は 2)。
  int get _radarColumns => spec.size == GraphContainerSize.full
      ? RadarGraph.columnsForFull
      : RadarGraph.columnsForHalf;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(dashboardContainerStringsProvider);
    final source = ref
        .watch(graphSourcesProvider)
        .where((s) => s.key == spec.sourceKey)
        .firstOrNull;
    final content = source == null
        ? null
        : ref.watch(
            graphContentProvider(
              GraphQuery(sourceKey: spec.sourceKey, unit: spec.unit),
            ),
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        _RangeSelector(spec: spec, label: t.graph.range, t: t),
        const SizedBox(height: 4),
        if (source == null)
          _Message(text: t.graph.sourceMissing)
        else
          content!.when(
            data: (c) => c == null
                ? _Message(text: t.graph.sourceMissing)
                : _graph(source, c, t),
            loading: () => _Message(text: t.loading),
            error: (_, _) => _Message(text: t.failed),
          ),
      ],
    );
  }

  Widget _graph(
    IGraphSource source,
    GraphContent c,
    DashboardContainerStrings t,
  ) => switch (c) {
    RadarContent() => RadarGraph(
      key: ValueKey('graph:${spec.id}'),
      title: source.label,
      panels: c.panels,
      columns: _radarColumns,
      unavailableText: t.graph.unavailable,
    ),
    BarLineContent() => BarLineGraph(
      key: ValueKey('graph:${spec.id}'),
      title: source.label,
      data: c.data,
      valueFormat: c.valueFormat,
      valueAxisName: c.valueAxisName,
      lineAxisName: c.lineAxisName,
      categoryAxisName: c.categoryAxisName,
      unavailableText: t.graph.unavailable,
    ),
    BoxLineContent() => BoxLineGraph(
      key: ValueKey('graph:${spec.id}'),
      title: source.label,
      data: c.data,
      valueFormat: c.valueFormat,
      boxLabel: c.boxLabel,
      valueAxisName: c.valueAxisName,
      categoryAxisName: c.categoryAxisName,
      unavailableText: t.graph.unavailable,
    ),
  };
}

/// 範囲の選択(時・日・月・年)。選んだ単位は設定として保存する。
class _RangeSelector extends ConsumerWidget {
  const _RangeSelector({
    required this.spec,
    required this.label,
    required this.t,
  });

  final GraphContainerSpec spec;
  final String label;
  final DashboardContainerStrings t;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Align(
      alignment: Alignment.centerRight,
      child: PopupMenuButton<GraphRangeUnit>(
        key: ValueKey('graphRange:${spec.id}'),
        tooltip: label,
        initialValue: spec.unit,
        onSelected: (unit) => ref
            .read(dashboardGraphsProvider.notifier)
            .update(spec.id, unit: unit),
        itemBuilder: (context) => [
          for (final u in GraphRangeUnit.values)
            PopupMenuItem(value: u, child: Text(graphUnitLabel(t, u))),
        ],
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '$label: ${graphUnitLabel(t, spec.unit)}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const Icon(Icons.arrow_drop_down, size: 18),
          ],
        ),
      ),
    );
  }
}

/// 読み込み中・取得できない・元が無いときの枠(高さは幅の 1/3。グラフと同じ大きさ)。
class _Message extends StatelessWidget {
  const _Message({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : 300.0;
        return SizedBox(
          height: width * GraphFrame.heightRatio,
          child: Card(
            margin: EdgeInsets.zero,
            child: Center(
              child: Text(text, style: Theme.of(context).textTheme.bodySmall),
            ),
          ),
        );
      },
    );
  }
}

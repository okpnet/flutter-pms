import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:graph_provider/graph_provider.dart' show GraphRangeUnit;

import '../i18n/strings_provider.dart';
import '../model/graph_container_spec.dart';
import '../model/graph_sources_provider.dart';
import '../settings/dashboard_container_providers.dart';
import 'graph_container_view.dart';

/// グラフのコンテナの配置の編集(追加・削除・並び替え・元・大きさ・範囲)。変更はすぐに設定として保存する。
/// `DashboardContainerEditor` の中に置かれる。
class GraphContainerEditorSection extends ConsumerWidget {
  const GraphContainerEditorSection({super.key, required this.newId});

  /// 識別子を作る関数(件数のコンテナと同じ規則)。
  final String Function(String prefix) newId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(dashboardContainerStringsProvider);
    final graphs = ref.watch(dashboardGraphsProvider);
    final sources = ref.watch(graphSourcesProvider);
    final notifier = ref.read(dashboardGraphsProvider.notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        Text(t.graph.edit.title, style: Theme.of(context).textTheme.titleSmall),
        if (graphs.isEmpty) Text(t.graph.edit.empty),
        for (final g in graphs)
          _GraphEditor(key: ValueKey('graphEditor:${g.id}'), spec: g),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.icon(
            key: const ValueKey('addGraph'),
            icon: const Icon(Icons.add),
            label: Text(t.graph.edit.add),
            onPressed: sources.isEmpty
                ? null
                : () => notifier.addGraph(
                    GraphContainerSpec(
                      id: newId('g'),
                      sourceKey: sources.first.key,
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}

class _GraphEditor extends ConsumerWidget {
  const _GraphEditor({super.key, required this.spec});

  final GraphContainerSpec spec;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(dashboardContainerStringsProvider);
    final sources = ref.watch(graphSourcesProvider);
    final notifier = ref.read(dashboardGraphsProvider.notifier);
    final source = sources.where((s) => s.key == spec.sourceKey).firstOrNull;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          spacing: 8,
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                key: ValueKey('graphSource:${spec.id}'),
                initialValue: source?.key,
                decoration: InputDecoration(labelText: t.graph.edit.source),
                items: [
                  for (final s in sources)
                    DropdownMenuItem(value: s.key, child: Text(s.label)),
                ],
                onChanged: (key) {
                  if (key != null) notifier.update(spec.id, sourceKey: key);
                },
              ),
            ),
            DropdownButton<GraphContainerSize>(
              key: ValueKey('graphSize:${spec.id}'),
              value: spec.size,
              items: [
                for (final s in GraphContainerSize.values)
                  DropdownMenuItem(
                    value: s,
                    child: Text(
                      s == GraphContainerSize.full
                          ? t.graph.edit.size.full
                          : t.graph.edit.size.half,
                    ),
                  ),
              ],
              onChanged: (s) {
                if (s != null) notifier.update(spec.id, size: s);
              },
            ),
            DropdownButton<GraphRangeUnit>(
              key: ValueKey('graphUnit:${spec.id}'),
              value: spec.unit,
              items: [
                for (final u in GraphRangeUnit.values)
                  DropdownMenuItem(value: u, child: Text(graphUnitLabel(t, u))),
              ],
              onChanged: (u) {
                if (u != null) notifier.update(spec.id, unit: u);
              },
            ),
            IconButton(
              key: ValueKey('graphUp:${spec.id}'),
              tooltip: t.edit.moveUp,
              icon: const Icon(Icons.arrow_upward),
              onPressed: () => notifier.moveGraph(spec.id, -1),
            ),
            IconButton(
              key: ValueKey('graphDown:${spec.id}'),
              tooltip: t.edit.moveDown,
              icon: const Icon(Icons.arrow_downward),
              onPressed: () => notifier.moveGraph(spec.id, 1),
            ),
            IconButton(
              key: ValueKey('graphDelete:${spec.id}'),
              tooltip: t.edit.delete,
              icon: const Icon(Icons.delete_outline),
              onPressed: () => notifier.removeGraph(spec.id),
            ),
          ],
        ),
      ),
    );
  }
}

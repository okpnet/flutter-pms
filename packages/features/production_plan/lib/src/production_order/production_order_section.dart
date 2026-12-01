import 'package:entity_screens/entity_screens.dart';
import 'package:feature_shared/feature_shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../i18n/strings_provider.dart';

/// 生産指示(1 つの生産品目の明細)。資材計画 1 件(= 生産する品目)の編集画面の下に、その品目の
/// 生産計画と、それぞれの作業指示(作業・工程順・開始・完了)を出す。
///
/// - 作業指示の行は、ドラッグで並べ替えられる(工程順 `sequence` を 1 から振り直し、変わった行だけ保存する。
///   失敗したときは、読み直して元の並びに戻す)。
/// - 作業指示の行を押すと、作業指示の編集へ。生産計画の「作業指示を追加」で、その生産計画に作業指示を足す。
/// - 取得元は登録簿([EntityCatalog])から引く(機能の取得元の実装を知らない)。閲覧のみの画面(照会)は含めない。
class ProductionOrderSection extends ConsumerStatefulWidget {
  const ProductionOrderSection({super.key, required this.resourcePlanId});

  /// 資材計画(生産指示)の ID。
  final String resourcePlanId;

  @override
  ConsumerState<ProductionOrderSection> createState() => _ProductionOrderSectionState();
}

class _Plan {
  const _Plan(this.record, this.works);

  final EntityRecord record;
  final List<EntityRecord> works;
}

class _ProductionOrderSectionState extends ConsumerState<ProductionOrderSection> {
  List<_Plan> _plans = const [];
  Map<String, String> _tasks = const {};
  bool _loaded = false;
  bool _failed = false;
  bool _busy = false;
  bool _actionFailed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  EntityCatalog get _catalog => ref.read(entityCatalogProvider);

  static int _order(EntityRecord r) => int.tryParse(r.valueOf('sequence')) ?? 1 << 30;

  Future<void> _load() async {
    try {
      final catalog = _catalog;
      final opsRepo = catalog.repository('opsplan');
      final workRepo = catalog.repository('workplan');
      if (opsRepo == null || workRepo == null) throw StateError('取得元がありません');
      final ops = await opsRepo.findByParent(widget.resourcePlanId);
      final plans = <_Plan>[];
      for (final p in ops) {
        final works = [...await workRepo.findByParent(p.id)]..sort((a, b) => _order(a).compareTo(_order(b)));
        plans.add(_Plan(p, works));
      }
      final tasks = {for (final o in await catalog.options('task')) o.id: o.label};
      if (!mounted) return;
      setState(() {
        _plans = plans;
        _tasks = tasks;
        _loaded = true;
        _failed = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _loaded = true;
          _failed = true;
        });
      }
    }
  }

  /// ドロップのあと: 工程順を 1 から振り直し、変わった行だけ保存する。失敗しても、読み直して元に戻す。
  Future<void> _reorder(_Plan plan, int oldIndex, int newIndex) async {
    if (_busy) return;
    if (newIndex == oldIndex) return;
    final ordered = [...plan.works];
    final moved = ordered.removeAt(oldIndex);
    ordered.insert(newIndex, moved);
    setState(() {
      _busy = true;
      _actionFailed = false;
      // 先に画面を並べ替える(保存の失敗は、読み直して戻す)
      _plans = [for (final p in _plans) if (p.record.id == plan.record.id) _Plan(p.record, ordered) else p];
    });
    try {
      final repo = _catalog.repository('workplan')!;
      for (var i = 0; i < ordered.length; i++) {
        final want = '${i + 1}';
        final r = ordered[i];
        if (r.valueOf('sequence') != want) {
          await repo.save(r.copyWith(values: {...r.values, 'sequence': want}));
        }
      }
    } catch (_) {
      if (mounted) setState(() => _actionFailed = true);
    }
    if (mounted) await _load();
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _openWork(String id) async {
    await ref.read(commandBusProvider).execute(EntityEditDestination('workplan', id: id));
    if (mounted) await _load();
  }

  Future<void> _addWork(_Plan plan) async {
    await ref.read(commandBusProvider).execute(EntityEditDestination('workplan', parentId: plan.record.id));
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(productionPlanStringsProvider).productionOrder;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.title, style: text.titleMedium),
          const SizedBox(height: 4),
          Text(s.hint, style: text.bodySmall),
          if (_actionFailed)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(s.actionFailed, key: const Key('po-action-failed'), style: TextStyle(color: scheme.error)),
            ),
          const SizedBox(height: 12),
          if (!_loaded)
            const Center(child: CircularProgressIndicator())
          else if (_failed)
            Text(s.loadFailed, key: const Key('po-load-failed'), style: TextStyle(color: scheme.error))
          else if (_plans.isEmpty)
            Text(s.empty, key: const Key('po-empty'), style: text.bodySmall)
          else
            for (var i = 0; i < _plans.length; i++) _planCard(context, s, i, _plans[i]),
        ],
      ),
    );
  }

  Widget _planCard(BuildContext context, dynamic s, int index, _Plan plan) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final r = plan.record;
    final stopped = r.valueOf('stop') == flagOn;
    final discontinued = r.valueOf('discontinue') == flagOn;
    final deadline = r.valueOf('deadline');
    return Card(
      key: ValueKey('po-plan-${r.id}'),
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text((s.planTitle as dynamic)(n: index + 1) as String, style: text.titleSmall),
                Text((s.planSummary as dynamic)(quantity: r.valueOf('quantity'), deadline: deadline.isEmpty ? '-' : deadline) as String, style: text.bodyMedium),
                if (stopped) Chip(label: Text(s.stopped as String), visualDensity: VisualDensity.compact),
                if (discontinued) Chip(label: Text(s.discontinued as String), visualDensity: VisualDensity.compact),
                TextButton.icon(
                  key: ValueKey('po-add-${r.id}'),
                  onPressed: _busy ? null : () => _addWork(plan),
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(s.addWork as String),
                ),
              ],
            ),
            if (plan.works.isEmpty)
              Padding(padding: const EdgeInsets.only(top: 8), child: Text(s.noWorks as String, style: text.bodySmall))
            else
              ReorderableListView(
                key: ValueKey('po-works-${r.id}'),
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                onReorderItem: (o, n) => _reorder(plan, o, n),
                children: [
                  for (var i = 0; i < plan.works.length; i++)
                    _workTile(context, s, scheme, i, plan.works[i]),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _workTile(BuildContext context, dynamic s, ColorScheme scheme, int index, EntityRecord w) {
    final task = _tasks[w.valueOf('mstr_task_id')] ?? w.valueOf('mstr_task_id');
    final start = w.valueOf('start_at');
    final end = w.valueOf('completion_at');
    final period = [if (start.isNotEmpty) start, if (end.isNotEmpty) end].join(' 〜 ');
    return ListTile(
      key: ValueKey('po-work-${w.id}'),
      dense: true,
      contentPadding: const EdgeInsets.only(left: 4, right: 8),
      leading: CircleAvatar(radius: 12, child: Text('${index + 1}', style: const TextStyle(fontSize: 12))),
      title: Text(task),
      subtitle: period.isEmpty ? null : Text(period),
      trailing: ReorderableDragStartListener(index: index, child: const Icon(Icons.drag_handle)),
      onTap: _busy ? null : () => _openWork(w.id),
    );
  }
}

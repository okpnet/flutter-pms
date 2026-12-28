import 'package:entity_screens/entity_screens.dart';
import 'package:loadux_lib/loadux_lib.dart';
import 'package:feature_shared/feature_shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../i18n/strings_provider.dart';
import 'work_plan_ordering.dart';

/// 生産指示(1 つの生産品目の明細)。資材計画 1 件(= 生産する品目)の編集画面の下に、その品目の
/// 生産計画と、それぞれの作業指示(作業・工程順・開始・完了)を出す。生産計画には、作業指示書の版を出す。
///
/// - 作業指示の行は、ドラッグで並べ替えられる(DB の関数 `work_plan_reorder`。1 回の呼び出しで工程順を振り直す。
///   失敗したときは、読み直して元の並びに戻す)。
/// - **作業実績がある作業指示は、読み取り専用**(ドラッグで動かせない・差し替えできない・編集は閲覧だけ)。判定は DB のビューの値
///   (`record_count` = `v_work_plan_work_record_count` の `enable_count`)で、画面で数えない。
/// - 作業実績のない作業指示は、「作業を差し替え」で、新しい作業指示に差し替えられる(変更前の行は論理削除で残り、版が上がる)。
/// - 行を押すと作業指示の編集へ(読み取り専用の行は、理由の表示)。生産計画の「作業指示を追加」で、その生産計画に作業指示を足す。
/// - 取得元は登録簿([EntityCatalog])から引く(機能の取得元の実装を知らない)。閲覧のみの画面(照会)は含めない。
class ProductionOrderSection extends ConsumerStatefulWidget {
  const ProductionOrderSection({super.key, required this.resourcePlanId});

  /// 資材計画(生産指示)の ID。
  final String resourcePlanId;

  @override
  ConsumerState<ProductionOrderSection> createState() =>
      _ProductionOrderSectionState();
}

class _Plan {
  const _Plan(this.record, this.works);

  final EntityRecord record;
  final List<EntityRecord> works;
}

class _ProductionOrderSectionState
    extends ConsumerState<ProductionOrderSection> {
  List<_Plan> _plans = const [];
  Map<String, String> _tasks = const {};
  bool _loaded = false;
  bool _failed = false;
  bool _busy = false;
  WorkPlanOrderError? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  EntityCatalog get _catalog => ref.read(entityCatalogProvider);

  static int _order(EntityRecord r) =>
      int.tryParse(r.valueOf('sequence')) ?? 1 << 30;

  Future<void> _load() async {
    try {
      final catalog = _catalog;
      final opsRepo = catalog.repository('opsplan');
      final workRepo = catalog.repository('workplan');
      if (opsRepo == null || workRepo == null) throw StateError('取得元がありません');
      final ops = await opsRepo.findByParent(widget.resourcePlanId);
      final plans = <_Plan>[];
      for (final p in ops) {
        final works = [...await workRepo.findByParent(p.id)]
          ..sort((a, b) => _order(a).compareTo(_order(b)));
        plans.add(_Plan(p, works));
      }
      final tasks = {
        for (final o in await catalog.options('task')) o.id: o.label,
      };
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

  WorkPlanOrderError _errorOf(Object e) =>
      e is WorkPlanOrderException ? e.error : WorkPlanOrderError.failed;

  /// 書き込みの操作(1 回の DB 関数)。失敗したときは、種類を表示して、読み直して元に戻す。
  Future<bool> _run(Future<void> Function() action) async {
    if (_busy) return false;
    setState(() {
      _busy = true;
      _error = null;
    });
    var ok = true;
    try {
      await action();
    } catch (e) {
      ok = false;
      if (mounted) setState(() => _error = _errorOf(e));
    }
    if (mounted) await _load();
    if (mounted) setState(() => _busy = false);
    return ok;
  }

  /// ドロップのあと: 作業実績がある作業指示の位置が変わるときは、呼ばずに知らせる。ほかは、1 回の関数で並べ替える。
  Future<void> _reorder(_Plan plan, int oldIndex, int newIndex) async {
    if (_busy || newIndex == oldIndex) return;
    final ordered = [...plan.works];
    final moved = ordered.removeAt(oldIndex);
    ordered.insert(newIndex, moved);
    for (var i = 0; i < ordered.length; i++) {
      if (workPlanIsLocked(plan.works[i]) &&
          plan.works[i].id != ordered[i].id) {
        setState(() => _error = WorkPlanOrderError.notAllowed);
        return;
      }
    }
    setState(
      () => _plans = [
        for (final p in _plans)
          if (p.record.id == plan.record.id) _Plan(p.record, ordered) else p,
      ],
    );
    final repo = _catalog.repository('workplan');
    await _run(() async {
      if (repo is! IWorkPlanOrdering)
        throw const WorkPlanOrderException(WorkPlanOrderError.failed);
      await (repo as IWorkPlanOrdering).reorder(plan.record.id, [
        for (final r in ordered) r.id,
      ]);
    });
  }

  Future<void> _openWork(EntityRecord w) async {
    if (workPlanIsLocked(w)) {
      await _showLocked(w);
      return;
    }
    await ref
        .read(commandBusProvider)
        .execute(EntityEditDestination('workplan', id: w.id));
    if (mounted) await _load();
  }

  /// 作業実績がある作業指示は、閲覧だけ(理由を出す)。
  Future<void> _showLocked(EntityRecord w) {
    final s = ref.read(productionPlanStringsProvider).productionOrder;
    final task = _tasks[w.valueOf('mstr_task_id')] ?? w.valueOf('mstr_task_id');
    final period = [
      for (final k in ['start_at', 'completion_at'])
        if (w.valueOf(k).isNotEmpty) w.valueOf(k),
    ].join(' 〜 ');
    return showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        key: const Key('po-locked-dialog'),
        title: Text(task),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(s.locked),
            if (period.isNotEmpty) Text(period),
            if (w.valueOf('remarks').isNotEmpty) Text(w.valueOf('remarks')),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(s.close),
          ),
        ],
      ),
    );
  }

  Future<void> _addWork(_Plan plan) async {
    await ref
        .read(commandBusProvider)
        .execute(EntityEditDestination('workplan', parentId: plan.record.id));
    if (mounted) await _load();
  }

  /// 差し替え: 作業を選ぶ(備考は任意)。確定したら、DB の関数で新しい作業指示に差し替える。
  Future<void> _replace(EntityRecord w) async {
    final s = ref.read(productionPlanStringsProvider).productionOrder;
    var task = w.valueOf('mstr_task_id');
    final remarks = TextEditingController(text: w.valueOf('remarks'));
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          key: const Key('po-replace-dialog'),
          title: Text(s.replaceTitle),
          content: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.replaceNote,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  key: const Key('po-replace-task'),
                  initialValue: _tasks.containsKey(task) ? task : null,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: s.task),
                  items: [
                    for (final e in _tasks.entries)
                      DropdownMenuItem(value: e.key, child: Text(e.value)),
                  ],
                  onChanged: (v) => setLocal(() => task = v ?? task),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('po-replace-remarks'),
                  controller: remarks,
                  decoration: InputDecoration(labelText: s.remarks),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(s.cancel),
            ),
            FilledButton(
              key: const Key('po-replace-apply'),
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(s.replaceApply),
            ),
          ],
        ),
      ),
    );
    // 閉じるアニメーションの間も入力欄を使うため、ここでは破棄しない(リスナーを持たないので、そのまま解放される)
    final newRemarks = remarks.text.trim();
    if (ok != true) return;
    final repo = _catalog.repository('workplan');
    await _run(() async {
      if (repo is! IWorkPlanOrdering)
        throw const WorkPlanOrderException(WorkPlanOrderError.failed);
      await (repo as IWorkPlanOrdering).replace(
        w.id,
        taskId: task,
        remarks: newRemarks.isEmpty ? null : newRemarks,
      );
    });
  }

  String _errorText(dynamic s, WorkPlanOrderError e) => switch (e) {
    WorkPlanOrderError.invalid => s.invalid as String,
    WorkPlanOrderError.notAllowed => s.notAllowed as String,
    WorkPlanOrderError.notFound => s.notFound as String,
    WorkPlanOrderError.failed => s.actionFailed as String,
  };

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(productionPlanStringsProvider).productionOrder;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    // 子の台帳(生産計画など)と同じ枠(カード)・見出しにそろえる
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.title,
                style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(s.hint, style: text.bodySmall),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    _errorText(s, _error!),
                    key: const Key('po-action-failed'),
                    style: TextStyle(color: scheme.error),
                  ),
                ),
              const SizedBox(height: 12),
              if (!_loaded)
                const LoadingIndicator.centered()
              else if (_failed)
                Text(
                  s.loadFailed,
                  key: const Key('po-load-failed'),
                  style: TextStyle(color: scheme.error),
                )
              else if (_plans.isEmpty)
                Text(s.empty, key: const Key('po-empty'), style: text.bodySmall)
              else
                for (var i = 0; i < _plans.length; i++)
                  _planCard(context, s, i, _plans[i]),
            ],
          ),
        ),
      ),
    );
  }

  Widget _planCard(BuildContext context, dynamic s, int index, _Plan plan) {
    final text = Theme.of(context).textTheme;
    final r = plan.record;
    final stopped = r.valueOf('stop') == flagOn;
    final discontinued = r.valueOf('discontinue') == flagOn;
    final deadline = r.valueOf('deadline');
    final revision = r.valueOf('revision');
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
                Text(
                  (s.planTitle as dynamic)(n: index + 1) as String,
                  style: text.titleSmall,
                ),
                Text(
                  (s.planSummary as dynamic)(
                        quantity: r.valueOf('quantity'),
                        deadline: deadline.isEmpty ? '-' : deadline,
                      )
                      as String,
                  style: text.bodyMedium,
                ),
                if (revision.isNotEmpty)
                  Chip(
                    key: ValueKey('po-rev-${r.id}'),
                    label: Text((s.revision as dynamic)(n: revision) as String),
                    visualDensity: VisualDensity.compact,
                  ),
                if (stopped)
                  Chip(
                    label: Text(s.stopped as String),
                    visualDensity: VisualDensity.compact,
                  ),
                if (discontinued)
                  Chip(
                    label: Text(s.discontinued as String),
                    visualDensity: VisualDensity.compact,
                  ),
                _planActions(s, plan),
                TextButton.icon(
                  key: ValueKey('po-add-${r.id}'),
                  onPressed: _busy ? null : () => _addWork(plan),
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(s.addWork as String),
                ),
              ],
            ),
            if (plan.works.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(s.noWorks as String, style: text.bodySmall),
              )
            else
              ReorderableListView(
                key: ValueKey('po-works-${r.id}'),
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                buildDefaultDragHandles: false,
                onReorderItem: (o, n) => _reorder(plan, o, n),
                children: [
                  for (var i = 0; i < plan.works.length; i++)
                    _workTile(context, s, i, plan.works[i], discontinued),
                ],
              ),
          ],
        ),
      ),
    );
  }

  /// 生産計画の行の操作(停止・再開・打ち切り)。出す操作は、行の状態の boolean の列で決める(定義の `rowActions`。`whenAny`・`whenNone`)。
  /// 開く先の実体(`plan_change` が持つ)は CommandBus で開き、戻ったら読み直す。引当予約など、ここで扱わない操作は出さない。
  Widget _planActions(dynamic s, _Plan plan) {
    final labels = <String, String>{
      'do_plan_stop': s.stopPlan as String,
      'do_plan_resume': s.resumePlan as String,
      'do_plan_discontinue': s.discontinuePlan as String,
    };
    final actions = [
      for (final a
          in _catalog.repository('opsplan')?.definition.rowActions ??
              const <RowAction>[])
        if (labels.containsKey(a.key) && a.visibleFor(plan.record)) a,
    ];
    if (actions.isEmpty) return const SizedBox.shrink();
    final id = plan.record.id;
    return PopupMenuButton<RowAction>(
      key: ValueKey('po-actions-$id'),
      enabled: !_busy,
      tooltip: s.planActions as String,
      onSelected: (a) => _runPlanAction(a, plan.record),
      itemBuilder: (_) => [
        for (final a in actions)
          PopupMenuItem<RowAction>(
            key: ValueKey('po-action-${a.key}-$id'),
            value: a,
            child: Text(labels[a.key]!),
          ),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(s.planActions as String),
            const Icon(Icons.arrow_drop_down, size: 20),
          ],
        ),
      ),
    );
  }

  Future<void> _runPlanAction(RowAction a, EntityRecord plan) async {
    await ref
        .read(commandBusProvider)
        .execute(
          EntityEditDestination(
            a.target,
            initialValues: a.initialValuesOf(plan),
          ),
        );
    if (mounted) await _load();
  }

  Widget _workTile(
    BuildContext context,
    dynamic s,
    int index,
    EntityRecord w,
    bool planDiscontinued,
  ) {
    final task = _tasks[w.valueOf('mstr_task_id')] ?? w.valueOf('mstr_task_id');
    final start = w.valueOf('start_at');
    final end = w.valueOf('completion_at');
    final period = [
      if (start.isNotEmpty) start,
      if (end.isNotEmpty) end,
    ].join(' 〜 ');
    final locked = workPlanIsLocked(w);
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      key: ValueKey('po-work-${w.id}'),
      dense: true,
      contentPadding: const EdgeInsets.only(left: 4, right: 4),
      leading: CircleAvatar(
        radius: 12,
        child: Text('${index + 1}', style: const TextStyle(fontSize: 12)),
      ),
      title: Text(task),
      subtitle: Text(
        [
          if (period.isNotEmpty) period,
          if (locked) s.locked as String,
        ].join('  /  '),
      ),
      // 作業実績がある作業指示は、読み取り専用(鍵の表示。動かせない・差し替えできない)
      trailing: locked
          ? Icon(
              Icons.lock_outline,
              key: ValueKey('po-lock-${w.id}'),
              size: 20,
              color: scheme.outline,
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  key: ValueKey('po-replace-${w.id}'),
                  tooltip: s.replace as String,
                  icon: const Icon(Icons.swap_horiz, size: 20),
                  onPressed: _busy || planDiscontinued
                      ? null
                      : () => _replace(w),
                ),
                ReorderableDragStartListener(
                  index: index,
                  child: const Icon(Icons.drag_handle),
                ),
              ],
            ),
      onTap: _busy ? null : () => _openWork(w),
    );
  }
}

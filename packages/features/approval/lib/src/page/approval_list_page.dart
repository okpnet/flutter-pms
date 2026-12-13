import 'package:app_shell/app_shell.dart';
import 'package:feature_shared/feature_shared.dart' show userSummaryProvider;
import 'package:flgtable_lib/flgtable_lib.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/approval_data.dart';
import '../i18n/labels.dart';
import '../i18n/strings_provider.dart';
import 'approval_dialog.dart';

/// メニューごとの承認一覧。区分ごとのタブ(承認待ちの件数つき)で、ログインユーザーが承認者になっている承認待ちを出す。
///
/// 行を押して選ぶ(複数可。選択はタブごと)。「承認する(N 件)」で、内容の確認とパスワードの再入力のあと、まとめて承認する。
/// 承認した行は一覧から消え、タブの件数・ダッシュボードの通知の件数も減る。「参照」は、対象の画面へ移る。
class ApprovalListPage extends ConsumerStatefulWidget {
  const ApprovalListPage({super.key, required this.menu});

  final String menu;

  @override
  ConsumerState<ApprovalListPage> createState() => _ApprovalListPageState();
}

class _ApprovalListPageState extends ConsumerState<ApprovalListPage> {
  /// 選択はタブ(区分)ごと。
  final Map<String, Set<String>> _selected = {};
  var _query = '';
  final Map<String, FlgTableController<PendingApproval>> _controllers = {};

  List<PendingApproval> _rows(List<PendingApproval> all, String kind) {
    final q = _query.trim().toLowerCase();
    return all.where((e) => e.kind == kind).where((e) {
      if (q.isEmpty) return true;
      return '${e.subject} ${e.detail} ${e.applicant} ${e.reference}'.toLowerCase().contains(q);
    }).toList();
  }

  Future<void> _approve(List<PendingApproval> picked) async {
    final name = ref.read(userSummaryProvider)?.name ?? '';
    final done = await showApprovalDialog(context, items: picked, approverName: name);
    if (!mounted) return;
    if (done) {
      await ref.read(pendingApprovalsProvider.notifier).refresh();
    }
    // 承認(または失敗)した行の選択を外す
    setState(() {
      for (final set in _selected.values) {
        set.removeWhere((id) => picked.any((p) => p.preapprovalId == id));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(approvalStringsProvider);
    final kinds = ApprovalMenus.kindsOf(widget.menu);
    final async = ref.watch(pendingApprovalsProvider);
    final scheme = Theme.of(context).colorScheme;
    // 照会と同じ構成: 上にタブ、その下の枠ごとに「パンくず + 見出し + 本体」(パンくずの先頭はアプリの枠が渡す)
    Widget message(Widget child) => ScreenScaffold(title: s.title, body: child);
    return async.when(
      loading: () => message(Center(child: Text(s.loading))),
      error: (e, st) => message(
        Center(child: Text(s.loadFailed, key: const Key('approval-load-failed'), style: TextStyle(color: scheme.error))),
      ),
      data: (all) => DefaultTabController(
        length: kinds.length,
        child: Scaffold(
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Material(
                color: scheme.surface,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: TabBar(
                    key: const Key('approval-tabs'),
                    isScrollable: true,
                    tabAlignment: TabAlignment.start,
                    tabs: [
                      for (final k in kinds)
                        Tab(
                          key: Key('approval-tab-$k'),
                          text: s.list.tabTitleCount(
                            label: approvalKindLabel(s, k),
                            count: all.where((e) => e.kind == k).length,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    for (final k in kinds)
                      ScreenScaffold(
                        title: s.list.tabTitle(label: approvalKindLabel(s, k)),
                        body: _tab(context, s, all, k),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tab(BuildContext context, ApprovalStrings s, List<PendingApproval> all, String kind) {
    final rows = _rows(all, kind);
    final selected = _selected.putIfAbsent(kind, () => <String>{});
    // 一覧にない(承認して消えた)行の選択は数えない
    selected.removeWhere((id) => !all.any((e) => e.preapprovalId == id));
    final picked = rows.where((r) => selected.contains(r.preapprovalId)).toList();

    final ctrl = _controllers.putIfAbsent(kind, FlgTableController<PendingApproval>.new);
    final scheme = Theme.of(context).colorScheme;
    return LedgerFrame(
      searchHint: s.list.searchHint,
      searchKey: const Key('approval-search'),
      onSearchChanged: (v) => setState(() => _query = v),
      countText: s.list.count(total: all.where((e) => e.kind == kind).length, shown: rows.length),
      actions: [
        OutlinedButton(
          key: const Key('approval-select-all'),
          onPressed: rows.isEmpty ? null : ctrl.selectAll,
          child: Text(s.list.selectAll),
        ),
        OutlinedButton(
          key: const Key('approval-clear'),
          onPressed: selected.isEmpty ? null : ctrl.clearSelection,
          child: Text(s.list.clearSelection),
        ),
        FilledButton.icon(
          key: const Key('approval-approve'),
          onPressed: picked.isEmpty ? null : () => _approve(picked),
          icon: const Icon(Icons.check),
          label: Text('${s.list.approve}(${picked.length})'),
        ),
      ],
      footer: selected.isEmpty
          ? null
          : Padding(
              padding: const EdgeInsets.all(12),
              child: Text(s.list.selectedNote(n: selected.length), key: const Key('approval-selected-note')),
            ),
      body: rows.isEmpty
          ? Center(child: Text(s.empty, key: const Key('approval-empty')))
          : FlgTable<PendingApproval>(
              key: Key('approval-table-$kind'),
              controller: ctrl,
              items: rows,
              rowKey: (r) => r.preapprovalId,
              config: const TableConfig(
                rowSelection: RowSelectionMode.multiple,
                sortEnabled: true,
                filterEnabled: true,
                frozenColumnKey: 'subject',
                rowHeight: 48,
                initialSort: SortCondition('appliedAt'),
              ),
              events: TableEvents<PendingApproval>(
                onSelectionChanged: (rowsPicked) => setState(() {
                  selected
                    ..clear()
                    ..addAll(rowsPicked.map((r) => r.preapprovalId));
                }),
              ),
              columns: [
                ColumnDefinition<PendingApproval>(key: 'subject', label: s.list.cols.subject, getter: (r) => '${r.reference} ${r.subject}'.trim(), width: 260),
                ColumnDefinition<PendingApproval>(key: 'detail', label: s.list.cols.detail, getter: (r) => r.detail, width: 260),
                ColumnDefinition<PendingApproval>(key: 'applicant', label: s.list.cols.applicant, getter: (r) => r.applicant, width: 140),
                ColumnDefinition<PendingApproval>(key: 'appliedAt', label: s.list.cols.appliedAt, getter: (r) => approvalDateText(r.appliedAt), width: 120),
                ColumnDefinition<PendingApproval>(
                  key: 'step',
                  label: s.list.cols.step,
                  getter: (r) => r.stepName.isEmpty ? s.list.step(n: r.stepPriority) : '${s.list.step(n: r.stepPriority)} ${r.stepName}',
                  width: 160,
                ),
                ColumnDefinition<PendingApproval>(
                  key: 'refer',
                  label: '',
                  getter: (r) => '',
                  sortable: false,
                  filterable: false,
                  exportable: false,
                  width: 100,
                  renderer: BuilderCellRenderer<PendingApproval>((ctx, cell) {
                    final r = cell.item;
                    final path = ref.read(approvalTargetLocatorProvider)(r.kind, r.targetId);
                    if (path == null) return const SizedBox();
                    return TextButton(
                      key: Key('approval-refer-${r.preapprovalId}'),
                      onPressed: () => context.go(path),
                      child: Text(s.list.refer, style: TextStyle(color: scheme.primary)),
                    );
                  }),
                ),
              ],
            ),
    );
  }
}

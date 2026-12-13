import 'package:app_shell/app_shell.dart';
import 'package:flgtable_lib/flgtable_lib.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:feature_shared/feature_shared.dart';
import 'package:go_router/go_router.dart';

import '../data/manual_approval.dart';
import '../data/manual_providers.dart';
import '../i18n/strings_provider.dart';
import '../model/manual_page_record.dart';
import 'manual_dialogs.dart';
import 'manual_format.dart';
import 'manual_paths.dart';

/// 文書の台帳。ルートの文書(管理番号・名称・版・状態・更新日)を並べる入口。
///
/// - 状態(公開 / 承認待ち)の文字は、DB のビューの値(`ManualApproval.statusLabel`)。ここでは判定しない。
/// - 読めない文書(承認待ちで、承認の該当者でも編集者でもない人)は出さない(`readable`)。
/// - 行を押すと、閲覧(公開済み)へ。編集の権限がある人が承認待ちを開くときは、編集の状態で開く。
/// - 「新規」(編集の権限がある人だけ)で、ルートの文書を作る(管理番号を入れる。文書レベルは自動)。
class ManualLedgerPage extends ConsumerStatefulWidget {
  const ManualLedgerPage({super.key});

  @override
  ConsumerState<ManualLedgerPage> createState() => _ManualLedgerPageState();
}

class _ManualLedgerPageState extends ConsumerState<ManualLedgerPage> {
  String _query = '';

  /// 編集のモード(「編集」を押すと「新規」が使える。他の台帳と同じ)。
  bool _editing = false;

  /// 台帳(帳票)のアクセスパス。レポートマスタの画面。
  static const _accessPath = ManualPaths.home;

  /// 検索に当てはまるか(管理番号・名称・版・状態の部分一致。大文字小文字は区別しない)。
  bool _matches(ManualPageRecord r, ManualApproval a) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return [a.controlNumber, r.title, a.versionCode, a.statusLabel].any((t) => t.toLowerCase().contains(q));
  }

  /// 読める文書で、検索に当てはまるもの(いま台帳に出している行)。承認の状態は文書ごとに取る。
  List<_LedgerRow> _visible(List<ManualPageRecord> roots, bool canEdit) => [
    for (final r in roots)
      if (_rowOf(r, canEdit) case final row?) row,
  ];

  _LedgerRow? _rowOf(ManualPageRecord r, bool canEdit) {
    final a = ref.watch(manualApprovalProvider(r.id)).value ?? ManualApproval.none;
    return (a.readable || canEdit) && _matches(r, a) ? _LedgerRow(r, a) : null;
  }

  /// いま台帳に出している行を帳票の要求にして、帳票の出力の画面へ進む([print] は開いてすぐ印刷)。
  Future<void> _openReport(List<_LedgerRow> rows, {required bool print}) async {
    final s = ref.read(manualStringsProvider);
    final request = EntityReportRequest(
      accessPath: _accessPath,
      title: s.ledger.title,
      columns: [
        EntityReportColumn(key: 'controlNumber', label: s.ledger.controlNumber),
        EntityReportColumn(key: 'name', label: s.ledger.name),
        EntityReportColumn(key: 'version', label: s.ledger.version),
        EntityReportColumn(key: 'status', label: s.ledger.status),
        EntityReportColumn(key: 'updatedAt', label: s.ledger.updatedAt),
      ],
      loadRows: () async => [
        for (final row in rows)
          <String, Object?>{
            'controlNumber': row.approval.controlNumber,
            'name': row.root.title,
            'version': row.approval.versionCode,
            'status': row.approval.statusLabel,
            'updatedAt': manualDateText(row.root.updatedAt),
          },
      ],
    );
    ref.read(entityReportRequestsProvider.notifier).put(request);
    await ref.read(commandBusProvider).execute(
      ScreenFeatureDestination('report', query: {'path': _accessPath, if (print) 'action': 'print'}),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(manualStringsProvider);
    final state = ref.watch(manualProvider);
    final canEdit = ref.watch(manualCanEditProvider);

    if (!state.loaded) {
      return ScreenScaffold(title: s.ledger.title, body: Center(child: Text(s.loading)));
    }

    Future<void> addRoot() async {
      final page = await showManualCreateDialog(context, parentId: null, dialogTitle: s.create.titleRoot);
      if (page != null && context.mounted) context.go(ManualPaths.pageOf(page.id, edit: true));
    }

    final roots = state.wiki.roots;
    final rows = _visible(roots, canEdit);
    final reportOn = ref.watch(entityReportEnabledProvider);
    // 他の台帳(受注など)と同じ並び: カードの中の上段に「検索 → プレビュー → 印刷 → 編集 → 新規」、件数、区切り、表。
    return ScreenScaffold(
      title: s.ledger.title,
      body: LedgerFrame(
        searchHint: s.ledger.searchHint,
        searchKey: const Key('manual-ledger-search'),
        onSearchChanged: (v) => setState(() => _query = v),
        countText: s.ledger.listCount(total: roots.length, shown: rows.length),
        actions: [
          if (reportOn) ...[
            OutlinedButton.icon(
              key: const Key('manual-ledger-report'),
              onPressed: () => _openReport(rows, print: false),
              icon: const Icon(Icons.description_outlined, size: 18),
              label: Text(s.ledger.preview),
            ),
            OutlinedButton.icon(
              key: const Key('manual-ledger-print'),
              onPressed: () => _openReport(rows, print: true),
              icon: const Icon(Icons.print_outlined, size: 18),
              label: Text(s.ledger.print),
            ),
          ],
          if (canEdit)
            OutlinedButton.icon(
              key: const Key('manual-ledger-edit-mode'),
              icon: Icon(_editing ? Icons.check : Icons.edit_outlined, size: 18),
              label: Text(_editing ? s.ledger.editDone : s.ledger.editMode),
              onPressed: () => setState(() => _editing = !_editing),
            ),
          if (canEdit && _editing)
            FilledButton.icon(
              key: const Key('manual-ledger-add'),
              onPressed: addRoot,
              icon: const Icon(Icons.add, size: 18),
              label: Text(s.ledger.addRoot),
            ),
        ],
        body: roots.isEmpty
            ? Center(child: Text(s.ledger.empty, key: const Key('manual-ledger-empty')))
            : rows.isEmpty
            ? Center(child: Text(s.ledger.noMatch, key: const Key('manual-ledger-no-match')))
            : FlgTable<_LedgerRow>(
                items: rows,
                rowKey: (r) => r.root.id,
                config: const TableConfig(
                  rowHeight: 48,
                  rowSelection: RowSelectionMode.single,
                  sortEnabled: true,
                  filterEnabled: true,
                  frozenColumnKey: 'controlNumber',
                ),
                events: TableEvents<_LedgerRow>(
                  // 行を押すと開く(編集の権限がある人が承認待ちを開くときは、編集の状態で)
                  onSelectionChanged: (picked) {
                    if (picked.isEmpty) return;
                    final r = picked.first;
                    context.go(ManualPaths.pageOf(r.root.id, edit: canEdit && r.approval.pending));
                  },
                ),
                columns: [
                  ColumnDefinition<_LedgerRow>(
                    key: 'controlNumber',
                    label: s.ledger.controlNumber,
                    getter: (r) => r.approval.controlNumber,
                    width: 160,
                    renderer: BuilderCellRenderer<_LedgerRow>(
                      (ctx, cell) => Text(cell.text, key: Key('manual-ledger-row-${cell.item.root.id}'), maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                  ),
                  ColumnDefinition<_LedgerRow>(key: 'name', label: s.ledger.name, getter: (r) => r.root.title, width: 360),
                  ColumnDefinition<_LedgerRow>(key: 'version', label: s.ledger.version, getter: (r) => r.approval.versionCode, width: 100),
                  ColumnDefinition<_LedgerRow>(
                    key: 'status',
                    label: s.ledger.status,
                    getter: (r) => r.approval.statusLabel,
                    width: 140,
                    renderer: BuilderCellRenderer<_LedgerRow>(
                      (ctx, cell) => Text(
                        cell.text,
                        key: Key('manual-ledger-status-${cell.item.root.id}'),
                        maxLines: 1,
                        style: TextStyle(color: cell.item.approval.pending ? Theme.of(ctx).colorScheme.tertiary : null),
                      ),
                    ),
                  ),
                  ColumnDefinition<_LedgerRow>(key: 'updatedAt', label: s.ledger.updatedAt, getter: (r) => manualDateText(r.root.updatedAt), width: 140),
                ],
              ),
      ),
    );
  }
}

/// 台帳の 1 行(ルートの文書と、その承認の状態)。
class _LedgerRow {
  const _LedgerRow(this.root, this.approval);
  final ManualPageRecord root;
  final ManualApproval approval;
}

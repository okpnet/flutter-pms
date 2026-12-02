import 'package:app_shell/app_shell.dart';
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

  /// 読める文書で、検索に当てはまるもの(いま台帳に出している行)。
  List<ManualPageRecord> _visible(List<ManualPageRecord> roots, bool canEdit) => [
    for (final r in roots)
      if (_shown(r, canEdit)) r,
  ];

  bool _shown(ManualPageRecord r, bool canEdit) {
    final a = ref.watch(manualApprovalProvider(r.id)).value ?? ManualApproval.none;
    return (a.readable || canEdit) && _matches(r, a);
  }

  /// いま台帳に出している行を帳票の要求にして、帳票の出力の画面へ進む([print] は開いてすぐ印刷)。
  Future<void> _openReport(List<ManualPageRecord> rows, {required bool print}) async {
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
        for (final r in rows)
          await ref.read(manualApprovalProvider(r.id).future).then(
            (a) => <String, Object?>{
              'controlNumber': a.controlNumber,
              'name': r.title,
              'version': a.versionCode,
              'status': a.statusLabel,
              'updatedAt': manualDateText(r.updatedAt),
            },
          ),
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
    final theme = Theme.of(context);
    // 他の台帳(受注など)と同じ並び: カードの中の上段に「検索 → プレビュー → 印刷 → 編集 → 新規」、件数、区切り、表。
    return ScreenScaffold(
      title: s.ledger.title,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final height = constraints.maxHeight.isFinite
              ? (constraints.maxHeight - 32 < 200 ? 200.0 : constraints.maxHeight - 32)
              : 150.0 + (rows.length + 1) * 44;
          return Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: SizedBox(
                height: height,
                child: Card(
                  margin: EdgeInsets.zero,
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
                        child: Row(
                          children: [
                            const Expanded(child: SizedBox.shrink()),
                            SizedBox(
                              width: 320,
                              child: TextField(
                                key: const Key('manual-ledger-search'),
                                decoration: InputDecoration(
                                  prefixIcon: const Icon(Icons.search),
                                  hintText: s.ledger.searchHint,
                                  isDense: true,
                                ),
                                onChanged: (v) => setState(() => _query = v),
                              ),
                            ),
                            const SizedBox(width: 12),
                            if (reportOn) ...[
                              OutlinedButton.icon(
                                key: const Key('manual-ledger-report'),
                                onPressed: () => _openReport(rows, print: false),
                                icon: const Icon(Icons.description_outlined, size: 18),
                                label: Text(s.ledger.preview),
                              ),
                              const SizedBox(width: 8),
                              OutlinedButton.icon(
                                key: const Key('manual-ledger-print'),
                                onPressed: () => _openReport(rows, print: true),
                                icon: const Icon(Icons.print_outlined, size: 18),
                                label: Text(s.ledger.print),
                              ),
                              const SizedBox(width: 8),
                            ],
                            if (canEdit)
                              OutlinedButton.icon(
                                key: const Key('manual-ledger-edit-mode'),
                                icon: Icon(_editing ? Icons.check : Icons.edit_outlined, size: 18),
                                label: Text(_editing ? s.ledger.editDone : s.ledger.editMode),
                                onPressed: () => setState(() => _editing = !_editing),
                              ),
                            if (canEdit && _editing) ...[
                              const SizedBox(width: 8),
                              FilledButton.icon(
                                key: const Key('manual-ledger-add'),
                                onPressed: addRoot,
                                icon: const Icon(Icons.add, size: 18),
                                label: Text(s.ledger.addRoot),
                              ),
                            ],
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                        child: Text(
                          s.ledger.listCount(total: roots.length, shown: rows.length),
                          key: const Key('manual-ledger-count'),
                          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                        ),
                      ),
                      const Divider(height: 1),
                      Expanded(
                        child: roots.isEmpty
                            ? Center(child: Text(s.ledger.empty, key: const Key('manual-ledger-empty')))
                            : ListView(
                                children: [
                                  const _HeaderRow(),
                                  if (rows.isEmpty)
                                    Padding(
                                      padding: const EdgeInsets.all(16),
                                      child: Text(s.ledger.noMatch, key: const Key('manual-ledger-no-match')),
                                    ),
                                  for (final r in rows) _Row(root: r, canEdit: canEdit),
                                ],
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

const _widths = <double>[140, 0, 90, 120, 130];

class _HeaderRow extends ConsumerWidget {
  const _HeaderRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(manualStringsProvider);
    final scheme = Theme.of(context).colorScheme;
    final style = Theme.of(context).textTheme.labelLarge?.copyWith(color: scheme.onSurfaceVariant);
    Widget cell(String t, int i) => i == 1
        ? Expanded(child: Text(t, style: style))
        : SizedBox(width: _widths[i], child: Text(t, style: style));
    return Container(
      key: const Key('manual-ledger-header'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: scheme.outlineVariant))),
      child: Row(
        children: [
          cell(s.ledger.controlNumber, 0),
          cell(s.ledger.name, 1),
          cell(s.ledger.version, 2),
          cell(s.ledger.status, 3),
          cell(s.ledger.updatedAt, 4),
        ],
      ),
    );
  }
}

/// 台帳の 1 行。承認の状態は文書ごとに取り(`manualApprovalProvider`)、読めない文書は何も出さない。
class _Row extends ConsumerWidget {
  const _Row({required this.root, required this.canEdit});

  final ManualPageRecord root;
  final bool canEdit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final approval = ref.watch(manualApprovalProvider(root.id)).value ?? ManualApproval.none;
    if (!approval.readable && !canEdit) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    // 編集の権限がある人が承認待ちの文書を開くときは、編集の状態で開く
    final edit = canEdit && approval.pending;
    final status = approval.statusLabel;
    return InkWell(
      key: Key('manual-ledger-row-${root.id}'),
      onTap: () => context.go(ManualPaths.pageOf(root.id, edit: edit)),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: scheme.outlineVariant))),
        child: Row(
          children: [
            SizedBox(width: _widths[0], child: Text(approval.controlNumber)),
            Expanded(child: Text(root.title)),
            SizedBox(width: _widths[2], child: Text(approval.versionCode)),
            SizedBox(
              width: _widths[3],
              child: Text(
                status,
                key: Key('manual-ledger-status-${root.id}'),
                style: TextStyle(color: approval.pending ? scheme.tertiary : null),
              ),
            ),
            SizedBox(width: _widths[4], child: Text(manualDateText(root.updatedAt))),
          ],
        ),
      ),
    );
  }
}

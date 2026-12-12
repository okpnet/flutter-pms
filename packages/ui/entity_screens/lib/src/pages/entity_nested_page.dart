import 'package:loadux_lib/loadux_lib.dart';
import 'package:app_shell/app_shell.dart';
import 'package:flgtable_lib/flgtable_lib.dart';
import 'package:flutter/material.dart';

import '../definition.dart';
import '../i18n/strings.g.dart';
import '../record.dart';
import 'entity_list_page.dart';
import 'entity_scope.dart';

/// 子の台帳を、親の表の各行に子の表を入れた「表の中の表」で出す画面([EntityDefinition.nest])。
///
/// 親は絞り込み([NestedList.where])した行だけ。親も子も `flgtable_lib` の表で、親の行が持つ子を
/// 子テーブル(`ChildTableDefinition`)として展開する(行ごとに開閉でき、初期状態はすべて開く)。
/// 編集モードでは、親の行を選んで「追加」(その親の子を登録)と、子の行から編集への遷移ができる。
/// 画面遷移は呼び出し側([onAdd]・[onEdit])が行い、戻ってきたら再読み込みする。
class EntityNestedPage extends StatefulWidget {
  const EntityNestedPage({
    super.key,
    required this.entityKey,
    required this.scope,
    required this.onAdd,
    required this.onEdit,
    this.title,
    this.onNewParent,
    this.onEditParent,
    this.parentHiddenFields = const {},
  });

  /// 親の表に出さない項目(台帳の絞り込みで意味が一定の項目など)。
  final Set<String> parentHiddenFields;

  /// 子の実体のキー。
  final String entityKey;
  final EntityScope scope;

  /// 親 [parentId] の子を新規登録する。
  final Future<void> Function(String parentId) onAdd;

  /// 子 [child] を編集する。
  final Future<void> Function(EntityRecord child) onEdit;

  /// 見出し。null のときは子の実体の名称。親の台帳として開くときは、親の名称を渡す。
  final String? title;

  /// 親を新規登録する・親 [parent] を編集する(編集モードのとき。親の台帳として開くときだけ渡す)。
  final Future<void> Function()? onNewParent;
  final Future<void> Function(EntityRecord parent)? onEditParent;

  @override
  State<EntityNestedPage> createState() => _EntityNestedPageState();
}

class _Loaded {
  const _Loaded({
    required this.parentDefinition,
    required this.childDefinition,
    required this.parents,
    required this.children,
    required this.parentNames,
    required this.childNames,
  });

  final EntityDefinition parentDefinition;
  final EntityDefinition childDefinition;
  final List<EntityRecord> parents;
  final Map<String, List<EntityRecord>> children;
  final ReferenceNames parentNames;
  final ReferenceNames childNames;
}

class _EntityNestedPageState extends State<EntityNestedPage> {
  late Future<_Loaded> _future = _load();
  bool _editing = false;
  EntityRecord? _selected;
  int _generation = 0;
  String _query = '';

  /// 利用者が変えた列の幅・非表示(親の表。台帳と同じく、保存先から読み、変えるたびに保存する)。
  ColumnLayout? _layout;

  String get _layoutKey => '${widget.entityKey}:nested';

  void _layoutChanged(ColumnLayout l) {
    _layout = l;
    widget.scope.columnLayouts?.save(_layoutKey, l);
  }

  Future<_Loaded> _load() async {
    final catalog = widget.scope.catalog;
    final childRepo = catalog.repository(widget.entityKey);
    final nest = childRepo?.definition.nest;
    if (childRepo == null || nest == null) {
      throw StateError('表の中の表の指定が無い実体: ${widget.entityKey}');
    }
    _layout ??= await widget.scope.columnLayouts?.load(_layoutKey);
    final parentRepo = catalog.repository(nest.parent);
    if (parentRepo == null) throw StateError('未登録の実体: ${nest.parent}');
    final parents = [
      for (final r in await parentRepo.find(take: 100000))
        if (nest.where.entries.every((e) => r.valueOf(e.key) == e.value)) r,
    ];
    final children = <String, List<EntityRecord>>{};
    for (final c in await childRepo.find(take: 100000)) {
      final p = c.parentId;
      if (p != null) (children[p] ??= []).add(c);
    }
    // 取得元が親を指定しない一覧を返せない(GraphQL 版は親ごとに読む)ときは、親ごとに読む
    if (children.isEmpty && parents.isNotEmpty) {
      final perParent = await Future.wait([
        for (final p in parents) childRepo.findByParent(p.id),
      ]);
      for (var i = 0; i < parents.length; i++) {
        if (perParent[i].isNotEmpty) children[parents[i].id] = perParent[i];
      }
    }
    return _Loaded(
      parentDefinition: parentRepo.definition,
      childDefinition: childRepo.definition,
      parents: parents,
      children: children,
      parentNames: namesOf(
        await loadReferenceOptions(catalog, parentRepo.definition),
      ),
      childNames: namesOf(
        await loadReferenceOptions(catalog, childRepo.definition),
      ),
    );
  }

  void _reload() => setState(() {
    _generation++;
    _future = _load();
  });

  Future<void> _add(String parentId) async {
    await widget.onAdd(parentId);
    if (mounted) _reload();
  }

  Future<void> _newParent() async {
    await widget.onNewParent!();
    if (mounted) _reload();
  }

  Future<void> _editParent(EntityRecord parent) async {
    await widget.onEditParent!(parent);
    if (mounted) _reload();
  }

  Future<void> _edit(EntityRecord child) async {
    await widget.onEdit(child);
    if (mounted) _reload();
  }

  /// 親の表の列。台帳の列から、出さない項目を除き、子の数の列を末尾に足す。
  List<ColumnDefinition<EntityRecord>> _parentColumns(
    _Loaded loaded,
    EntityScreenStrings s,
  ) {
    final scope = widget.scope;
    final parentKey = loaded.parentDefinition.key;
    final columns = columnsOf(
      loaded.parentDefinition,
      scope.labels,
      loaded.parentNames,
      yes: loaded.parentDefinition.compactFlags ? '✓' : s.yes,
      no: loaded.parentDefinition.compactFlags ? '' : s.no,
      onDownload: (file) => scope.downloadFile(context, file),
      money: scope.money,
      languageCode: scope.languageCode,
      provisionalMark: s.provisionalMark,
      updateAtLabel: s.updateAtLabel,
      updaterLabel: s.updaterLabel,
    ).where((c) => !widget.parentHiddenFields.contains(c.key)).toList();
    return [
      ...columns,
      ColumnDefinition<EntityRecord>(
        key: '_childCount',
        label:
            '${scope.labels.reverse(parentKey, widget.entityKey)}'
            '${s.nested.countSuffix}',
        type: ColumnType.number,
        sortable: false,
        filterable: false,
        getter: (r) => '${loaded.children[r.id]?.length ?? 0}',
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final scope = widget.scope;
    return ScreenScaffold(
      title: widget.title ?? scope.labels.entity(widget.entityKey),
      group: scope.groupLabel,
      asOf: scope.asOfText,
      backLabel: scope.strings.back,
      body: FutureBuilder<_Loaded>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text(scope.strings.loadFailed));
          }
          final loaded = snapshot.data;
          if (loaded == null) {
            return const LoadingIndicator.centered();
          }
          return _page(loaded);
        },
      ),
    );
  }

  /// 検索の対象の文字(親の値・参照の表示名と、子の値)。
  String _text(_Loaded loaded, EntityRecord p) {
    final b = StringBuffer();
    void add(EntityDefinition d, EntityRecord r, ReferenceNames names) {
      for (final f in d.fields) {
        if (f.hidden) continue;
        final v = r.valueOf(f.key);
        b.write(' $v');
        final name = names[f.key]?[v];
        if (name != null) b.write(' $name');
      }
    }

    add(loaded.parentDefinition, p, loaded.parentNames);
    for (final c in loaded.children[p.id] ?? const <EntityRecord>[]) {
      add(loaded.childDefinition, c, loaded.childNames);
    }
    return b.toString().toLowerCase();
  }

  /// 台帳と同じ画面の作り(検索・編集の切り替え・新規の見出し行、件数、区切り線、カードの中の表)。
  Widget _page(_Loaded loaded) {
    final scope = widget.scope;
    final strings = scope.strings;
    final theme = Theme.of(context);
    final keyword = _query.trim().toLowerCase();
    final parents = [
      for (final p in loaded.parents)
        if (keyword.isEmpty || _text(loaded, p).contains(keyword)) p,
    ];
    return LayoutBuilder(
      builder: (context, constraints) => Align(
        alignment: Alignment.topCenter,
        child: SizedBox(
          width: constraints.maxWidth,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            child: SizedBox(
              height: _cardHeight(constraints.maxHeight, parents.length),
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
                          const Expanded(
                            child: SizedBox.shrink(key: ValueKey('listHeader')),
                          ),
                          SizedBox(
                            width: EntityListPage.searchWidth,
                            child: TextField(
                              key: const ValueKey('nestedSearch'),
                              decoration: InputDecoration(
                                prefixIcon: const Icon(Icons.search),
                                hintText: strings.searchHint,
                                isDense: true,
                              ),
                              onChanged: (v) => setState(() {
                                _query = v;
                                _selected = null;
                              }),
                            ),
                          ),
                          const SizedBox(width: 12),
                          OutlinedButton.icon(
                            key: const ValueKey('nestedEdit'),
                            icon: Icon(
                              _editing ? Icons.check : Icons.edit_outlined,
                              size: 18,
                            ),
                            label: Text(
                              _editing ? strings.editDone : strings.editMode,
                            ),
                            onPressed: () => setState(() {
                              _editing = !_editing;
                              _selected = null;
                              _generation++;
                            }),
                          ),
                          if (_editing && widget.onNewParent != null) ...[
                            const SizedBox(width: 8),
                            FilledButton.icon(
                              key: const ValueKey('nestedNewParent'),
                              icon: const Icon(Icons.add, size: 18),
                              label: Text(strings.create),
                              onPressed: _newParent,
                            ),
                          ],
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                      child: Text(
                        '${strings.listCount(total: loaded.parents.length, shown: parents.length)}'
                        '${_editing ? ' ${strings.editHint}' : ''}',
                        key: const ValueKey('listCount'),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    if (_editing) _childActionBar(loaded),
                    Expanded(child: _table(loaded, parents)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// 一覧のカードの高さ(台帳と同じ。画面の高さに追随する)。
  double _cardHeight(double available, int rows) {
    if (!available.isFinite) return 150 + (rows + 1) * 44;
    final max = available - 32;
    return max < 200 ? 200 : max;
  }

  /// 編集モードの操作バー: 選んだ親と、その親の子を追加するボタン(台帳の行の操作と同じ配置)。
  Widget _childActionBar(_Loaded loaded) {
    final strings = widget.scope.strings;
    final p = _selected;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        spacing: 12,
        children: [
          Expanded(
            child: Text(
              p == null
                  ? strings.actionHint
                  : '${strings.actionSelected}: ${_title(loaded, p)}',
              key: const ValueKey('actionSelection'),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          OutlinedButton.icon(
            key: const ValueKey('nestedAddChild'),
            icon: const Icon(Icons.playlist_add),
            label: Text(strings.nested.add),
            onPressed: p == null ? null : () => _add(p.id),
          ),
        ],
      ),
    );
  }

  String _title(_Loaded loaded, EntityRecord p) {
    final first = _parentColumns(loaded, widget.scope.strings).firstOrNull;
    final name = first == null ? '' : first.read(p);
    return name.isEmpty ? p.id : name;
  }

  Widget _table(_Loaded loaded, List<EntityRecord> parents) {
    final scope = widget.scope;
    final s = scope.strings;
    final childColumns = columnsOf(
      loaded.childDefinition,
      scope.labels,
      loaded.childNames,
      yes: loaded.childDefinition.compactFlags ? '✓' : s.yes,
      no: loaded.childDefinition.compactFlags ? '' : s.no,
      onDownload: (file) => scope.downloadFile(context, file),
      money: scope.money,
      languageCode: scope.languageCode,
      provisionalMark: s.provisionalMark,
      updateAtLabel: s.updateAtLabel,
      updaterLabel: s.updaterLabel,
    );
    final columns = _parentColumns(loaded, s);
    // 親の表(flgtable_lib)の各行を、子の表として展開する(初期はすべて開く)
    return FlgTable<EntityRecord>(
      key: ValueKey(
        'nested:$_generation:${scope.labels.entity(widget.entityKey)}:$_query',
      ),
      columns: columns,
      items: parents,
      rowKey: (r) => r.id,
      config: TableConfig(
        sortEnabled: true,
        filterEnabled: true,
        rowSelection: _editing ? RowSelectionMode.single : RowSelectionMode.none,
        frozenColumnKey: columns.firstOrNull?.key,
      ),
      columnLayout: _layout,
      onColumnLayoutChanged: scope.columnLayouts == null ? null : _layoutChanged,
      rowStyles: loaded.parentDefinition.rowStyles,
      events: TableEvents<EntityRecord>(
        onRowActivated: _editing && widget.onEditParent != null
            ? _editParent
            : null,
        onSelectionChanged: (rows) =>
            setState(() => _selected = rows.firstOrNull),
      ),
      childTable: ChildTableDefinition<EntityRecord, EntityRecord>(
        initiallyExpanded: true,
        arrayGetter: (p) => loaded.children[p.id] ?? const [],
        rowKey: (r) => r.id,
        columns: childColumns,
        config: const TableConfig(sortEnabled: true),
        events: TableEvents<EntityRecord>(
          onRowActivated: _editing ? _edit : null,
        ),
      ),
    );
  }
}

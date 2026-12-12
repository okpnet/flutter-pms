import 'package:loadux_lib/loadux_lib.dart';
import 'package:app_shell/app_shell.dart';
import 'package:flgtable_lib/flgtable_lib.dart';
import 'package:flutter/material.dart';

import '../definition.dart';
import '../i18n/strings.g.dart';
import '../record.dart';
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

  Future<_Loaded> _load() async {
    final catalog = widget.scope.catalog;
    final childRepo = catalog.repository(widget.entityKey);
    final nest = childRepo?.definition.nest;
    if (childRepo == null || nest == null) {
      throw StateError('表の中の表の指定が無い実体: ${widget.entityKey}');
    }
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
      yes: s.yes,
      no: s.no,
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
    final s = scope.strings;
    return ScreenScaffold(
      title: widget.title ?? scope.labels.entity(widget.entityKey),
      group: scope.groupLabel,
      actions: [
        if (_editing && widget.onNewParent != null)
          TextButton.icon(
            key: const ValueKey('nestedNewParent'),
            icon: const Icon(Icons.add),
            label: Text(s.nested.add),
            onPressed: _newParent,
          ),
        // 選んだ親(行を選ぶ)に、子を追加する
        if (_editing)
          TextButton.icon(
            key: const ValueKey('nestedAddChild'),
            icon: const Icon(Icons.playlist_add),
            label: Text(s.nested.add),
            onPressed: _selected == null ? null : () => _add(_selected!.id),
          ),
        TextButton.icon(
          key: const ValueKey('nestedEdit'),
          icon: Icon(_editing ? Icons.check : Icons.edit_outlined),
          label: Text(_editing ? s.nested.done : s.nested.edit),
          onPressed: () => setState(() {
            _editing = !_editing;
            _selected = null;
            _generation++;
          }),
        ),
      ],
      body: FutureBuilder<_Loaded>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text(s.loadFailed));
          final loaded = snapshot.data;
          if (loaded == null) {
            return const LoadingIndicator.centered();
          }
          return _body(loaded);
        },
      ),
    );
  }

  Widget _body(_Loaded loaded) {
    final scope = widget.scope;
    final s = scope.strings;
    if (loaded.parents.isEmpty) return Center(child: Text(s.noData));

    final childColumns = columnsOf(
      loaded.childDefinition,
      scope.labels,
      loaded.childNames,
      yes: s.yes,
      no: s.no,
      onDownload: (file) => scope.downloadFile(context, file),
      money: scope.money,
      languageCode: scope.languageCode,
      provisionalMark: s.provisionalMark,
      updateAtLabel: s.updateAtLabel,
      updaterLabel: s.updaterLabel,
    );

    // 親の表(flgtable_lib)の各行を、子の表として展開する(初期はすべて開く)
    return Padding(
      padding: const EdgeInsets.all(12),
      child: FlgTable<EntityRecord>(
        key: ValueKey('nested:$_generation'),
        columns: _parentColumns(loaded, s),
        items: loaded.parents,
        rowKey: (r) => r.id,
        config: const TableConfig(
          sortEnabled: true,
          filterEnabled: true,
          rowSelection: RowSelectionMode.single,
        ),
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
      ),
    );
  }
}

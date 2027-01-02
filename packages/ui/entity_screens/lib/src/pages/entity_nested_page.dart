import 'dart:async';

import 'package:loadux_lib/loadux_lib.dart';
import 'package:app_shell/app_shell.dart';
import 'package:flgtable_lib/flgtable_lib.dart';
import 'package:flutter/material.dart';

import '../definition.dart';
import '../i18n/strings.g.dart';
import '../record.dart';
import '../repository.dart';
import 'entity_scope.dart';
import 'load_failure_log.dart';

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
    this.onAction,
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

  /// 子の行への操作([EntityDefinition.rowActions])の処理。null のときは、子の行を選べない・操作を出さない。
  /// 編集モードで子の行を選ぶと、操作バーのメニューに、その行に使える操作が出る(台帳と同じ作り)。
  final Future<void> Function(RowAction action, EntityRecord child)? onAction;

  @override
  State<EntityNestedPage> createState() => _EntityNestedPageState();
}

class _Loaded {
  _Loaded({
    required this.parentDefinition,
    required this.childDefinition,
    required this.parents,
    required this.children,
    required this.parentNames,
    required this.childNames,
    this.partial = false,
    this.total = 0,
  });

  final EntityDefinition parentDefinition;
  final EntityDefinition childDefinition;
  List<EntityRecord> parents;
  final Map<String, List<EntityRecord>> children;

  /// 親が全件に満たない(親の取得元が [IQueryableEntityRepository] で、件数が最初の 1 ページを超える)。
  /// このとき、検索は DB へ渡し、子は表示している親の分だけ読む。
  final bool partial;

  /// 検索条件に合う親の全件数([partial] のとき)。
  int total;
  final ReferenceNames parentNames;
  final ReferenceNames childNames;
}

class _EntityNestedPageState extends State<EntityNestedPage> {
  late Future<_Loaded> _future = _load();
  bool _editing = false;
  EntityRecord? _selected;

  /// 選んだ子の行(親の行を選ぶと外れる。どちらか一方だけが操作の対象)。
  EntityRecord? _selectedChild;
  int _generation = 0;
  String _query = '';

  /// 利用者が変えた列の幅・非表示(親の表。台帳と同じく、保存先から読み、変えるたびに保存する)。
  ColumnLayout? _layout;

  String get _layoutKey => '${widget.entityKey}:nested';

  void _layoutChanged(ColumnLayout l) {
    _layout = l;
    widget.scope.columnLayouts?.save(_layoutKey, l);
  }

  static const _parentPage = 100;
  Timer? _searchTimer;
  bool _loadingMore = false;

  @override
  void dispose() {
    _searchTimer?.cancel();
    super.dispose();
  }

  /// 表示する親の子を、まとめて読む(子の取得元が問い合わせに対応していれば 1 回。無ければ親ごと)。
  Future<void> _loadChildren(
    IEntityRepository childRepo,
    List<EntityRecord> parents,
    Map<String, List<EntityRecord>> into,
  ) async {
    if (parents.isEmpty) return;
    if (childRepo is IQueryableEntityRepository) {
      final page = await childRepo.query(
        EntityQuery(parentIds: {for (final p in parents) p.id}, take: 100000),
      );
      for (final c in page.records) {
        final p = c.parentId;
        if (p != null) (into[p] ??= []).add(c);
      }
      return;
    }
    final perParent = await Future.wait([
      for (final p in parents) childRepo.findByParent(p.id),
    ]);
    for (var i = 0; i < parents.length; i++) {
      if (perParent[i].isNotEmpty) into[parents[i].id] = perParent[i];
    }
  }

  /// 検索窓の文字を DB へ渡して、親を引き直す([_Loaded.partial] のとき)。親の値に合う親と、子の値に合う子の親を合わせる。
  Future<void> _searchPartial(_Loaded loaded) async {
    final parentRepo = widget.scope.catalog.repository(loaded.parentDefinition.key);
    final childRepo = widget.scope.catalog.repository(widget.entityKey);
    if (parentRepo is! IQueryableEntityRepository || childRepo == null) return;
    final word = _query.trim();
    final page = await parentRepo.query(EntityQuery(keyword: word, take: _parentPage,));
    var parents = page.records;
    var total = page.total;
    if (word.isNotEmpty && childRepo is IQueryableEntityRepository) {
      final hit = await childRepo.query(EntityQuery(keyword: word, take: 200));
      final have = {for (final p in parents) p.id};
      final extra = {
        for (final c in hit.records)
          if (c.parentId != null && !have.contains(c.parentId)) c.parentId!,
      };
      if (extra.isNotEmpty) {
        final more = await parentRepo.query(EntityQuery(ids: extra, take: extra.length));
        parents = [...parents, ...more.records];
        total += more.records.length;
      }
    }
    final children = <String, List<EntityRecord>>{};
    await _loadChildren(childRepo, parents, children);
    if (!mounted || word != _query.trim()) return;
    setState(() {
      loaded.parents = parents;
      loaded.total = total;
      loaded.children
        ..clear()
        ..addAll(children);
      _selected = null;
      _selectedChild = null;
    });
  }

  /// 親の続きを読む(検索していないとき)。
  Future<void> _loadMoreParents(_Loaded loaded) async {
    final parentRepo = widget.scope.catalog.repository(loaded.parentDefinition.key);
    final childRepo = widget.scope.catalog.repository(widget.entityKey);
    if (parentRepo is! IQueryableEntityRepository || childRepo == null || _loadingMore) return;
    setState(() => _loadingMore = true);
    try {
      final page = await parentRepo.query(EntityQuery(skip: loaded.parents.length, take: _parentPage));
      final children = <String, List<EntityRecord>>{};
      await _loadChildren(childRepo, page.records, children);
      if (!mounted) return;
      setState(() {
        loaded.parents = [...loaded.parents, ...page.records];
        loaded.total = page.total;
        loaded.children.addAll(children);
      });
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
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
    // 親が全件に満たないときは、親を 1 ページずつ読み、子は表示している親の分だけ読む(検索は DB へ)
    if (parentRepo is IQueryableEntityRepository) {
      final first = await parentRepo.query(const EntityQuery(take: _parentPage));
      if (first.total > first.records.length) {
        final children = <String, List<EntityRecord>>{};
        await _loadChildren(childRepo, first.records, children);
        return _Loaded(
          parentDefinition: parentRepo.definition,
          childDefinition: childRepo.definition,
          parents: first.records,
          children: children,
          parentNames: namesOf(await loadReferenceOptions(catalog, parentRepo.definition)),
          childNames: namesOf(await loadReferenceOptions(catalog, childRepo.definition)),
          partial: true,
          total: first.total,
        );
      }
    }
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
      parentNames: await namesWithMissing(
        catalog,
        parentRepo.definition,
        await loadReferenceOptions(catalog, parentRepo.definition),
        parents,
      ),
      childNames: await namesWithMissing(
        catalog,
        childRepo.definition,
        await loadReferenceOptions(catalog, childRepo.definition),
        [for (final l in children.values) ...l],
      ),
    );
  }

  void _reload() => setState(() {
    _generation++;
    _selected = null;
    _selectedChild = null;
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
        label: '${_childCountName(parentKey)}${s.nested.countSuffix}',
        type: ColumnType.number,
        sortable: false,
        filterable: false,
        getter: (r) => '${loaded.children[r.id]?.length ?? 0}',
      ),
    ];
  }

  /// 子の件数の列の名前。逆引きの表示名があればそれ、無い(内部名のまま返る)ときは子の実体の名称。
  String _childCountName(String parentKey) {
    final labels = widget.scope.labels;
    final reverse = labels.reverse(parentKey, widget.entityKey);
    return reverse == widget.entityKey ? labels.entity(widget.entityKey) : reverse;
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
            logLoadFailure(context, widget.entityKey, snapshot.error, snapshot.stackTrace);
            return Center(child: Text(scope.strings.loadFailed));
          }
          final loaded = snapshot.data;
          if (loaded == null) {
            return const LoadingIndicator.centered();
          }
          // 検索・再読み込み・続きの読み込みの間は、前の表を残したまま、上端に読み込み中のバーを出す
          final busy =
              snapshot.connectionState == ConnectionState.waiting ||
              _loadingMore;
          return Stack(
            fit: StackFit.expand,
            children: [
              _page(loaded),
              if (busy)
                const Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: LoadingBar(),
                ),
            ],
          );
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
    final keyword = _query.trim().toLowerCase();
    final parents = [
      for (final p in loaded.parents)
        if (loaded.partial || keyword.isEmpty || _text(loaded, p).contains(keyword)) p,
    ];
    return LedgerFrame(
      searchHint: strings.searchHint,
      searchKey: const ValueKey('nestedSearch'),
      onSearchChanged: (v) {
        setState(() {
          _query = v;
          _selected = null;
          _selectedChild = null;
        });
        if (loaded.partial) {
          _searchTimer?.cancel();
          _searchTimer = Timer(const Duration(milliseconds: 350), () => _searchPartial(loaded));
        }
      },
      actions: [
        OutlinedButton.icon(
          key: const ValueKey('nestedEdit'),
          icon: Icon(_editing ? Icons.check : Icons.edit_outlined, size: 18),
          label: Text(_editing ? strings.editDone : strings.editMode),
          onPressed: () => setState(() {
            _editing = !_editing;
            _selected = null;
            _selectedChild = null;
            _generation++;
          }),
        ),
        if (loaded.partial && _query.trim().isEmpty && loaded.parents.length < loaded.total)
          OutlinedButton.icon(
            key: const ValueKey('nestedLoadMore'),
            icon: const Icon(Icons.expand_more, size: 18),
            label: Text(strings.loadMore(count: (loaded.total - loaded.parents.length).clamp(0, _parentPage))),
            onPressed: _loadingMore ? null : () => _loadMoreParents(loaded),
          ),
        if (_editing && widget.onNewParent != null)
          FilledButton.icon(
            key: const ValueKey('nestedNewParent'),
            icon: const Icon(Icons.add, size: 18),
            label: Text(strings.create),
            onPressed: _newParent,
          ),
      ],
      countText:
          '${strings.listCount(total: loaded.partial ? loaded.total : loaded.parents.length, shown: parents.length)}'
          '${_editing ? ' ${strings.editHint}' : ''}',
      actionBar: _editing ? _childActionBar(loaded) : null,
      body: _table(loaded, parents),
    );
  }

  /// 編集モードの操作バー: 選んだ親と、その親の子を追加するボタン(台帳の行の操作と同じ配置)。
  Widget _childActionBar(_Loaded loaded) {
    final strings = widget.scope.strings;
    final p = _selected;
    final c = _selectedChild;
    final actions = c == null
        ? const <RowAction>[]
        : [
            for (final a in loaded.childDefinition.rowActions)
              if (a.visibleFor(c)) a,
          ];
    final childName = c == null ? null : _childTitle(loaded, c);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        spacing: 12,
        children: [
          Expanded(
            child: Text(
              c != null
                  ? '${strings.actionSelected}: $childName'
                  : p == null
                  ? strings.actionHint
                  : '${strings.actionSelected}: ${_title(loaded, p)}',
              key: const ValueKey('actionSelection'),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (widget.onAction != null && loaded.childDefinition.rowActions.isNotEmpty)
            MenuAnchor(
              menuChildren: [
                for (final a in actions)
                  MenuItemButton(
                    key: ValueKey('action:${a.key}'),
                    onPressed: () async {
                      await widget.onAction!(a, c!);
                      if (mounted) _reload();
                    },
                    child: Text(
                      a.labelFor(Localizations.localeOf(context).languageCode) ??
                          widget.scope.labels.field(widget.entityKey, a.key),
                    ),
                  ),
              ],
              builder: (context, controller, _) => OutlinedButton.icon(
                key: const ValueKey('actionMenu'),
                icon: const Icon(Icons.arrow_drop_down),
                label: Text(strings.actionMenu),
                onPressed: actions.isEmpty
                    ? null
                    : () => controller.isOpen
                          ? controller.close()
                          : controller.open(),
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

  /// 子の行の名前(子の表の先頭の列の値)。
  String _childTitle(_Loaded loaded, EntityRecord c) {
    final s = widget.scope;
    final first = columnsOf(
      loaded.childDefinition,
      s.labels,
      loaded.childNames,
      yes: s.strings.yes,
      no: s.strings.no,
      money: s.money,
      languageCode: s.languageCode,
    ).firstOrNull;
    final name = first == null ? '' : first.read(c);
    return name.isEmpty ? c.id : name;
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
    final childActions =
        widget.onAction != null && loaded.childDefinition.rowActions.isNotEmpty;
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
        onSelectionChanged: (rows) => setState(() {
          _selected = rows.firstOrNull;
          if (_selected != null) _selectedChild = null;
        }),
      ),
      childTable: ChildTableDefinition<EntityRecord, EntityRecord>(
        initiallyExpanded: true,
        arrayGetter: (p) => loaded.children[p.id] ?? const [],
        rowKey: (r) => r.id,
        columns: childColumns,
        config: TableConfig(
          sortEnabled: true,
          // 子の行への操作があるときは、編集モードで子の行も選べる(上部の操作バーから操作する)
          rowSelection: _editing && childActions
              ? RowSelectionMode.single
              : RowSelectionMode.none,
        ),
        events: TableEvents<EntityRecord>(
          onRowActivated: _editing ? _edit : null,
          onSelectionChanged: (rows) => setState(() {
            final r = rows.firstOrNull;
            // 選び直したとき、別の表の選択が残らないよう、最後に選んだ行だけを対象にする
            if (r != null) {
              _selectedChild = r;
              _selected = null;
            } else if (_selectedChild != null) {
              _selectedChild = null;
            }
          }),
        ),
      ),
    );
  }
}

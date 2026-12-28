part of 'entity_edit_page.dart';

// 編集画面の下に出す、所有する子の台帳と、参照している一覧(entity_edit_page.dart の一部)。

/// 親の編集画面の下に出す、所有する子の台帳。
class _ChildSection extends StatefulWidget {
  const _ChildSection({
    super.key,
    required this.definition,
    required this.ownerId,
    required this.scope,
    required this.onOpen,
  });

  final EntityDefinition definition;
  final String ownerId;
  final EntityScope scope;
  final Future<void> Function(String childKey, String? id, String ownerId)
  onOpen;

  @override
  State<_ChildSection> createState() => _ChildSectionState();
}

class _ChildSectionState extends State<_ChildSection> {
  late Future<_ChildData> _future = _load();
  int _generation = 0;

  Future<_ChildData> _load() async {
    final repository = widget.scope.catalog.repository(widget.definition.key)!;
    final options = await loadReferenceOptions(
      widget.scope.catalog,
      widget.definition,
    );
    final records = await repository.findByParent(widget.ownerId);
    return _ChildData(records, namesOf(options));
  }

  Future<void> _open(String? id) async {
    await widget.onOpen(widget.definition.key, id, widget.ownerId);
    if (mounted) {
      setState(() {
        _generation++;
        _future = _load();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final scope = widget.scope;
    final theme = Theme.of(context);
    // 画面案: 枠(カード)に、見出し・右に「追加」・一覧。空のときは、空の表を出さず、短い文だけ
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    scope.labels.entity(widget.definition.key),
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () => _open(null),
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(scope.strings.add),
                ),
              ],
            ),
            const SizedBox(height: 12),
            FutureBuilder<_ChildData>(
              future: _future,
              builder: (context, snapshot) {
                final data = snapshot.data;
                if (snapshot.hasError) {
                  logLoadFailure(
                    context,
                    '子の台帳',
                    snapshot.error,
                    snapshot.stackTrace,
                  );
                  return Center(child: Text(scope.strings.loadFailed));
                }
                if (data == null) {
                  return const SizedBox(
                    height: 80,
                    child: LoadingIndicator.centered(),
                  );
                }
                if (data.records.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      scope.strings.noData,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  );
                }
                return SizedBox(
                  height: (data.records.length * 40.0 + 48).clamp(120, 320),
                  child: FlgTable<EntityRecord>(
                    key: ValueKey('${widget.definition.key}:$_generation'),
                    columns: columnsOf(
                      widget.definition,
                      scope.labels,
                      data.names,
                      onDownload: (file) => scope.downloadFile(context, file),
                      money: scope.money,
                      languageCode: scope.languageCode,
                      provisionalMark: scope.strings.provisionalMark,
                      updateAtLabel: scope.strings.updateAtLabel,
                      updaterLabel: scope.strings.updaterLabel,
                    ),
                    items: data.records,
                    rowKey: (r) => r.id,
                    config: const TableConfig(sortEnabled: true),
                    events: TableEvents<EntityRecord>(
                      onRowActivated: (r) => _open(r.id),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ChildData {
  const _ChildData(this.records, this.names);

  final List<EntityRecord> records;
  final ReferenceNames names;
}

/// この実体を参照している一覧(例: 力量を持つ作業者)。読み取り専用で、
/// 行を開くと参照している側の編集へ進む。
class _ReverseSection extends StatefulWidget {
  const _ReverseSection({
    super.key,
    required this.entityKey,
    required this.reverse,
    required this.targetId,
    required this.scope,
    required this.onOpen,
    this.onOpenRelated,
  });

  final Future<void> Function(
    String entityKey,
    String? id,
    Map<String, String> initialValues,
  )?
  onOpenRelated;
  final String entityKey;
  final ReverseList reverse;
  final String targetId;
  final EntityScope scope;
  final Future<void> Function(String childKey, String? id, String ownerId)
  onOpen;

  @override
  State<_ReverseSection> createState() => _ReverseSectionState();
}

class _ReverseSectionState extends State<_ReverseSection> {
  late Future<_ReverseData> _future = _load();
  int _generation = 0;

  static const _ownerKey = '_owner';

  Future<_ReverseData> _load() async {
    final catalog = widget.scope.catalog;
    final repository = catalog.repository(widget.reverse.entity);
    if (repository == null) return const _ReverseData(null, [], {}, {});
    final definition = repository.definition;
    final options = await loadReferenceOptions(catalog, definition);
    final all = await repository.find(take: 100000);
    final records = [
      for (final r in all)
        if (r.valueOf(widget.reverse.field) == widget.targetId) r,
    ];
    // 所有する親(例: 作業者)の表示名
    final owners = <String, String>{};
    final ownerKey = definition.owner;
    if (ownerKey != null) {
      for (final o in await catalog.options(ownerKey)) {
        owners[o.id] = o.label;
      }
    }
    return _ReverseData(definition, records, namesOf(options), owners);
  }

  bool get _related => widget.reverse.editable && widget.onOpenRelated != null;

  void _reload() {
    if (mounted) {
      setState(() {
        _generation++;
        _future = _load();
      });
    }
  }

  Future<void> _add() async {
    await widget.onOpenRelated!(widget.reverse.entity, null, {
      widget.reverse.field: widget.targetId,
    });
    _reload();
  }

  Future<void> _open(EntityRecord record) async {
    if (_related) {
      await widget.onOpenRelated!(widget.reverse.entity, record.id, const {});
      _reload();
      return;
    }
    final ownerId = record.parentId;
    if (ownerId == null) return;
    await widget.onOpen(widget.reverse.entity, record.id, ownerId);
    if (mounted) {
      setState(() {
        _generation++;
        _future = _load();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final scope = widget.scope;
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    scope.labels.reverse(
                      widget.entityKey,
                      widget.reverse.entity,
                    ),
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (_related)
                  OutlinedButton.icon(
                    key: ValueKey('reverse-add-' + widget.reverse.entity),
                    onPressed: _add,
                    icon: const Icon(Icons.add, size: 18),
                    label: Text(scope.strings.add),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            FutureBuilder<_ReverseData>(
              future: _future,
              builder: (context, snapshot) {
                final data = snapshot.data;
                if (snapshot.hasError) {
                  logLoadFailure(
                    context,
                    '${widget.entityKey}(関連の一覧)',
                    snapshot.error,
                    snapshot.stackTrace,
                  );
                  return Center(child: Text(scope.strings.loadFailed));
                }
                if (data == null) {
                  return const SizedBox(
                    height: 80,
                    child: LoadingIndicator.centered(),
                  );
                }
                final definition = data.definition;
                if (definition == null || data.records.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      scope.strings.noData,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  );
                }
                final columns = [
                  if (definition.owner != null)
                    ColumnDefinition<EntityRecord>(
                      key: _ownerKey,
                      label: scope.labels.entity(definition.owner!),
                      getter: (r) => data.owners[r.parentId] ?? '',
                    ),
                  ...columnsOf(
                    definition,
                    scope.labels,
                    data.names,
                    onDownload: (file) => scope.downloadFile(context, file),
                    money: scope.money,
                    languageCode: scope.languageCode,
                    provisionalMark: scope.strings.provisionalMark,
                    updateAtLabel: scope.strings.updateAtLabel,
                    updaterLabel: scope.strings.updaterLabel,
                  ),
                ];
                return SizedBox(
                  height: (data.records.length * 40.0 + 48).clamp(120, 320),
                  child: FlgTable<EntityRecord>(
                    key: ValueKey('${widget.reverse.entity}:$_generation'),
                    columns: columns,
                    items: data.records,
                    rowKey: (r) => r.id,
                    config: const TableConfig(sortEnabled: true),
                    events: TableEvents<EntityRecord>(onRowActivated: _open),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ReverseData {
  const _ReverseData(this.definition, this.records, this.names, this.owners);

  final EntityDefinition? definition;
  final List<EntityRecord> records;
  final ReferenceNames names;
  final Map<String, String> owners;
}

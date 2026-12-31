part of 'entity_feature_module.dart';

// 台帳・編集の「帳票」「印刷」のボタンと、帳票の要求の組み立て(entity_feature_module.dart の一部)。

extension _EntityFeatureReports on EntityFeatureModule {
  /// 台帳の見出しの「帳票」ボタン。いま見ている台帳(列・表示名・絞り込み)を帳票の要求にして、帳票の出力の画面へ進む。
  /// 帳票の出力の機能は、アクセスパス(`/e/<実体のキー>`)のレポートマスタ(標準 + 使えるレポート)を使う。
  Widget _reportButton(WidgetRef ref, String key, Map<String, String> filter) {
    final ja = ref.watch(localeProvider).languageCode == 'ja';
    return OutlinedButton.icon(
      key: const ValueKey('entityReport'),
      icon: const Icon(Icons.description_outlined, size: 18),
      label: Text(ja ? 'プレビュー' : 'Preview'),
      onPressed: () async {
        final request = _reportRequest(ref, key, filter);
        if (request == null) return;
        ref.read(entityReportRequestsProvider.notifier).put(request);
        await ref
            .read(commandBusProvider)
            .execute(
              ScreenFeatureDestination(
                'report',
                query: {'path': request.accessPath},
              ),
            );
      },
    );
  }

  /// 台帳の見出しの「印刷」ボタン。いま見ている台帳の標準の帳票を、画面を開いてすぐ印刷ダイアログで出す
  /// (プレビューで中身を確かめたいときは「帳票」ボタン)。
  Widget _printButton(WidgetRef ref, String key, Map<String, String> filter) {
    final ja = ref.watch(localeProvider).languageCode == 'ja';
    return OutlinedButton.icon(
      key: const ValueKey('entityPrint'),
      icon: const Icon(Icons.print_outlined, size: 18),
      label: Text(ja ? '印刷' : 'Print'),
      onPressed: () async {
        final request = _reportRequest(ref, key, filter);
        if (request == null) return;
        ref.read(entityReportRequestsProvider.notifier).put(request);
        await ref
            .read(commandBusProvider)
            .execute(
              ScreenFeatureDestination(
                'report',
                query: {'path': request.accessPath, 'action': 'print'},
              ),
            );
      },
    );
  }

  /// 帳票の表に出す項目(複数行・ファイル・条件は、リストの表に向かないため出さない。レコードレポートの見出しは複数行も出す)。
  static List<FieldDefinition> _reportFields(
    EntityDefinition definition, {
    required bool record,
  }) => [
    for (final f in definition.fields)
      if (f.kind != FieldKind.file &&
          f.kind != FieldKind.condition &&
          (record || f.kind != FieldKind.multiline))
        f,
  ];

  /// 台帳の行を、帳票の表示値の行にする(参照は参照先の表示名・真偽は はい/いいえ)。
  static Future<List<Map<String, Object?>>> _reportRows(
    EntityCatalog catalog,
    List<FieldDefinition> fields,
    List<EntityRecord> records,
  ) async {
    final options = <String, Map<String, String>>{};
    for (final f in fields) {
      if (f.kind != FieldKind.reference || f.reference == null) continue;
      options[f.key] = {
        for (final o in await catalog.options(f.reference!)) o.id: o.label,
      };
    }
    return [
      for (final r in records)
        {
          for (final f in fields)
            f.key: switch (f.kind) {
              FieldKind.reference =>
                options[f.key]?[r.valueOf(f.key)] ?? r.valueOf(f.key),
              FieldKind.flag => r.valueOf(f.key) == flagOn ? 'はい' : 'いいえ',
              _ => r.valueOf(f.key),
            },
        },
    ];
  }

  static List<EntityReportColumn> _reportColumns(
    EntityLabels labels,
    String key,
    List<FieldDefinition> fields,
  ) => [
    for (final f in fields)
      EntityReportColumn(
        key: f.key,
        label: labels.field(key, f.key),
        numeric: f.kind == FieldKind.number,
      ),
  ];

  /// 台帳の一覧(リストレポート)の要求。
  EntityReportRequest? _reportRequest(
    WidgetRef ref,
    String key,
    Map<String, String> filter,
  ) {
    // 取得元(GraphQL 版)の定義を優先する(取得元だけが足した読み取り専用の項目。例: スキップの警告)
    final catalog = ref.read(entityCatalogProvider);
    final definition =
        catalog.repository(key)?.definition ??
        definitions.where((d) => d.key == key).firstOrNull;
    if (definition == null) return null;
    final labels = labelsOf(ref);
    final fields = _reportFields(definition, record: false);
    return EntityReportRequest(
      accessPath: '/e/$key',
      title: labels.entity(key),
      columns: _reportColumns(labels, key, fields),
      loadRows: () async {
        final repository = catalog.repository(key);
        if (repository == null) return const [];
        final records = await repository.find(take: 100000);
        return _reportRows(catalog, fields, [
          for (final r in records)
            if (filter.entries.every((e) => r.valueOf(e.key) == e.value)) r,
        ]);
      },
    );
  }

  /// 選んだ 1 件(レコードレポート。所有する子の台帳・明細を含む)の要求。
  EntityReportRequest? _recordReportRequest(
    WidgetRef ref,
    String key,
    EntityRecord record,
  ) {
    // 取得元(GraphQL 版)の定義を優先する(取得元だけが足した読み取り専用の項目。例: スキップの警告)
    final catalog = ref.read(entityCatalogProvider);
    final definition =
        catalog.repository(key)?.definition ??
        definitions.where((d) => d.key == key).firstOrNull;
    if (definition == null) return null;
    final labels = labelsOf(ref);
    final fields = _reportFields(definition, record: true);
    final children = <EntityReportChild>[];
    for (final child in catalog.childrenOf(key)) {
      final childFields = _reportFields(child, record: false);
      children.add(
        EntityReportChild(
          key: child.key,
          title: labels.entity(child.key),
          columns: _reportColumns(labels, child.key, childFields),
          loadRows: () async {
            final repository = catalog.repository(child.key);
            if (repository == null) return const [];
            return _reportRows(
              catalog,
              childFields,
              await repository.findByParent(record.id),
            );
          },
        ),
      );
    }
    return EntityReportRequest(
      accessPath: '/e/$key',
      title: labels.entity(key),
      record: true,
      columns: _reportColumns(labels, key, fields),
      loadRows: () => _reportRows(catalog, fields, [record]),
      children: children,
    );
  }
}

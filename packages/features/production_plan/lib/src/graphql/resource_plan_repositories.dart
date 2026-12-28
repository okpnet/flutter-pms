part of 'production_plan_repositories.dart';

// 資材計画・生産計画の取得元(production_plan_repositories.dart の一部)。

class _ResourcePlanRepository extends _ReadOnlyRepository {
  _ResourcePlanRepository(
    super.definition,
    super.client,
    super.language, {
    super.auditUser,
  });

  EntityRecord _record(
    Query$ResourcePlanPageRead$allTransResourcePlans$nodes n,
  ) => EntityRecord(
    id: n.transResourcePlanId,
    values: {
      ...entityUpdaterValue(n),
      'trans_order_detail_id': _ReadOnlyRepository.text(n.transOrderDetailId),
      'trans_unrecognized_detail_id': _ReadOnlyRepository.text(
        n.transUnrecognizedDetailId,
      ),
      'item_id': _ReadOnlyRepository.text(n.itemId),
      'parent_trans_operations_plan_id': _ReadOnlyRepository.text(
        n.parentTransOperationsPlanId,
      ),
      'register_at': _ReadOnlyRepository.date(n.registerAt),
      'quantity': _ReadOnlyRepository.number(n.quantity),
      'inventory_resavation': _ReadOnlyRepository.number(n.inventoryResavation),
      'deadline': _ReadOnlyRepository.date(n.deadline),
      'remarks': _ReadOnlyRepository.text(n.remarks),
    },
  );

  Future<List<EntityRecord>> _read(
    int first,
    int offset,
    Map<String, dynamic> filter,
  ) async {
    final result = await client.query$ResourcePlanPageRead(
      Options$Query$ResourcePlanPageRead(
        variables: Variables$Query$ResourcePlanPageRead.fromJson({
          'first': first,
          'offset': offset,
          'languageCodeId': await language.id,
          if (filter.isNotEmpty) 'filter': filter,
        }),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
    return [
      for (final n
          in result.parsedData?.allTransResourcePlans?.nodes ??
              const <Query$ResourcePlanPageRead$allTransResourcePlans$nodes?>[])
        if (n != null) _record(n),
    ];
  }

  @override
  Future<List<EntityRecord>> find({
    required int take,
    int skip = 0,
    Expression? predicate,
    SortExpression? orders,
  }) => _read(take, skip, const {});

  @override
  Future<EntityRecord?> findById(String id) async {
    final rows = await _read(1, 0, {
      'transResourcePlanId': {'equalTo': id},
    });
    return rows.isEmpty ? null : rows.first;
  }

  @override
  Future<List<EntityRecord>> findByParent(String? parentId) async => const [];

  @override
  Future<EntityRecord> save(EntityRecord record) async {
    validate(record);
    // 最上位の資材計画の新規登録(生産指示)は DB の関数 production_order_register で行う。
    // 需要の元(受注明細か非計上明細)のどちらか 1 つが必須(どちらも無い資材計画は安全在庫の枠と区別できない)。
    if (record.id.isEmpty &&
        (_ReadOnlyRepository.str(record, 'parent_trans_operations_plan_id') ??
                '')
            .isEmpty) {
      return _register(record);
    }
    final itemId = _ReadOnlyRepository.str(record, 'item_id')!;
    final vars = <String, dynamic>{
      'transOrderDetailId': _ReadOnlyRepository.str(
        record,
        'trans_order_detail_id',
      ),
      'transUnrecognizedDetailId': _ReadOnlyRepository.str(
        record,
        'trans_unrecognized_detail_id',
      ),
      'parentTransOperationsPlanId': _ReadOnlyRepository.str(
        record,
        'parent_trans_operations_plan_id',
      ),
      'registerAt': _ReadOnlyRepository.isoDate(record, 'register_at'),
      'quantity': _ReadOnlyRepository.str(record, 'quantity'),
      'inventoryResavation': _ReadOnlyRepository.str(
        record,
        'inventory_resavation',
      ),
      'deadline': _ReadOnlyRepository.isoDate(record, 'deadline'),
      'itemHistoryId': await itemHistoryId(itemId),
      'itemId': itemId,
      'remarks': _ReadOnlyRepository.str(record, 'remarks'),
    };
    final au = await updater();
    if (au != null) {
      vars['updateUserId'] = au.staffId;
      vars['updateUserHistoryId'] = au.staffHistoryId;
    }
    String id;
    if (record.id.isEmpty) {
      final result = await client.mutate$ResourcePlanPageCreate(
        Options$Mutation$ResourcePlanPageCreate(
          variables: Variables$Mutation$ResourcePlanPageCreate.fromJson(vars),
        ),
      );
      final e = result.exception;
      if (e != null) throw e;
      id = result
          .parsedData!
          .createTransResourcePlan!
          .transResourcePlan!
          .transResourcePlanId;
    } else {
      final result = await client.mutate$ResourcePlanPageEdit(
        Options$Mutation$ResourcePlanPageEdit(
          variables: Variables$Mutation$ResourcePlanPageEdit.fromJson({
            ...vars,
            'transResourcePlanId': record.id,
          }),
        ),
      );
      final e = result.exception;
      if (e != null) throw e;
      id = record.id;
    }
    return (await findById(id)) ?? record;
  }

  /// 生産指示の新規登録(DB の関数 `production_order_register`。資材計画・生産計画を 1 回で作る。品目は需要の元の品目)。
  Future<EntityRecord> _register(EntityRecord record) async {
    final od = _ReadOnlyRepository.str(record, 'trans_order_detail_id');
    final ud = _ReadOnlyRepository.str(record, 'trans_unrecognized_detail_id');
    final hasOd = od != null && od.isNotEmpty;
    final hasUd = ud != null && ud.isNotEmpty;
    if (hasOd == hasUd) {
      final error = hasOd
          ? EntityFieldError.invalidChoice
          : EntityFieldError.required;
      throw EntityValidationException({
        'trans_order_detail_id': error,
        'trans_unrecognized_detail_id': error,
      });
    }
    final au = await updater();
    final result = await client.mutate$ProductionOrderRegisterPageCall(
      Options$Mutation$ProductionOrderRegisterPageCall(
        variables: Variables$Mutation$ProductionOrderRegisterPageCall(
          pQuantity: _ReadOnlyRepository.str(record, 'quantity') ?? '0',
          pFromPattern: true, // 品目の工程パターンから作業指示も作る(パターンが無い品目は作業指示なし)
          pOrderDetailId: hasOd ? od : null,
          pUnrecognizedDetailId: hasUd ? ud : null,
          pDeadline: DateTime.tryParse(
            _ReadOnlyRepository.isoDate(record, 'deadline') ?? '',
          ),
          pRemarks: _ReadOnlyRepository.str(record, 'remarks'),
          pStaffId: au?.staffId,
        ),
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
    final id = result
        .parsedData
        ?.productionOrderRegister
        ?.transOperationsPlan
        ?.transResourcePlanId;
    if (id == null) throw StateError('生産指示の登録の応答に資材計画の ID が無い');
    return (await findById(id)) ?? EntityRecord(id: id, values: const {});
  }

  /// 論理削除(`remove = true`)。物理削除はしない。
  @override
  Future<void> remove(String id) async {
    final au = await updater();
    final result = await client.mutate$ResourcePlanPageRemove(
      Options$Mutation$ResourcePlanPageRemove(
        variables: Variables$Mutation$ResourcePlanPageRemove(
          transResourcePlanId: id,
          remove: true,
          updateUserId: au?.staffId,
          updateUserHistoryId: au?.staffHistoryId,
        ),
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
  }
}

class _OperationsPlanRepository extends _ReadOnlyRepository {
  _OperationsPlanRepository(
    super.definition,
    super.client,
    super.language, {
    super.auditUser,
  });

  EntityRecord _record(
    Query$OperationsPlanPageRead$allTransOperationsPlans$nodes n,
  ) => EntityRecord(
    id: n.transOperationsPlanId,
    parentId: n.transResourcePlanId,
    values: {
      ...entityUpdaterValue(n),
      // 定義に項目は無いが、他の実体から選ぶときの表示(番号)に使う
      'symbol': _ReadOnlyRepository.text(n.symbol),
      'deadline': _ReadOnlyRepository.date(n.deadline),
      'quantity': _ReadOnlyRepository.number(n.quantity),
      'remarks': _ReadOnlyRepository.text(n.remarks),
      'stop': _ReadOnlyRepository.flag(n.stop),
      'discontinue': _ReadOnlyRepository.flag(n.discontinue),
      // 作業指示書の版(作業指示の差し替え・入れ替えのたびに上がる)
      'revision': _ReadOnlyRepository.text(n.revision),
    },
  );

  Future<List<EntityRecord>> _read(
    int first,
    int offset,
    Map<String, dynamic> filter,
  ) async {
    final result = await client.query$OperationsPlanPageRead(
      Options$Query$OperationsPlanPageRead(
        variables: Variables$Query$OperationsPlanPageRead.fromJson({
          'first': first,
          'offset': offset,
          'languageCodeId': await language.id,
          if (filter.isNotEmpty) 'filter': filter,
        }),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
    return [
      for (final n
          in result.parsedData?.allTransOperationsPlans?.nodes ??
              const <
                Query$OperationsPlanPageRead$allTransOperationsPlans$nodes?
              >[])
        if (n != null) _record(n),
    ];
  }

  /// 親(資材計画)を指定しない一覧(参照の選択肢)。生産計画は、資材計画を指定しなくても読める。
  @override
  Future<List<EntityRecord>> find({
    required int take,
    int skip = 0,
    Expression? predicate,
    SortExpression? orders,
  }) => _read(take, skip, const {});

  @override
  Future<EntityRecord?> findById(String id) async {
    final rows = await _read(1, 0, {
      'transOperationsPlanId': {'equalTo': id},
    });
    return rows.isEmpty ? null : rows.first;
  }

  @override
  Future<List<EntityRecord>> findByParent(String? parentId) async =>
      parentId == null
      ? const []
      : _read(200, 0, {
          'transResourcePlanId': {'equalTo': parentId},
        });

  @override
  Future<EntityRecord> save(EntityRecord record) async {
    validate(record);
    final vars = <String, dynamic>{
      'quantity': _ReadOnlyRepository.str(record, 'quantity'),
      'deadline': _ReadOnlyRepository.isoDate(record, 'deadline'),
      'remarks': _ReadOnlyRepository.str(record, 'remarks'),
    };
    final au = await updater();
    if (au != null) {
      vars['updateUserId'] = au.staffId;
      vars['updateUserHistoryId'] = au.staffHistoryId;
    }
    String id;
    if (record.id.isEmpty) {
      final parentId = record.parentId;
      if (parentId == null) {
        throw const EntityValidationException({
          EntityValidationException.parentKey: EntityFieldError.required,
        });
      }
      final result = await client.mutate$OperationsPlanPageCreate(
        Options$Mutation$OperationsPlanPageCreate(
          variables: Variables$Mutation$OperationsPlanPageCreate.fromJson({
            ...vars,
            'transResourcePlanId': parentId,
          }),
        ),
      );
      final e = result.exception;
      if (e != null) throw e;
      id = result
          .parsedData!
          .createTransOperationsPlan!
          .transOperationsPlan!
          .transOperationsPlanId;
    } else {
      final result = await client.mutate$OperationsPlanPageEdit(
        Options$Mutation$OperationsPlanPageEdit(
          variables: Variables$Mutation$OperationsPlanPageEdit.fromJson({
            ...vars,
            'transOperationsPlanId': record.id,
          }),
        ),
      );
      final e = result.exception;
      if (e != null) throw e;
      id = record.id;
    }
    return (await findById(id)) ?? record;
  }

  /// 論理削除(`remove = true`)。物理削除はしない。
  @override
  Future<void> remove(String id) async {
    final au = await updater();
    final result = await client.mutate$OperationsPlanPageRemove(
      Options$Mutation$OperationsPlanPageRemove(
        variables: Variables$Mutation$OperationsPlanPageRemove(
          transOperationsPlanId: id,
          remove: true,
          updateUserId: au?.staffId,
          updateUserHistoryId: au?.staffHistoryId,
        ),
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
  }
}

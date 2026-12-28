part of 'production_plan_repositories.dart';

// 作業指示の取得元(production_plan_repositories.dart の一部)。

/// 作業指示(生産計画の下の作業・工程順)。生産指示の画面で、親の生産計画ごとに読み、工程順(`sequence`)をドラッグで変える。
/// 登録済みの作業指示の工程順・開始・完了・備考を保存できる(新規の登録・削除は、ここでは行わない)。
class _WorkPlanRepository extends _ReadOnlyRepository
    implements IWorkPlanOrdering {
  _WorkPlanRepository(
    super.definition,
    super.client,
    super.language, {
    super.auditUser,
  });

  EntityRecord _record(Query$WorkPlanPageRead$allTransWorkPlans$nodes n) =>
      EntityRecord(
        id: n.transWorkPlanId,
        parentId: n.transOperationsPlanId,
        values: {
          ...entityUpdaterValue(n),
          'mstr_task_id': _ReadOnlyRepository.text(n.mstrTaskId),
          'sequence': _ReadOnlyRepository.text(n.sequence),
          'start_at': _ReadOnlyRepository.date(n.startAt),
          'completion_at': _ReadOnlyRepository.date(n.completionAt),
          'remarks': _ReadOnlyRepository.text(n.remarks),
          // 有効な作業実績の件数(DB のビュー)。1 件以上は変更できない
          workPlanRecordCountKey: _ReadOnlyRepository.text(
            n.work_record_count?.enableCount,
          ),
          'skipwarn': n.skip?.skippedBefore == true
              ? _ReadOnlyRepository.text(n.skip?.skippedSymbols)
              : '',
        },
      );

  Future<List<EntityRecord>> _readByParent(String parentId) async {
    final result = await client.query$WorkPlanPageRead(
      Options$Query$WorkPlanPageRead(
        variables: Variables$Query$WorkPlanPageRead.fromJson({
          'first': 200,
          'languageCodeId': await language.id,
          'transOperationsPlanId': parentId,
        }),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
    return [
      for (final n
          in result.parsedData?.allTransWorkPlans?.nodes ??
              const <Query$WorkPlanPageRead$allTransWorkPlans$nodes?>[])
        if (n != null) _record(n),
    ];
  }

  /// 親(生産計画)が決まらない一覧は、親ごとに引く([findByParent])。
  @override
  Future<List<EntityRecord>> find({
    required int take,
    int skip = 0,
    Expression? predicate,
    SortExpression? orders,
  }) async => const [];

  @override
  Future<List<EntityRecord>> findByParent(String? parentId) async =>
      parentId == null ? const [] : _readByParent(parentId);

  @override
  Future<EntityRecord?> findById(String id) async {
    final result = await client.query(
      QueryOptions(
        document: gql(
          'query(\$id: UUID!) { transWorkPlanByTransWorkPlanId(transWorkPlanId: \$id) { transWorkPlanId transOperationsPlanId mstrTaskId sequence startAt completionAt remarks vWorkPlanWorkRecordCountByTransWorkPlanId { enableCount } vWorkPlanSkipByTransWorkPlanId { skippedBefore skippedSymbols } } }',
        ),
        variables: {'id': id},
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
    final n = result.data?['transWorkPlanByTransWorkPlanId'] as Map?;
    if (n == null) return null;
    return EntityRecord(
      id: id,
      parentId: n['transOperationsPlanId'] as String?,
      values: {
        'mstr_task_id': _ReadOnlyRepository.text(n['mstrTaskId']),
        'sequence': _ReadOnlyRepository.text(n['sequence']),
        'start_at': _ReadOnlyRepository.date(n['startAt']),
        'completion_at': _ReadOnlyRepository.date(n['completionAt']),
        'remarks': _ReadOnlyRepository.text(n['remarks']),
        workPlanRecordCountKey: _ReadOnlyRepository.text(
          (n['vWorkPlanWorkRecordCountByTransWorkPlanId']
              as Map?)?['enableCount'],
        ),
        'skipwarn':
            (n['vWorkPlanSkipByTransWorkPlanId'] as Map?)?['skippedBefore'] ==
                true
            ? _ReadOnlyRepository.text(
                (n['vWorkPlanSkipByTransWorkPlanId']
                    as Map?)?['skippedSymbols'],
              )
            : '',
      },
    );
  }

  /// 工程順・開始・完了・備考を更新する(登録済みの作業指示だけ。更新者は、ログイン中の担当者)。
  @override
  Future<EntityRecord> save(EntityRecord record) async {
    validate(record);
    if (record.id.isEmpty) {
      // 新規: DB の関数 work_plan_add(工程順の最後に足し、版を 1 つ上げる)。生産計画は親の ID
      final parent = record.parentId;
      if (parent == null || parent.isEmpty) {
        throw const WorkPlanOrderException(WorkPlanOrderError.notFound);
      }
      return add(
        parent,
        taskId: record.valueOf('mstr_task_id'),
        remarks: _ReadOnlyRepository.str(record, 'remarks'),
      );
    }
    final sequence = int.tryParse(record.valueOf('sequence').trim());
    final au = await updater();
    final result = await client.mutate(
      MutationOptions(
        document: gql(
          'mutation(\$id: UUID!, \$patch: TransWorkPlanPatch!) { updateTransWorkPlanByTransWorkPlanId(input: {transWorkPlanId: \$id, transWorkPlanPatch: \$patch}) { transWorkPlan { transWorkPlanId } } }',
        ),
        variables: {
          'id': record.id,
          'patch': {
            'sequence': sequence,
            'startAt': _ReadOnlyRepository.isoDate(record, 'start_at'),
            'completionAt': _ReadOnlyRepository.isoDate(
              record,
              'completion_at',
            ),
            'remarks': _ReadOnlyRepository.str(record, 'remarks'),
            if (au != null) 'updateUserId': au.staffId,
            if (au != null) 'updateUserHistoryId': au.staffHistoryId,
          },
        },
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
    return (await findById(record.id)) ?? record;
  }

  /// DB の関数のエラーを、画面が文字にする種類にする(errcode で判定する。OPR01 対象 / OPR02 並び・引数 / OPR03 今の状態では不可)。
  WorkPlanOrderException _orderError(OperationException e) {
    for (final g in e.graphqlErrors) {
      final code = (g.extensions?['exception'] as Map?)?['errcode'];
      if (code == 'OPR01')
        return const WorkPlanOrderException(WorkPlanOrderError.notFound);
      if (code == 'OPR02')
        return const WorkPlanOrderException(WorkPlanOrderError.invalid);
      if (code == 'OPR03')
        return const WorkPlanOrderException(WorkPlanOrderError.notAllowed);
    }
    return const WorkPlanOrderException(WorkPlanOrderError.failed);
  }

  /// 並べ替え(DB の関数 `work_plan_reorder`。1 トランザクション。作業実績がある作業指示は動かせない)。
  @override
  Future<void> reorder(
    String operationsPlanId,
    List<String> workPlanIds,
  ) async {
    final au = await updater();
    final result = await client.mutate$WorkPlanReorderPageCall(
      Options$Mutation$WorkPlanReorderPageCall(
        variables: Variables$Mutation$WorkPlanReorderPageCall(
          pOperationsPlanId: operationsPlanId,
          pWorkPlanIds: workPlanIds,
          pStaffId: au?.staffId,
        ),
      ),
    );
    final e = result.exception;
    if (e != null) throw _orderError(e);
  }

  /// 追加(DB の関数 `work_plan_add`。生産計画の工程順の最後に、新しい作業指示を足し、版を 1 つ上げる)。
  @override
  Future<EntityRecord> add(
    String operationsPlanId, {
    required String taskId,
    String? remarks,
  }) async {
    final au = await updater();
    final result = await client.mutate$WorkPlanAddPageCall(
      Options$Mutation$WorkPlanAddPageCall(
        variables: Variables$Mutation$WorkPlanAddPageCall(
          pOperationsPlanId: operationsPlanId,
          pTaskId: taskId,
          pRemarks: remarks,
          pStaffId: au?.staffId,
        ),
      ),
    );
    final e = result.exception;
    if (e != null) throw _orderError(e);
    final id = result.parsedData?.workPlanAdd?.transWorkPlan?.transWorkPlanId;
    if (id == null)
      throw const WorkPlanOrderException(WorkPlanOrderError.failed);
    return (await findById(id)) ?? EntityRecord(id: id, values: const {});
  }

  /// 差し替え(DB の関数 `work_plan_replace`。新しい行を同じ工程順の位置に足し、変更前の行を論理削除する)。
  @override
  Future<EntityRecord> replace(
    String workPlanId, {
    required String taskId,
    String? remarks,
  }) async {
    final au = await updater();
    final result = await client.mutate$WorkPlanReplacePageCall(
      Options$Mutation$WorkPlanReplacePageCall(
        variables: Variables$Mutation$WorkPlanReplacePageCall(
          pWorkPlanId: workPlanId,
          pTaskId: taskId,
          pRemarks: remarks,
          pStaffId: au?.staffId,
        ),
      ),
    );
    final e = result.exception;
    if (e != null) throw _orderError(e);
    final id =
        result.parsedData?.workPlanReplace?.transWorkPlan?.transWorkPlanId;
    if (id == null)
      throw const WorkPlanOrderException(WorkPlanOrderError.failed);
    return (await findById(id)) ?? EntityRecord(id: id, values: const {});
  }
}

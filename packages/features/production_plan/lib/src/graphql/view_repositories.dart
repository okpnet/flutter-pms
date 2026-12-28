part of 'production_plan_repositories.dart';

// 引当予約・未引当・MRP の結果など、DB のビューの取得元(production_plan_repositories.dart の一部)。

/// 引当予約(DB のビュー `v_inventory_request`)。引当元(購買引当・生産引当)・引当済みはビューの boolean の列。読み取り専用
/// (引当予約は MRP の確定(DB の関数 mrp_commit)が作る)。
class _InventoryReserveRepository extends _ViewRepository {
  _InventoryReserveRepository(
    super.definition,
    super.client,
    super.language, {
    super.auditUser,
  });

  @override
  Future<List<EntityRecord>> read(int first, int offset, {String? id}) async {
    final result = await client.query$InventoryReservePageRead(
      Options$Query$InventoryReservePageRead(
        variables: Variables$Query$InventoryReservePageRead(
          first: first,
          offset: offset == 0 ? null : offset,
          filter: id == null
              ? null
              : Input$VInventoryRequestFilter(
                  transInventoryRequestId: Input$UUIDFilter(equalTo: id),
                ),
        ),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
    return [
      for (final n
          in result.parsedData?.allVInventoryRequests?.nodes ??
              const <
                Query$InventoryReservePageRead$allVInventoryRequests$nodes?
              >[])
        if (n != null)
          EntityRecord(
            id: _ReadOnlyRepository.text(n.transInventoryRequestId),
            values: {
              'item': _ReadOnlyRepository.text(n.itemId),
              'visiter_symbol': _ReadOnlyRepository.text(n.visiterSymbol),
              'from_purchase': _ReadOnlyRepository.flag(n.fromPurchase),
              'from_production': _ReadOnlyRepository.flag(n.fromProduction),
              'purdetail': _ReadOnlyRepository.text(n.transPurchaseDetailId),
              'workplan': _ReadOnlyRepository.text(n.transWorkPlanId),
              'plan_date': _ReadOnlyRepository.date(n.registerPlanAt),
              'qty': _ReadOnlyRepository.number(n.quantity),
              'applied': _ReadOnlyRepository.flag(n.applied),
              'symbol': _ReadOnlyRepository.text(n.symbol),
              'remarks': _ReadOnlyRepository.text(n.remarks),
            },
          ),
    ];
  }
}

/// 未引当の生産計画(DB のビュー `v_operations_plan_unreserved`)。引当済み・未引当はビューの列で、画面で計算しない。読み取り専用。
class _PlanUnreservedRepository extends _ReadOnlyRepository {
  _PlanUnreservedRepository(
    super.definition,
    super.client,
    super.language, {
    super.auditUser,
  });

  Future<List<EntityRecord>> _read(
    int first,
    int offset,
    Map<String, dynamic> filter,
  ) async {
    final result = await client.query$OperationsPlanUnreservedPageRead(
      Options$Query$OperationsPlanUnreservedPageRead(
        variables: Variables$Query$OperationsPlanUnreservedPageRead.fromJson({
          'first': first,
          'offset': offset,
          if (filter.isNotEmpty) 'filter': filter,
        }),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
    return [
      for (final n
          in result.parsedData?.allVOperationsPlanUnreserveds?.nodes ??
              const <
                Query$OperationsPlanUnreservedPageRead$allVOperationsPlanUnreserveds$nodes?
              >[])
        if (n != null)
          EntityRecord(
            id: n.transOperationsPlanId,
            values: {
              'symbol': _ReadOnlyRepository.text(n.symbol),
              'mstr_item_id': _ReadOnlyRepository.text(n.mstrItemId),
              'quantity': _ReadOnlyRepository.number(n.quantity),
              'reserved': _ReadOnlyRepository.number(n.reserved),
              'unreserved': _ReadOnlyRepository.number(n.unreserved),
            },
          ),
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
      'transOperationsPlanId': {'equalTo': id},
    });
    return rows.isEmpty ? null : rows.first;
  }

  @override
  Future<List<EntityRecord>> findByParent(String? parentId) async => const [];
}

/// 要判断の提案(DB のビュー `v_mrp_suggestion` の、確定も破棄もしていない実行(`run_open`)の未判断(`undecided`))。
/// 対象・動きは boolean の列で、画面で判定しない。読み取り専用。
class _MrpPendingRepository extends _ReadOnlyRepository {
  _MrpPendingRepository(
    super.definition,
    super.client,
    super.language, {
    super.auditUser,
  });

  Future<List<EntityRecord>> _read(int first, int offset, {String? id}) async {
    final result = await client.query$MrpSuggestionPageRead(
      Options$Query$MrpSuggestionPageRead(
        variables: Variables$Query$MrpSuggestionPageRead(
          first: first,
          offset: offset == 0 ? null : offset,
          filter: Input$VMrpSuggestionFilter(
            runOpen: Input$BooleanFilter(equalTo: true),
            undecided: Input$BooleanFilter(equalTo: true),
            transMrpSuggestionId: id == null
                ? null
                : Input$UUIDFilter(equalTo: id),
          ),
          orderBy: [Enum$VMrpSuggestionsOrderBy.SEQ_ASC],
          languageCodeId: await language.id,
        ),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
    return [
      for (final n
          in result.parsedData?.allVMrpSuggestions?.nodes ??
              const <Query$MrpSuggestionPageRead$allVMrpSuggestions$nodes?>[])
        if (n != null)
          EntityRecord(
            id: n.transMrpSuggestionId,
            values: {
              'item': _ReadOnlyRepository.text(n.itemId),
              'is_purchase': _ReadOnlyRepository.flag(n.isPurchase),
              'is_production': _ReadOnlyRepository.flag(n.isProduction),
              'is_outsource': _ReadOnlyRepository.flag(n.isOutsource),
              'is_plan': _ReadOnlyRepository.flag(n.isPlan),
              'is_exception': _ReadOnlyRepository.flag(n.isException),
              'is_supply_request': _ReadOnlyRepository.flag(n.isSupplyRequest),
              'is_new': _ReadOnlyRepository.flag(n.isNew),
              'is_change': _ReadOnlyRepository.flag(n.isChange),
              'is_cancel': _ReadOnlyRepository.flag(n.isCancel),
              'is_option': _ReadOnlyRepository.flag(n.isOption),
              'quantity': _ReadOnlyRepository.number(n.quantity),
              'need_at': _ReadOnlyRepository.date(n.needAt),
              'release_at': _ReadOnlyRepository.date(n.releaseAt),
              'due_at': _ReadOnlyRepository.date(n.dueAt),
              'late': _ReadOnlyRepository.flag(n.late),
              'message': _ReadOnlyRepository.text(n.message),
              'symbol': _ReadOnlyRepository.text(n.symbol),
            },
          ),
    ];
  }

  @override
  Future<List<EntityRecord>> find({
    required int take,
    int skip = 0,
    Expression? predicate,
    SortExpression? orders,
  }) => _read(take, skip);

  @override
  Future<EntityRecord?> findById(String id) async {
    final rows = await _read(1, 0, id: id);
    return rows.isEmpty ? null : rows.first;
  }

  @override
  Future<List<EntityRecord>> findByParent(String? parentId) async => const [];
}

/// 読み取り専用の取得元の共通部(ID 指定の読み込みと、親なしの子の一覧を空にする)。
abstract class _ViewRepository extends _ReadOnlyRepository {
  _ViewRepository(
    super.definition,
    super.client,
    super.language, {
    super.auditUser,
  });

  Future<List<EntityRecord>> read(int first, int offset, {String? id});

  @override
  Future<List<EntityRecord>> find({
    required int take,
    int skip = 0,
    Expression? predicate,
    SortExpression? orders,
  }) => read(take, skip);

  @override
  Future<EntityRecord?> findById(String id) async {
    final rows = await read(1, 0, id: id);
    return rows.isEmpty ? null : rows.first;
  }

  @override
  Future<List<EntityRecord>> findByParent(String? parentId) async => const [];
}

/// 発注予定(DB のビュー `v_mrp_purchase_plan`)。最新の MRP の実行の分だけを出す。読み取り専用。
class _MrpPurchasePlanRepository extends _ViewRepository {
  _MrpPurchasePlanRepository(
    super.definition,
    super.client,
    super.language, {
    super.auditUser,
  });

  Future<String?> _latestRunId() async {
    final r = await client.query$MrpRunPageRead(
      Options$Query$MrpRunPageRead(
        variables: Variables$Query$MrpRunPageRead(
          first: 1,
          orderBy: [Enum$VMrpRunsOrderBy.RUN_AT_DESC],
        ),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = r.exception;
    if (e != null) throw e;
    final nodes = r.parsedData?.allVMrpRuns?.nodes;
    if (nodes == null || nodes.isEmpty) return null;
    return nodes.first?.transMrpRunId;
  }

  @override
  Future<List<EntityRecord>> read(int first, int offset, {String? id}) async {
    final runId = await _latestRunId();
    if (runId == null) return const [];
    final result = await client.query$MrpPurchasePlanPageRead(
      Options$Query$MrpPurchasePlanPageRead(
        variables: Variables$Query$MrpPurchasePlanPageRead(
          first: first,
          offset: offset == 0 ? null : offset,
          filter: Input$VMrpPurchasePlanFilter(
            transMrpRunId: Input$UUIDFilter(equalTo: runId),
            planKey: id == null ? null : Input$StringFilter(equalTo: id),
          ),
          languageCodeId: await language.id,
        ),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
    return [
      for (final n
          in result.parsedData?.allVMrpPurchasePlans?.nodes ??
              const <
                Query$MrpPurchasePlanPageRead$allVMrpPurchasePlans$nodes?
              >[])
        if (n != null)
          EntityRecord(
            id: _ReadOnlyRepository.text(n.planKey),
            values: {
              'kind': _ReadOnlyRepository.text(n.kind),
              'supplier': _ReadOnlyRepository.text(n.stakeholderId),
              'release_date': _ReadOnlyRepository.date(n.releaseDate),
              'due_date': _ReadOnlyRepository.date(n.dueDate),
              'line_count': _ReadOnlyRepository.number(n.lineCount),
              'amount': _ReadOnlyRepository.number(n.amount),
              'late_count': _ReadOnlyRepository.number(n.lateCount),
              'pending_count': _ReadOnlyRepository.number(n.pendingCount),
            },
          ),
    ];
  }
}

/// マスタ不備(DB のビュー `v_mrp_master_issue`)。文・重大度は DB が持つ(画面で組み立てない)。読み取り専用。
class _MrpMasterIssueRepository extends _ViewRepository {
  _MrpMasterIssueRepository(
    super.definition,
    super.client,
    super.language, {
    super.auditUser,
  });

  @override
  Future<List<EntityRecord>> read(int first, int offset, {String? id}) async {
    final result = await client.query$MrpMasterIssuePageRead(
      Options$Query$MrpMasterIssuePageRead(
        variables: Variables$Query$MrpMasterIssuePageRead(
          first: first,
          offset: offset == 0 ? null : offset,
          filter: id == null
              ? null
              : Input$VMrpMasterIssueFilter(
                  issueKey: Input$StringFilter(equalTo: id),
                ),
          languageCodeId: await language.id,
        ),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
    return [
      for (final n
          in result.parsedData?.allVMrpMasterIssues?.nodes ??
              const <Query$MrpMasterIssuePageRead$allVMrpMasterIssues$nodes?>[])
        if (n != null)
          EntityRecord(
            id: _ReadOnlyRepository.text(n.issueKey),
            values: {
              'item': _ReadOnlyRepository.text(n.itemId),
              'issue_code': _ReadOnlyRepository.text(n.issueCode),
              'severity': _ReadOnlyRepository.number(n.severity),
              'message': _ReadOnlyRepository.text(n.message),
              'ref_table': _ReadOnlyRepository.text(n.refTable),
            },
          ),
    ];
  }
}

/// 資材計画の充足状況(DB のビュー `v_resource_plan_coverage`)。不足はビューの列。読み取り専用。
class _ResourcePlanCoverageRepository extends _ViewRepository {
  _ResourcePlanCoverageRepository(
    super.definition,
    super.client,
    super.language, {
    super.auditUser,
  });

  @override
  Future<List<EntityRecord>> read(int first, int offset, {String? id}) async {
    final result = await client.query$ResourcePlanCoveragePageRead(
      Options$Query$ResourcePlanCoveragePageRead(
        variables: Variables$Query$ResourcePlanCoveragePageRead(
          first: first,
          offset: offset == 0 ? null : offset,
          filter: id == null
              ? null
              : Input$VResourcePlanCoverageFilter(
                  transResourcePlanId: Input$UUIDFilter(equalTo: id),
                ),
          languageCodeId: await language.id,
        ),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
    return [
      for (final n
          in result.parsedData?.allVResourcePlanCoverages?.nodes ??
              const <
                Query$ResourcePlanCoveragePageRead$allVResourcePlanCoverages$nodes?
              >[])
        if (n != null)
          EntityRecord(
            id: _ReadOnlyRepository.text(n.transResourcePlanId),
            values: {
              'item': _ReadOnlyRepository.text(n.itemId),
              'plan_kind': _ReadOnlyRepository.text(n.planKind),
              'deadline': _ReadOnlyRepository.date(n.deadline),
              'quantity': _ReadOnlyRepository.number(n.quantity),
              'reserved_stock': _ReadOnlyRepository.number(n.reservedStock),
              'reserved_purchase': _ReadOnlyRepository.number(
                n.reservedPurchase,
              ),
              'reserved_production': _ReadOnlyRepository.number(
                n.reservedProduction,
              ),
              'shortage': _ReadOnlyRepository.number(n.shortage),
            },
          ),
    ];
  }
}

/// 生産引当予約(`trans_product_rez`)の照会。親の指定なしで読む。読み取り専用。
class _ProductRezRepository extends _ViewRepository {
  _ProductRezRepository(
    super.definition,
    super.client,
    super.language, {
    super.auditUser,
  });

  @override
  Future<List<EntityRecord>> read(int first, int offset, {String? id}) async {
    final result = await client.query$ProductRezLedgerPageRead(
      Options$Query$ProductRezLedgerPageRead(
        variables: Variables$Query$ProductRezLedgerPageRead(
          first: first,
          offset: offset == 0 ? null : offset,
          filter: id == null
              ? null
              : Input$TransProductRezFilter(
                  transProductRezId: Input$UUIDFilter(equalTo: id),
                ),
        ),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
    return [
      for (final n
          in result.parsedData?.allTransProductRezs?.nodes ??
              const <
                Query$ProductRezLedgerPageRead$allTransProductRezs$nodes?
              >[])
        if (n != null)
          EntityRecord(
            id: _ReadOnlyRepository.text(n.transProductRezId),
            values: {
              'trans_work_plan_id': _ReadOnlyRepository.text(n.transWorkPlanId),
              'remarks': _ReadOnlyRepository.text(n.remarks),
            },
          ),
    ];
  }
}

/// 購買引当予約(`trans_purchase_rez`)の照会。親の指定なしで読む。読み取り専用。
class _PurchaseRezRepository extends _ViewRepository {
  _PurchaseRezRepository(
    super.definition,
    super.client,
    super.language, {
    super.auditUser,
  });

  @override
  Future<List<EntityRecord>> read(int first, int offset, {String? id}) async {
    final result = await client.query$PurchaseRezLedgerPageRead(
      Options$Query$PurchaseRezLedgerPageRead(
        variables: Variables$Query$PurchaseRezLedgerPageRead(
          first: first,
          offset: offset == 0 ? null : offset,
          filter: id == null
              ? null
              : Input$TransPurchaseRezFilter(
                  transPurchaseRezId: Input$UUIDFilter(equalTo: id),
                ),
        ),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
    return [
      for (final n
          in result.parsedData?.allTransPurchaseRezs?.nodes ??
              const <
                Query$PurchaseRezLedgerPageRead$allTransPurchaseRezs$nodes?
              >[])
        if (n != null)
          EntityRecord(
            id: _ReadOnlyRepository.text(n.transPurchaseRezId),
            values: {
              'trans_purchase_detail_id': _ReadOnlyRepository.text(
                n.transPurchaseDetailId,
              ),
              'remarks': _ReadOnlyRepository.text(n.remarks),
            },
          ),
    ];
  }
}

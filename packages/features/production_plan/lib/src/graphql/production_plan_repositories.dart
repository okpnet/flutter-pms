import 'package:data_strategist/lib.dart';
import 'package:entity_screens/entity_screens.dart';
import 'package:graphql/client.dart';
import 'package:pms_graphql/pms_graphql.dart' show AuditUser, AuditUserSource;
import 'package:production_plan_model/production_plan_model.dart';

import '../entities/production_plan_definitions.dart';
import '../production_order/work_plan_ordering.dart';

/// 生産計画の実体の取得元(GraphQL 版)。アプリが [GraphQLClient] を渡して組み立て、
/// `entityRepositoryOverridesProvider` に渡すと、サンプル(メモリ上)の代わりに使われる。
///
/// 対象は、DB に対応する実体(資材計画・生産計画)。生産計画は、停止・打ち切りを読み取り専用の項目で持つ
/// (停止・打ち切りの計画は、MRP が凍結し、工程の負荷に積まれない)。
///
/// 資材計画・生産計画は登録・更新・削除(論理削除)ができる。品目の履歴ID+IDは、画面の ID から最新の履歴ID を引いて送る。担当者(更新者)は送らない。
/// 停止・打ち切りは読み取り専用で、変えない。
/// 停止・打ち切りの操作は、DB の関数(\`operations_plan_set_stop\`・\`operations_plan_discontinue\`)で行い、画面は別に作る。
/// 生成された型は、この中だけで使い、外へ出さない。抽出条件・並び順は無視する(サンプルと同じ)。
///
/// パターン: Adapter(生成された読み込みの結果と、画面の [EntityRecord] を変換する)
List<IEntityRepository> productionPlanRepositories(
  GraphQLClient client, {
  AuditUserSource? auditUser,
}) {
  final language = _LanguageCode(client);
  return [
    _ResourcePlanRepository(
      _resourcePlanDefinition,
      client,
      language,
      auditUser: auditUser,
    ),
    _OperationsPlanRepository(
      _operationsPlanDefinition,
      client,
      language,
      auditUser: auditUser,
    ),
    _WorkPlanRepository(
      _workPlanDefinition,
      client,
      language,
      auditUser: auditUser,
    ),
    _MrpPendingRepository(
      productionPlanDefinitions.firstWhere((d) => d.key == 'mrppending'),
      client,
      language,
      auditUser: auditUser,
    ),
    _MrpPurchasePlanRepository(
      productionPlanDefinitions.firstWhere((d) => d.key == 'mrppurchase'),
      client,
      language,
      auditUser: auditUser,
    ),
    _MrpMasterIssueRepository(
      productionPlanDefinitions.firstWhere((d) => d.key == 'mrpissue'),
      client,
      language,
      auditUser: auditUser,
    ),
    _ResourcePlanCoverageRepository(
      productionPlanDefinitions.firstWhere((d) => d.key == 'mrpcoverage'),
      client,
      language,
      auditUser: auditUser,
    ),
    _ProductRezRepository(
      _viewOnlyDefinition('prodrez'),
      client,
      language,
      auditUser: auditUser,
    ),
    _PurchaseRezRepository(
      _viewOnlyDefinition('purrez'),
      client,
      language,
      auditUser: auditUser,
    ),
    _InventoryReserveRepository(
      productionPlanDefinitions.firstWhere((d) => d.key == 'stockrez'),
      client,
      language,
      auditUser: auditUser,
    ),
    _PlanUnreservedRepository(
      productionPlanDefinitions.firstWhere((d) => d.key == 'planunreserved'),
      client,
      language,
      auditUser: auditUser,
    ),
  ];
}

EntityDefinition _definition(String key) =>
    productionPlanDefinitions.firstWhere((d) => d.key == key);

/// 書き込める定義。取得元が値を返す項目のうち、[readOnlyKeys] だけを読み取り専用にし、ほかは生成された定義のまま編集できる。
EntityDefinition _writableDefinition(
  String key,
  Set<String> supplied,
  Set<String> readOnlyKeys,
  [List<FieldDefinition> extraFields = const []]
) {
  final d = _definition(key);
  return EntityDefinition(
    key: d.key,
    owner: d.owner,
    // 行の操作を落とすと、操作(停止・再開・打ち切りなど)が出ない。
    // 手動の予約(reserve)は出さない: 引当予約は MRP の確定が作る(DB に手動で作る関数が無い)
    rowActions: [
      for (final a in d.rowActions)
        if (a.key != 'reserve') a,
    ],
    fields: [
      for (final f in d.fields)
        if (supplied.contains(f.key))
          readOnlyKeys.contains(f.key) ? _readOnly(f) : f,
      ...extraFields,
    ],
  );
}

/// 資材計画: 取得元が値を返す項目。
final EntityDefinition _resourcePlanDefinition =
    _writableDefinition('resplan', {
      'trans_order_detail_id',
      'trans_unrecognized_detail_id',
      'item_id',
      'parent_trans_operations_plan_id',
      'register_at',
      'quantity',
      'inventory_resavation',
      'deadline',
      'remarks',
    }, const {});

/// 生産計画: 取得元が値を返す項目。停止・打ち切りは読み取り専用(操作は DB の関数)。
final EntityDefinition _operationsPlanDefinition = _writableDefinition(
  'opsplan',
  {'deadline', 'quantity', 'stop', 'discontinue', 'remarks'},
  const {'stop', 'discontinue'},
);

/// 作業指示: 取得元が値を返す項目。作業・購買明細・間隔は読み取り専用(登録済みの作業指示の工程順・開始・完了・備考を保存できる)。
final EntityDefinition _workPlanDefinition = _writableDefinition(
  'workplan',
  {'mstr_task_id', 'sequence', 'start_at', 'completion_at', 'remarks'},
  const {'mstr_task_id'},
  [
    // スキップの警告(前の工程に実績が無い。値は DB のビュー v_work_plan_skip の symbol。空 = 警告なし)
    const FieldDefinition(key: 'skipwarn', kind: FieldKind.text, required: false, readOnly: true),
  ],
);

/// 読み取り専用の定義(新規・保存・削除を出さない)。生産引当予約・購買引当予約は、MRP の確定が作る(DB の関数 mrp_commit)ため、画面からは書かない。
EntityDefinition _viewOnlyDefinition(String key) {
  final d = _definition(key);
  return EntityDefinition(
    key: d.key,
    owner: d.owner,
    rowActions: d.rowActions,
    viewOnly: true,
    fields: [for (final f in d.fields) _readOnly(f)],
  );
}

FieldDefinition _readOnly(FieldDefinition f) => FieldDefinition(
  key: f.key,
  kind: f.kind,
  required: false,
  readOnly: true,
  options: f.options,
  reference: f.reference,
);

/// 検証用 DB の言語コード `ja` の ID(読み込みの必須の条件)。最初の1回だけ引く。
class _LanguageCode {
  _LanguageCode(this._client);

  final GraphQLClient _client;
  Future<String>? _id;

  Future<String> get id => _id ??= _load();

  Future<String> _load() async {
    final result = await _client.query(
      QueryOptions(
        document: gql(
          'query { allSharedLanguageCodes(first: 20, filter: {remove: {equalTo: false}}) { nodes { sharedLanguageCodeId code } } }',
        ),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
    final nodes =
        (result.data?['allSharedLanguageCodes'] as Map?)?['nodes'] as List? ??
        const [];
    for (final n in nodes.whereType<Map>()) {
      if ('${n['code']}'.toLowerCase() == 'ja') {
        return n['sharedLanguageCodeId'] as String;
      }
    }
    throw StateError('言語コード ja が見つかりません');
  }
}

abstract class _ReadOnlyRepository implements IEntityRepository {
  _ReadOnlyRepository(
    this.definition,
    this.client,
    this.language, {
    this.auditUser,
  });

  /// 品目の最新の履歴ID(`revision` が最大の行)。品目の ID から引く。
  Future<String> itemHistoryId(String masterId) async {
    final result = await client.query(
      QueryOptions(
        document: gql(
          'query(\$id: UUID!) { allHistoryMstrItems(first: 1, condition: {mstrItemId: \$id}, orderBy: REVISION_DESC) { nodes { historyId } } }',
        ),
        variables: {'id': masterId},
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
    final nodes =
        (result.data?['allHistoryMstrItems'] as Map?)?['nodes'] as List? ??
        const [];
    if (nodes.isEmpty) throw StateError('履歴が見つかりません: $masterId');
    return (nodes.first as Map)['historyId'] as String;
  }

  /// 画面の値(文字)を、送る値にする。空は null。
  static String? str(EntityRecord r, String key) {
    final v = r.valueOf(key).trim();
    return v.isEmpty ? null : v;
  }

  /// 日付(年-月-日)を、送る日時(ISO 8601)にする。
  static String? isoDate(EntityRecord r, String key) {
    final v = str(r, key);
    if (v == null) return null;
    return DateTime.tryParse(v)?.toIso8601String();
  }

  /// 必須の項目が空・数値・日付が不正なときは [EntityValidationException]。
  void validate(EntityRecord r) {
    final errors = <String, EntityFieldError>{};
    for (final f in definition.fields) {
      if (f.readOnly) continue;
      final v = r.valueOf(f.key).trim();
      if (v.isEmpty) {
        if (f.required) errors[f.key] = EntityFieldError.required;
        continue;
      }
      if (f.kind == FieldKind.number && num.tryParse(v) == null) {
        errors[f.key] = EntityFieldError.invalidNumber;
      }
      if (f.kind == FieldKind.date && DateTime.tryParse(v) == null) {
        errors[f.key] = EntityFieldError.invalidDate;
      }
    }
    if (errors.isNotEmpty) throw EntityValidationException(errors);
  }

  @override
  final EntityDefinition definition;
  final GraphQLClient client;
  final _LanguageCode language;

  /// 更新者(ログイン中の担当者)を返す関数。無いとき・ログインしていないときは、更新者を送らない。
  final AuditUserSource? auditUser;

  /// 書き込みのたびに、更新者を引く(ログインしていなければ null)。
  Future<AuditUser?> updater() async => auditUser == null ? null : auditUser!();

  @override
  Future<EntityRecord> save(EntityRecord record) =>
      throw UnsupportedError('${definition.key}: 読み取り専用です');

  @override
  Future<void> remove(String id) =>
      throw UnsupportedError('${definition.key}: 読み取り専用です');

  static String text(Object? v) => v == null ? '' : '$v';

  /// 日付(ISO 8601)を、画面の日付の形(年-月-日)にする。
  static String date(Object? v) {
    final s = text(v);
    return s.length >= 10 ? s.substring(0, 10) : s;
  }

  /// DB の numeric(文字列)を、画面の数値の形にする(小数の 0 は省く)。
  static String number(Object? v) {
    final s = text(v);
    if (s.isEmpty) return '';
    final n = num.tryParse(s);
    if (n == null) return s;
    return n == n.roundToDouble() ? '${n.round()}' : '$n';
  }

  static String flag(bool? v) => v == true ? flagOn : '';
}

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
          'skipwarn': n.skip?.skippedBefore == true ? _ReadOnlyRepository.text(n.skip?.skippedSymbols) : '',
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
        'skipwarn': (n['vWorkPlanSkipByTransWorkPlanId'] as Map?)?['skippedBefore'] == true
            ? _ReadOnlyRepository.text((n['vWorkPlanSkipByTransWorkPlanId'] as Map?)?['skippedSymbols'])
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
              const <Query$InventoryReservePageRead$allVInventoryRequests$nodes?>[])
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

  Future<List<EntityRecord>> _read(
    int first,
    int offset, {
    String? id,
  }) async {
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
              'is_supply_request': _ReadOnlyRepository.flag(
                n.isSupplyRequest,
              ),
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
              const <Query$MrpPurchasePlanPageRead$allVMrpPurchasePlans$nodes?>[])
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
              const <Query$ResourcePlanCoveragePageRead$allVResourcePlanCoverages$nodes?>[])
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
              const <Query$ProductRezLedgerPageRead$allTransProductRezs$nodes?>[])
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
              const <Query$PurchaseRezLedgerPageRead$allTransPurchaseRezs$nodes?>[])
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

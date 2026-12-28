import 'package:data_strategist/lib.dart';
import 'package:entity_screens/entity_screens.dart';
import 'package:graphql/client.dart';
import 'package:pms_graphql/pms_graphql.dart' show AuditUser, AuditUserSource;
import 'package:production_plan_model/production_plan_model.dart';

import '../entities/production_plan_definitions.dart';
import '../production_order/work_plan_ordering.dart';

part 'resource_plan_repositories.dart';
part 'work_plan_repository.dart';
part 'view_repositories.dart';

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
  Set<String> readOnlyKeys, [
  List<FieldDefinition> extraFields = const [],
]) {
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
    const FieldDefinition(
      key: 'skipwarn',
      kind: FieldKind.text,
      required: false,
      readOnly: true,
    ),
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

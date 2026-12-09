import 'package:entity_screens/entity_screens.dart';

/// 作業指示の並べ替え・差し替えの失敗の種類(画面が、表示のときに文字へ変える)。
enum WorkPlanOrderError {
  /// 対象(生産計画・作業指示・作業)が無い(OPR01)
  notFound,

  /// 並び・引数が合わない(OPR02。作業指示が、別の画面で変わった)
  invalid,

  /// 今の状態では変えられない(OPR03。作業実績がある・外注発注済み・打ち切り済み)
  notAllowed,

  /// そのほか
  failed,
}

class WorkPlanOrderException implements Exception {
  const WorkPlanOrderException(this.error);

  final WorkPlanOrderError error;

  @override
  String toString() => 'WorkPlanOrderException($error)';
}

/// 作業指示の並べ替え・差し替え(DB の関数 `work_plan_reorder`・`work_plan_replace`。1 回の呼び出し = 1 トランザクション)。
/// 作業指示の取得元([IEntityRepository])が実装していれば、生産指示の画面が使う。
///
/// 作業実績がある作業指示は、動かせない・差し替えられない(DB が止める。画面も、行の値 `record_count` で先に止める)。
abstract interface class IWorkPlanOrdering {
  /// 生産計画 [operationsPlanId] の作業指示を、[workPlanIds] の並びにする(過不足なく)。
  Future<void> reorder(String operationsPlanId, List<String> workPlanIds);

  /// 生産計画 [operationsPlanId] の工程順の最後に、作業 [taskId] の新しい作業指示を足す(版が 1 つ上がる)。新しい作業指示を返す。
  Future<EntityRecord> add(String operationsPlanId, {required String taskId, String? remarks});

  /// 作業指示 [workPlanId] を、作業 [taskId] の新しい作業指示に差し替える(変更前の行は論理削除で残る)。新しい作業指示を返す。
  Future<EntityRecord> replace(String workPlanId, {required String taskId, String? remarks});
}

/// 作業指示の値のキー: 有効な作業実績の件数(DB のビュー `v_work_plan_work_record_count` の `enable_count`)。1 件以上は変更できない。
const String workPlanRecordCountKey = 'record_count';

/// 作業実績があって、変更できない作業指示か(件数は DB のビューの値。画面で数えない)。
bool workPlanIsLocked(EntityRecord r) => (int.tryParse(r.valueOf(workPlanRecordCountKey)) ?? 0) > 0;

/// 作業指示のサンプル(メモリ上)の取得元。並べ替え・差し替えも、DB の関数と同じ規則で行う(作業実績がある行は動かさない)。
///
/// パターン: Strategy(取得元の実装の差し替え。GraphQL 版は `productionPlanRepositories`)
class InMemoryWorkPlanRepository extends InMemoryEntityRepository implements IWorkPlanOrdering {
  InMemoryWorkPlanRepository(super.definition, [super.seed, Set<String> withRecords = const {}]) : _withRecords = {...withRecords};

  /// 作業実績がある作業指示の ID。
  final Set<String> _withRecords;

  EntityRecord _mark(EntityRecord r) => _withRecords.contains(r.id) ? r.copyWith(values: {...r.values, workPlanRecordCountKey: '1'}) : r;

  @override
  Future<EntityRecord?> findById(String id) async {
    final r = await super.findById(id);
    return r == null ? null : _mark(r);
  }

  @override
  Future<List<EntityRecord>> findByParent(String? parentId) async => [for (final r in await super.findByParent(parentId)) _mark(r)];

  static int _order(EntityRecord r) => int.tryParse(r.valueOf('sequence')) ?? 1 << 30;

  @override
  Future<void> reorder(String operationsPlanId, List<String> workPlanIds) async {
    final current = [...await findByParent(operationsPlanId)]..sort((a, b) => _order(a).compareTo(_order(b)));
    final ids = [for (final r in current) r.id];
    if (workPlanIds.length != ids.length || workPlanIds.toSet().length != ids.length || !ids.toSet().containsAll(workPlanIds)) {
      throw const WorkPlanOrderException(WorkPlanOrderError.invalid);
    }
    for (final r in current) {
      if (workPlanIsLocked(r) && ids.indexOf(r.id) != workPlanIds.indexOf(r.id)) {
        throw const WorkPlanOrderException(WorkPlanOrderError.notAllowed);
      }
    }
    for (var i = 0; i < workPlanIds.length; i++) {
      final r = current.firstWhere((e) => e.id == workPlanIds[i]);
      if (r.valueOf('sequence') != '${i + 1}') {
        await save(r.copyWith(values: {...r.values, 'sequence': '${i + 1}'}));
      }
    }
  }

  @override
  Future<EntityRecord> add(String operationsPlanId, {required String taskId, String? remarks}) async {
    final last = [for (final r in await findByParent(operationsPlanId)) _order(r)].fold<int>(0, (m, v) => v > m && v < (1 << 30) ? v : m);
    return save(
      EntityRecord(id: '', parentId: operationsPlanId, values: {'mstr_task_id': taskId, 'sequence': '${last + 1}', 'remarks': ?remarks}),
    );
  }

  @override
  Future<EntityRecord> replace(String workPlanId, {required String taskId, String? remarks}) async {
    final old = await findById(workPlanId);
    if (old == null) throw const WorkPlanOrderException(WorkPlanOrderError.notFound);
    if (workPlanIsLocked(old)) throw const WorkPlanOrderException(WorkPlanOrderError.notAllowed);
    // 新しい行(新しい ID)を同じ工程順の位置に足し、変更前の行は取り除く(DB は論理削除で残す)
    final saved = await save(
      EntityRecord(id: '', parentId: old.parentId, values: {...old.values, 'mstr_task_id': taskId, 'remarks': ?remarks}),
    );
    await remove(old.id);
    return saved;
  }
}

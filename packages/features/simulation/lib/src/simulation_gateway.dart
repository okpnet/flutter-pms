import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:graphql/client.dart';
import 'package:simulation_model/simulation_model.dart';

/// 条件の取得元と MRP の事前検証の窓口。画面は、この型だけを知る。
abstract interface class ISimulationGateway {
  /// `simulation_snapshot`(DB の関数)の戻り。[horizonDays] は期間(日)。
  Future<Map<String, Object?>> snapshot({required int horizonDays});

  /// `sim_mrp_preview`(DB の関数)の戻り。運用の表は何も変わらない(巻き戻す)。
  /// [candidates] は、顧客(`stakeholder_id`)・品目(`item_id`)・数量・納期(`deadline`)を持つ。
  Future<Map<String, Object?>> mrpPreview({required List<Map<String, Object?>> candidates});
}

/// 取得元の差し込み口。アプリが上書きする(既定は未設定で、使うと例外)。
final simulationGatewayProvider = Provider<ISimulationGateway>(
  (ref) => throw StateError('simulationGatewayProvider が設定されていません'),
);

/// GraphQL 版(`simulation_model`)。MRP の事前検証は待ち時間が長くなるため、時間の上限を長くする。
///
/// パターン: Adapter(生成されたモデルと、画面の [ISimulationGateway] を変換する)
class GraphqlSimulationGateway implements ISimulationGateway {
  GraphqlSimulationGateway(this.client);

  final GraphQLClient client;

  @override
  Future<Map<String, Object?>> snapshot({required int horizonDays}) async {
    final result = await client.query(
      QueryOptions(
        document: documentNodeQuerySimulationSnapshotPageCall,
        variables: Variables$Query$SimulationSnapshotPageCall(pHorizonDays: horizonDays).toJson(),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
    final data = Query$SimulationSnapshotPageCall.fromJson(Map<String, dynamic>.from(result.data!));
    final s = data.simulationSnapshot;
    if (s is! Map) throw StateError('条件を読み込めませんでした');
    return Map<String, Object?>.from(s);
  }

  @override
  Future<Map<String, Object?>> mrpPreview({required List<Map<String, Object?>> candidates}) async {
    final result = await client.mutate(
      MutationOptions(
        document: documentNodeMutationSimMrpPreviewPageCall,
        variables: Variables$Mutation$SimMrpPreviewPageCall(pCandidates: candidates).toJson(),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
    final data = Mutation$SimMrpPreviewPageCall.fromJson(Map<String, dynamic>.from(result.data!));
    final j = data.simMrpPreview?.json;
    if (j is! Map) throw StateError('MRP の事前検証の結果を読み込めませんでした');
    return Map<String, Object?>.from(j);
  }
}

/// メモリ上の見本(サーバーに接続しない確認用)。
class SampleSimulationGateway implements ISimulationGateway {
  SampleSimulationGateway(this.snapshotJson, {this.preview});

  final Map<String, Object?> snapshotJson;
  final Map<String, Object?>? preview;

  @override
  Future<Map<String, Object?>> snapshot({required int horizonDays}) async => snapshotJson;

  @override
  Future<Map<String, Object?>> mrpPreview({required List<Map<String, Object?>> candidates}) async =>
      preview ??
      {
        'run': <String, Object?>{},
        'suggestion': [],
        'pegging': [],
        'load': [],
        'candidate_detail': List.filled(candidates.length, null),
        'rolled_back': true,
      };
}

/// 画面の確認用の見本の条件(今日から始まる。設備 2 台・品目 3 つ・受注 4 件。サーバーに接続しない)。
Map<String, Object?> demoSimulationSnapshot({DateTime? today, int horizonDays = 365}) {
  final t = today ?? DateTime.now();
  final day0 = DateTime.utc(t.year, t.month, t.day);
  String ymd(DateTime d) => d.toIso8601String().substring(0, 10);
  final days = <Map<String, Object?>>[];
  for (final eq in ['demo-eq-1', 'demo-eq-2']) {
    for (var i = 0; i <= horizonDays; i++) {
      final d = day0.add(Duration(days: i));
      final off = d.weekday >= 6;
      days.add({
        'equipment_id': eq,
        'work_date': ymd(d),
        'start_time': '08:00:00',
        'work_hours': off ? 0 : 8,
        'holiday': off,
      });
    }
  }
  Map<String, Object?> route(String item, String code, int seq, String task, double hours, List<String> eqs) => {
        'item_id': item,
        'item_code': code,
        'sequence': seq,
        'task_id': task,
        'standard_hours': hours,
        'equipment_ids': eqs,
        'outsourceable': false,
        'fully_outsourced': false,
      };
  Map<String, Object?> order(int n, String item, double q, int dueDays) => {
        'trans_order_detail_id': 'demo-order-$n',
        'symbol': 'DEMO-$n',
        'item_id': item,
        'customer_id': 'demo-customer-0001',
        'open_quantity': q,
        'stop': false,
        'due_at': '${ymd(day0.add(Duration(days: dueDays)))}T00:00:00',
      };
  return {
    'generated_at': '${ymd(day0)}T07:00:00',
    'horizon_days': horizonDays,
    'settings': <String, Object?>{},
    'candidate': [],
    'equipment': [
      {'equipment_id': 'demo-eq-1', 'equipment_code': 'DEMO-EQ1'},
      {'equipment_id': 'demo-eq-2', 'equipment_code': 'DEMO-EQ2'},
    ],
    'equipment_day': days,
    'item_route': [
      route('demo-a', 'DEMO-A', 1, 'cut', 6, ['demo-eq-1']),
      route('demo-a', 'DEMO-A', 2, 'assemble', 10, ['demo-eq-2']),
      route('demo-b', 'DEMO-B', 1, 'cut', 12, ['demo-eq-1', 'demo-eq-2']),
      route('demo-c', 'DEMO-C', 1, 'assemble', 20, ['demo-eq-2']),
    ],
    'item_bom': [
      {'parent_item_id': 'demo-c', 'child_item_id': 'demo-b', 'quantity': 1},
    ],
    'item_supplier': [],
    'open_order': [
      order(1, 'demo-a', 1, 5),
      order(2, 'demo-b', 1, 8),
      order(3, 'demo-c', 1, 10),
      order(4, 'demo-a', 3, 14),
    ],
    'plan': [],
    'wip': [],
    'supply': [],
    'calibration': {'task': [], 'supplier': [], 'arrival': [], 'cancel': [], 'equipment': []},
  };
}

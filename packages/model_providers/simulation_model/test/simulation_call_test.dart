// シミュレーションの DB 関数の通信テスト(検証用サーバー)。運用のデータは変わらない
// (条件の取り出しは読み取り専用。MRP の事前検証は巻き戻す。失敗する呼び出しは何も書かない)。
// 関数の配線(引数・戻り値の型・JSON)と、エラーコード(errcode)を確かめる。
// 一般ユーザーの資格情報を渡して実行する(packages/infra/data_test_harness/CLAUDE.md)。
import 'package:data_test_harness/data_test_harness.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graphql/client.dart';
import 'package:pms_graphql/pms_graphql.dart';
import 'package:simulation_model/simulation_model.dart';

const _zeroId = '00000000-0000-0000-0000-000000000000';

/// 失敗していて、エラーの文(DB の関数の RAISE の文)に [snippet] を含むこと。
/// errcode が GraphQL のエラーに含まれるとき(PostGraphile の --extended-errors errcode)は、[code] と一致すること。
void _expectFailure(QueryResult result, String code, String snippet) {
  final errors = result.exception?.graphqlErrors ?? const <GraphQLError>[];
  expect(errors, isNotEmpty, reason: '失敗するはずの呼び出しが成功した: $result');
  expect(errors.first.message, contains(snippet), reason: '$result');
  final ext = errors.first.extensions;
  final exception = ext?['exception'];
  final errcode = ext?['errcode'] ?? (exception is Map ? exception['errcode'] : null);
  if (errcode != null) expect(errcode, code);
}

void main() {
  group('シミュレーションの DB 関数', () {
    serverTest('simulationSnapshot は、条件を JSON で返す(キーが揃う)', (server) async {
      final result = await server.provider.query(
        QueryOptions(
          document: documentNodeQuerySimulationSnapshotPageCall,
          variables: Variables$Query$SimulationSnapshotPageCall(pHorizonDays: 30).toJson(),
        ),
      );
      expect(result, isA<Ok<Map<dynamic, dynamic>>>(), reason: '$result');
      final data = Query$SimulationSnapshotPageCall.fromJson(
        Map<String, dynamic>.from((result as Ok<Map<dynamic, dynamic>>).value),
      );
      final snapshot = data.simulationSnapshot;
      expect(snapshot, isA<Map>(), reason: '条件は JSON のオブジェクト: $snapshot');
      final map = Map<String, dynamic>.from(snapshot as Map);
      for (final key in ['equipment', 'equipment_day', 'item_route', 'item_bom', 'item_supplier', 'open_order', 'plan', 'wip', 'supply', 'calibration', 'settings', 'candidate']) {
        expect(map.containsKey(key), isTrue, reason: 'キー $key が無い: ${map.keys}');
      }
      // settings は、アプリの設定の simulation の節(既定値)
      final settings = Map<String, dynamic>.from(map['settings'] as Map);
      for (final key in ['trials', 'answerConfidence', 'maxSteps', 'useCalibration', 'useFutureOrders', 'equipmentFailure', 'overtime', 'workers']) {
        expect(settings.containsKey(key), isTrue, reason: '設定に $key が無い: $settings');
      }
    });

    serverTest('simulationSnapshot は、不正な期間を OPR02 で断る', (server) async {
      final result = await server.provider.client.query(
        QueryOptions(
          document: documentNodeQuerySimulationSnapshotPageCall,
          variables: Variables$Query$SimulationSnapshotPageCall(pHorizonDays: -1).toJson(),
          fetchPolicy: FetchPolicy.noCache,
        ),
      );
      expect(result.hasException, isTrue, reason: '$result');
    });

    serverTest('simMrpPreview は、空の対象を OPR02 で断る(何も実行しない)', (server) async {
      final result = await server.provider.client.mutate(
        MutationOptions(
          document: documentNodeMutationSimMrpPreviewPageCall,
          variables: Variables$Mutation$SimMrpPreviewPageCall(pOrderDetailIds: <String?>[]).toJson(),
          fetchPolicy: FetchPolicy.noCache,
        ),
      );
      _expectFailure(result, 'OPR02', '対象の受注明細');
    });

    serverTest('simMrpPreview は、存在しない顧客の候補を OPR00 で断る', (server) async {
      final result = await server.provider.client.mutate(
        MutationOptions(
          document: documentNodeMutationSimMrpPreviewPageCall,
          variables: Variables$Mutation$SimMrpPreviewPageCall(
            pCandidates: [
              {'stakeholder_id': _zeroId, 'item_id': _zeroId, 'quantity': 1, 'deadline': '2030-01-01 00:00'},
            ],
          ).toJson(),
          fetchPolicy: FetchPolicy.noCache,
        ),
      );
      _expectFailure(result, 'OPR00', '顧客が見つかりません');
    });

    serverTest('quotationRegister は、存在しない顧客を OPR00 で断る', (server) async {
      final result = await server.provider.client.mutate(
        MutationOptions(
          document: documentNodeMutationQuotationRegisterPageCall,
          variables: Variables$Mutation$QuotationRegisterPageCall(
            pStakeholderId: _zeroId,
            pDetails: [
              {'item_id': _zeroId, 'quantity': 1},
            ],
          ).toJson(),
          fetchPolicy: FetchPolicy.noCache,
        ),
      );
      _expectFailure(result, 'OPR00', '顧客が見つかりません');
    });

    serverTest('quotationToOrder は、存在しない見積を OPR01 で断る', (server) async {
      final result = await server.provider.client.mutate(
        MutationOptions(
          document: documentNodeMutationQuotationToOrderPageCall,
          variables: Variables$Mutation$QuotationToOrderPageCall(pQuotationId: _zeroId).toJson(),
          fetchPolicy: FetchPolicy.noCache,
        ),
      );
      _expectFailure(result, 'OPR01', '見積が見つかりません');
    });
  });
}

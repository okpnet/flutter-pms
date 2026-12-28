// このファイルは gen_server_test が生成した通信テストです。直接編集しないでください。
// 再生成: dart run tools/gql_yaml2graphql/bin/gen_server_test.dart --root packages/model_providers
//
// 1) 検証用サーバーに対し、全readクエリを first: 1 で実行する(読み取り専用)。
// 2) 通信の異常(遅延・切断・認証エラー)は、ローカルの代役サーバーで再現する。
import 'package:data_test_harness/data_test_harness.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graphql/client.dart';
import 'package:production_plan_model/production_plan_model.dart';
import 'package:pms_graphql/pms_graphql.dart';

// ignore: unused_element
const _zeroId = '00000000-0000-0000-0000-000000000000';

void main() {
  group('検証用サーバー: 全readクエリ', () {
    serverTest('InventoryReservePageRead', (server) async {
      final result = await server.provider.query(
        QueryOptions(
          document: documentNodeQueryInventoryReservePageRead,
          variables: Variables$Query$InventoryReservePageRead(first: 1).toJson(),
        ),
      );
      expect(result, isA<Ok<Map<dynamic, dynamic>>>(), reason: '$result');
      Query$InventoryReservePageRead.fromJson(
        Map<String, dynamic>.from((result as Ok<Map<dynamic, dynamic>>).value),
      );
    });
    serverTest('MrpLoadPageRead', (server) async {
      final result = await server.provider.query(
        QueryOptions(
          document: documentNodeQueryMrpLoadPageRead,
          variables: Variables$Query$MrpLoadPageRead(first: 1, languageCodeId: _zeroId).toJson(),
        ),
      );
      expect(result, isA<Ok<Map<dynamic, dynamic>>>(), reason: '$result');
      Query$MrpLoadPageRead.fromJson(
        Map<String, dynamic>.from((result as Ok<Map<dynamic, dynamic>>).value),
      );
    });
    serverTest('MrpMasterIssuePageRead', (server) async {
      final result = await server.provider.query(
        QueryOptions(
          document: documentNodeQueryMrpMasterIssuePageRead,
          variables: Variables$Query$MrpMasterIssuePageRead(first: 1, languageCodeId: _zeroId).toJson(),
        ),
      );
      expect(result, isA<Ok<Map<dynamic, dynamic>>>(), reason: '$result');
      Query$MrpMasterIssuePageRead.fromJson(
        Map<String, dynamic>.from((result as Ok<Map<dynamic, dynamic>>).value),
      );
    });
    serverTest('MrpPeggingPageRead', (server) async {
      final result = await server.provider.query(
        QueryOptions(
          document: documentNodeQueryMrpPeggingPageRead,
          variables: Variables$Query$MrpPeggingPageRead(first: 1).toJson(),
        ),
      );
      expect(result, isA<Ok<Map<dynamic, dynamic>>>(), reason: '$result');
      Query$MrpPeggingPageRead.fromJson(
        Map<String, dynamic>.from((result as Ok<Map<dynamic, dynamic>>).value),
      );
    });
    serverTest('MrpPurchasePlanPageRead', (server) async {
      final result = await server.provider.query(
        QueryOptions(
          document: documentNodeQueryMrpPurchasePlanPageRead,
          variables: Variables$Query$MrpPurchasePlanPageRead(first: 1, languageCodeId: _zeroId).toJson(),
        ),
      );
      expect(result, isA<Ok<Map<dynamic, dynamic>>>(), reason: '$result');
      Query$MrpPurchasePlanPageRead.fromJson(
        Map<String, dynamic>.from((result as Ok<Map<dynamic, dynamic>>).value),
      );
    });
    serverTest('MrpRunPageRead', (server) async {
      final result = await server.provider.query(
        QueryOptions(
          document: documentNodeQueryMrpRunPageRead,
          variables: Variables$Query$MrpRunPageRead(first: 1).toJson(),
        ),
      );
      expect(result, isA<Ok<Map<dynamic, dynamic>>>(), reason: '$result');
      Query$MrpRunPageRead.fromJson(
        Map<String, dynamic>.from((result as Ok<Map<dynamic, dynamic>>).value),
      );
    });
    serverTest('MrpSuggestionPageRead', (server) async {
      final result = await server.provider.query(
        QueryOptions(
          document: documentNodeQueryMrpSuggestionPageRead,
          variables: Variables$Query$MrpSuggestionPageRead(first: 1, languageCodeId: _zeroId).toJson(),
        ),
      );
      expect(result, isA<Ok<Map<dynamic, dynamic>>>(), reason: '$result');
      Query$MrpSuggestionPageRead.fromJson(
        Map<String, dynamic>.from((result as Ok<Map<dynamic, dynamic>>).value),
      );
    });
    serverTest('MrpSuggestionTaskPageRead', (server) async {
      final result = await server.provider.query(
        QueryOptions(
          document: documentNodeQueryMrpSuggestionTaskPageRead,
          variables: Variables$Query$MrpSuggestionTaskPageRead(first: 1).toJson(),
        ),
      );
      expect(result, isA<Ok<Map<dynamic, dynamic>>>(), reason: '$result');
      Query$MrpSuggestionTaskPageRead.fromJson(
        Map<String, dynamic>.from((result as Ok<Map<dynamic, dynamic>>).value),
      );
    });
    serverTest('MrpUnreflectedRootPageRead', (server) async {
      final result = await server.provider.query(
        QueryOptions(
          document: documentNodeQueryMrpUnreflectedRootPageRead,
          variables: Variables$Query$MrpUnreflectedRootPageRead(first: 1).toJson(),
        ),
      );
      expect(result, isA<Ok<Map<dynamic, dynamic>>>(), reason: '$result');
      Query$MrpUnreflectedRootPageRead.fromJson(
        Map<String, dynamic>.from((result as Ok<Map<dynamic, dynamic>>).value),
      );
    });
    serverTest('OperationsPlanPageRead', (server) async {
      final result = await server.provider.query(
        QueryOptions(
          document: documentNodeQueryOperationsPlanPageRead,
          variables: Variables$Query$OperationsPlanPageRead(first: 1, languageCodeId: _zeroId).toJson(),
        ),
      );
      expect(result, isA<Ok<Map<dynamic, dynamic>>>(), reason: '$result');
      Query$OperationsPlanPageRead.fromJson(
        Map<String, dynamic>.from((result as Ok<Map<dynamic, dynamic>>).value),
      );
    });
    serverTest('OperationsPlanUnreservedPageRead', (server) async {
      final result = await server.provider.query(
        QueryOptions(
          document: documentNodeQueryOperationsPlanUnreservedPageRead,
          variables: Variables$Query$OperationsPlanUnreservedPageRead(first: 1).toJson(),
        ),
      );
      expect(result, isA<Ok<Map<dynamic, dynamic>>>(), reason: '$result');
      Query$OperationsPlanUnreservedPageRead.fromJson(
        Map<String, dynamic>.from((result as Ok<Map<dynamic, dynamic>>).value),
      );
    });
    serverTest('OrderDetailPlanningPageRead', (server) async {
      final result = await server.provider.query(
        QueryOptions(
          document: documentNodeQueryOrderDetailPlanningPageRead,
          variables: Variables$Query$OrderDetailPlanningPageRead(first: 1).toJson(),
        ),
      );
      expect(result, isA<Ok<Map<dynamic, dynamic>>>(), reason: '$result');
      Query$OrderDetailPlanningPageRead.fromJson(
        Map<String, dynamic>.from((result as Ok<Map<dynamic, dynamic>>).value),
      );
    });
    serverTest('ProductRezLedgerPageRead', (server) async {
      final result = await server.provider.query(
        QueryOptions(
          document: documentNodeQueryProductRezLedgerPageRead,
          variables: Variables$Query$ProductRezLedgerPageRead(first: 1).toJson(),
        ),
      );
      expect(result, isA<Ok<Map<dynamic, dynamic>>>(), reason: '$result');
      Query$ProductRezLedgerPageRead.fromJson(
        Map<String, dynamic>.from((result as Ok<Map<dynamic, dynamic>>).value),
      );
    });
    serverTest('ProductRezPageRead', (server) async {
      final result = await server.provider.query(
        QueryOptions(
          document: documentNodeQueryProductRezPageRead,
          variables: Variables$Query$ProductRezPageRead(first: 1, languageCodeId: _zeroId, transWorkPlanId: _zeroId).toJson(),
        ),
      );
      expect(result, isA<Ok<Map<dynamic, dynamic>>>(), reason: '$result');
      Query$ProductRezPageRead.fromJson(
        Map<String, dynamic>.from((result as Ok<Map<dynamic, dynamic>>).value),
      );
    });
    serverTest('PurchaseRezLedgerPageRead', (server) async {
      final result = await server.provider.query(
        QueryOptions(
          document: documentNodeQueryPurchaseRezLedgerPageRead,
          variables: Variables$Query$PurchaseRezLedgerPageRead(first: 1).toJson(),
        ),
      );
      expect(result, isA<Ok<Map<dynamic, dynamic>>>(), reason: '$result');
      Query$PurchaseRezLedgerPageRead.fromJson(
        Map<String, dynamic>.from((result as Ok<Map<dynamic, dynamic>>).value),
      );
    });
    serverTest('PurchaseRezPageRead', (server) async {
      final result = await server.provider.query(
        QueryOptions(
          document: documentNodeQueryPurchaseRezPageRead,
          variables: Variables$Query$PurchaseRezPageRead(first: 1, languageCodeId: _zeroId, transPurchaseDetailId: _zeroId).toJson(),
        ),
      );
      expect(result, isA<Ok<Map<dynamic, dynamic>>>(), reason: '$result');
      Query$PurchaseRezPageRead.fromJson(
        Map<String, dynamic>.from((result as Ok<Map<dynamic, dynamic>>).value),
      );
    });
    serverTest('ResourcePlanCoveragePageRead', (server) async {
      final result = await server.provider.query(
        QueryOptions(
          document: documentNodeQueryResourcePlanCoveragePageRead,
          variables: Variables$Query$ResourcePlanCoveragePageRead(first: 1, languageCodeId: _zeroId).toJson(),
        ),
      );
      expect(result, isA<Ok<Map<dynamic, dynamic>>>(), reason: '$result');
      Query$ResourcePlanCoveragePageRead.fromJson(
        Map<String, dynamic>.from((result as Ok<Map<dynamic, dynamic>>).value),
      );
    });
    serverTest('ResourcePlanPageRead', (server) async {
      final result = await server.provider.query(
        QueryOptions(
          document: documentNodeQueryResourcePlanPageRead,
          variables: Variables$Query$ResourcePlanPageRead(first: 1, languageCodeId: _zeroId).toJson(),
        ),
      );
      expect(result, isA<Ok<Map<dynamic, dynamic>>>(), reason: '$result');
      Query$ResourcePlanPageRead.fromJson(
        Map<String, dynamic>.from((result as Ok<Map<dynamic, dynamic>>).value),
      );
    });
    serverTest('WorkPlanDelayPageRead', (server) async {
      final result = await server.provider.query(
        QueryOptions(
          document: documentNodeQueryWorkPlanDelayPageRead,
          variables: Variables$Query$WorkPlanDelayPageRead(first: 1, languageCodeId: _zeroId).toJson(),
        ),
      );
      expect(result, isA<Ok<Map<dynamic, dynamic>>>(), reason: '$result');
      Query$WorkPlanDelayPageRead.fromJson(
        Map<String, dynamic>.from((result as Ok<Map<dynamic, dynamic>>).value),
      );
    });
    serverTest('WorkPlanDeliveryCompliancePageRead', (server) async {
      final result = await server.provider.query(
        QueryOptions(
          document: documentNodeQueryWorkPlanDeliveryCompliancePageRead,
          variables: Variables$Query$WorkPlanDeliveryCompliancePageRead(first: 1).toJson(),
        ),
      );
      expect(result, isA<Ok<Map<dynamic, dynamic>>>(), reason: '$result');
      Query$WorkPlanDeliveryCompliancePageRead.fromJson(
        Map<String, dynamic>.from((result as Ok<Map<dynamic, dynamic>>).value),
      );
    });
    serverTest('WorkPlanPageRead', (server) async {
      final result = await server.provider.query(
        QueryOptions(
          document: documentNodeQueryWorkPlanPageRead,
          variables: Variables$Query$WorkPlanPageRead(first: 1, languageCodeId: _zeroId, transOperationsPlanId: _zeroId).toJson(),
        ),
      );
      expect(result, isA<Ok<Map<dynamic, dynamic>>>(), reason: '$result');
      Query$WorkPlanPageRead.fromJson(
        Map<String, dynamic>.from((result as Ok<Map<dynamic, dynamic>>).value),
      );
    });
  });

  group('通信の異常(代役サーバー)', () {
    late FaultyGraphqlServer server;
    setUp(() async => server = await FaultyGraphqlServer.start());
    tearDown(() => server.close());

    QueryOptions options() => QueryOptions(
      document: documentNodeQueryInventoryReservePageRead,
      variables: Variables$Query$InventoryReservePageRead(first: 1).toJson(),
    );

    // 代役サーバーの既定の応答に合う、中身の無い問い合わせ(応答の読み取りを確認しないテスト用)。
    QueryOptions plain() => QueryOptions(document: gql('{ __typename }'));

    GraphQLClientProvider provider({int timeLimit = 10, Map<String, String> headers = const {}}) =>
        GraphQLClientProvider(server.url, timeLimit: timeLimit, headers: headers);

    test('遅延が制限時間を超えるとタイムアウトで終わる', () async {
      server.kind = FaultKind.delay;
      server.delay = const Duration(seconds: 3);
      expect(await endedInTimeout(() => provider(timeLimit: 1).query(options())), isTrue);
    });

    test('応答の途中・前の切断は Err(NetworkError)', () async {
      for (final kind in [FaultKind.dropMidResponse, FaultKind.dropBeforeResponse]) {
        server.kind = kind;
        final result = await provider().query(options());
        expect((result as Err).error, isA<NetworkError>(), reason: '$kind');
      }
    });

    test('認証エラー(401/403)は Err(ServerError) でステータスを持つ', () async {
      for (final status in [401, 403]) {
        server.kind = FaultKind.status;
        server.status = status;
        final result = await provider().query(options());
        final error = (result as Err).error;
        expect(error, isA<ServerError>());
        expect((error as ServerError).status, status);
      }
    });

    test('認証ヘッダーが要求に付く', () async {
      await provider(headers: {'Authorization': 'Bearer test-token'}).query(plain());
      expect(server.requests.single.authorization, 'Bearer test-token');
    });

    test('切断のあと、サーバーが戻れば次の問い合わせは成功する', () async {
      server.kind = FaultKind.dropMidResponse;
      await provider().query(plain());
      server.kind = FaultKind.none;
      final result = await provider().query(plain());
      expect(result, isA<Ok<Map<dynamic, dynamic>>>(), reason: '$result');
    });
  });
}

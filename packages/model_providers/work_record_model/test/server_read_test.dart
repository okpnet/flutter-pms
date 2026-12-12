// このファイルは gen_server_test が生成した通信テストです。直接編集しないでください。
// 再生成: dart run tools/gql_yaml2graphql/bin/gen_server_test.dart --root packages/model_providers
//
// 1) 検証用サーバーに対し、全readクエリを first: 1 で実行する(読み取り専用)。
// 2) 通信の異常(遅延・切断・認証エラー)は、ローカルの代役サーバーで再現する。
import 'package:data_test_harness/data_test_harness.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graphql/client.dart';
import 'package:work_record_model/work_record_model.dart';
import 'package:pms_graphql/pms_graphql.dart';

// ignore: unused_element
const _zeroId = '00000000-0000-0000-0000-000000000000';

void main() {
  group('検証用サーバー: 全readクエリ', () {
    serverTest('CertificatePageRead', (server) async {
      final result = await server.provider.query(
        QueryOptions(
          document: documentNodeQueryCertificatePageRead,
          variables: Variables$Query$CertificatePageRead(first: 1, languageCodeId: _zeroId).toJson(),
        ),
      );
      expect(result, isA<Ok<Map<dynamic, dynamic>>>(), reason: '$result');
      Query$CertificatePageRead.fromJson(
        Map<String, dynamic>.from((result as Ok<Map<dynamic, dynamic>>).value),
      );
    });
    serverTest('ContainerPageRead', (server) async {
      final result = await server.provider.query(
        QueryOptions(
          document: documentNodeQueryContainerPageRead,
          variables: Variables$Query$ContainerPageRead(first: 1, languageCodeId: _zeroId).toJson(),
        ),
      );
      expect(result, isA<Ok<Map<dynamic, dynamic>>>(), reason: '$result');
      Query$ContainerPageRead.fromJson(
        Map<String, dynamic>.from((result as Ok<Map<dynamic, dynamic>>).value),
      );
    });
    serverTest('ConveyPageRead', (server) async {
      final result = await server.provider.query(
        QueryOptions(
          document: documentNodeQueryConveyPageRead,
          variables: Variables$Query$ConveyPageRead(first: 1, languageCodeId: _zeroId, transVisiterId: _zeroId).toJson(),
        ),
      );
      expect(result, isA<Ok<Map<dynamic, dynamic>>>(), reason: '$result');
      Query$ConveyPageRead.fromJson(
        Map<String, dynamic>.from((result as Ok<Map<dynamic, dynamic>>).value),
      );
    });
    serverTest('ExternalPropertyPageRead', (server) async {
      final result = await server.provider.query(
        QueryOptions(
          document: documentNodeQueryExternalPropertyPageRead,
          variables: Variables$Query$ExternalPropertyPageRead(first: 1).toJson(),
        ),
      );
      expect(result, isA<Ok<Map<dynamic, dynamic>>>(), reason: '$result');
      Query$ExternalPropertyPageRead.fromJson(
        Map<String, dynamic>.from((result as Ok<Map<dynamic, dynamic>>).value),
      );
    });
    serverTest('InventoryApplyPageRead', (server) async {
      final result = await server.provider.query(
        QueryOptions(
          document: documentNodeQueryInventoryApplyPageRead,
          variables: Variables$Query$InventoryApplyPageRead(first: 1, languageCodeId: _zeroId, transInventoryRequestId: _zeroId).toJson(),
        ),
      );
      expect(result, isA<Ok<Map<dynamic, dynamic>>>(), reason: '$result');
      Query$InventoryApplyPageRead.fromJson(
        Map<String, dynamic>.from((result as Ok<Map<dynamic, dynamic>>).value),
      );
    });
    serverTest('InventoryRequestPageRead', (server) async {
      final result = await server.provider.query(
        QueryOptions(
          document: documentNodeQueryInventoryRequestPageRead,
          variables: Variables$Query$InventoryRequestPageRead(first: 1, languageCodeId: _zeroId).toJson(),
        ),
      );
      expect(result, isA<Ok<Map<dynamic, dynamic>>>(), reason: '$result');
      Query$InventoryRequestPageRead.fromJson(
        Map<String, dynamic>.from((result as Ok<Map<dynamic, dynamic>>).value),
      );
    });
    serverTest('LotPickPageRead', (server) async {
      final result = await server.provider.query(
        QueryOptions(
          document: documentNodeQueryLotPickPageRead,
          variables: Variables$Query$LotPickPageRead(first: 1).toJson(),
        ),
      );
      expect(result, isA<Ok<Map<dynamic, dynamic>>>(), reason: '$result');
      Query$LotPickPageRead.fromJson(
        Map<String, dynamic>.from((result as Ok<Map<dynamic, dynamic>>).value),
      );
    });
    serverTest('MrpVisiterItemPageRead', (server) async {
      final result = await server.provider.query(
        QueryOptions(
          document: documentNodeQueryMrpVisiterItemPageRead,
          variables: Variables$Query$MrpVisiterItemPageRead(first: 1).toJson(),
        ),
      );
      expect(result, isA<Ok<Map<dynamic, dynamic>>>(), reason: '$result');
      Query$MrpVisiterItemPageRead.fromJson(
        Map<String, dynamic>.from((result as Ok<Map<dynamic, dynamic>>).value),
      );
    });
    serverTest('PurchaseCertificationPageRead', (server) async {
      final result = await server.provider.query(
        QueryOptions(
          document: documentNodeQueryPurchaseCertificationPageRead,
          variables: Variables$Query$PurchaseCertificationPageRead(first: 1, languageCodeId: _zeroId, transPurchaseRecId: _zeroId).toJson(),
        ),
      );
      expect(result, isA<Ok<Map<dynamic, dynamic>>>(), reason: '$result');
      Query$PurchaseCertificationPageRead.fromJson(
        Map<String, dynamic>.from((result as Ok<Map<dynamic, dynamic>>).value),
      );
    });
    serverTest('RegisterContainerPageRead', (server) async {
      final result = await server.provider.query(
        QueryOptions(
          document: documentNodeQueryRegisterContainerPageRead,
          variables: Variables$Query$RegisterContainerPageRead(first: 1, languageCodeId: _zeroId).toJson(),
        ),
      );
      expect(result, isA<Ok<Map<dynamic, dynamic>>>(), reason: '$result');
      Query$RegisterContainerPageRead.fromJson(
        Map<String, dynamic>.from((result as Ok<Map<dynamic, dynamic>>).value),
      );
    });
    serverTest('RegisterItemPageRead', (server) async {
      final result = await server.provider.query(
        QueryOptions(
          document: documentNodeQueryRegisterItemPageRead,
          variables: Variables$Query$RegisterItemPageRead(first: 1, languageCodeId: _zeroId).toJson(),
        ),
      );
      expect(result, isA<Ok<Map<dynamic, dynamic>>>(), reason: '$result');
      Query$RegisterItemPageRead.fromJson(
        Map<String, dynamic>.from((result as Ok<Map<dynamic, dynamic>>).value),
      );
    });
    serverTest('RegisterLotItemPageRead', (server) async {
      final result = await server.provider.query(
        QueryOptions(
          document: documentNodeQueryRegisterLotItemPageRead,
          variables: Variables$Query$RegisterLotItemPageRead(first: 1).toJson(),
        ),
      );
      expect(result, isA<Ok<Map<dynamic, dynamic>>>(), reason: '$result');
      Query$RegisterLotItemPageRead.fromJson(
        Map<String, dynamic>.from((result as Ok<Map<dynamic, dynamic>>).value),
      );
    });
    serverTest('RegisterLotPageRead', (server) async {
      final result = await server.provider.query(
        QueryOptions(
          document: documentNodeQueryRegisterLotPageRead,
          variables: Variables$Query$RegisterLotPageRead(first: 1, languageCodeId: _zeroId).toJson(),
        ),
      );
      expect(result, isA<Ok<Map<dynamic, dynamic>>>(), reason: '$result');
      Query$RegisterLotPageRead.fromJson(
        Map<String, dynamic>.from((result as Ok<Map<dynamic, dynamic>>).value),
      );
    });
    serverTest('RegisterPlanPageRead', (server) async {
      final result = await server.provider.query(
        QueryOptions(
          document: documentNodeQueryRegisterPlanPageRead,
          variables: Variables$Query$RegisterPlanPageRead(first: 1).toJson(),
        ),
      );
      expect(result, isA<Ok<Map<dynamic, dynamic>>>(), reason: '$result');
      Query$RegisterPlanPageRead.fromJson(
        Map<String, dynamic>.from((result as Ok<Map<dynamic, dynamic>>).value),
      );
    });
    serverTest('RegisterRecordComplaintPageRead', (server) async {
      final result = await server.provider.query(
        QueryOptions(
          document: documentNodeQueryRegisterRecordComplaintPageRead,
          variables: Variables$Query$RegisterRecordComplaintPageRead(first: 1).toJson(),
        ),
      );
      expect(result, isA<Ok<Map<dynamic, dynamic>>>(), reason: '$result');
      Query$RegisterRecordComplaintPageRead.fromJson(
        Map<String, dynamic>.from((result as Ok<Map<dynamic, dynamic>>).value),
      );
    });
    serverTest('RegisterRecordVisiterPageRead', (server) async {
      final result = await server.provider.query(
        QueryOptions(
          document: documentNodeQueryRegisterRecordVisiterPageRead,
          variables: Variables$Query$RegisterRecordVisiterPageRead(first: 1).toJson(),
        ),
      );
      expect(result, isA<Ok<Map<dynamic, dynamic>>>(), reason: '$result');
      Query$RegisterRecordVisiterPageRead.fromJson(
        Map<String, dynamic>.from((result as Ok<Map<dynamic, dynamic>>).value),
      );
    });
    serverTest('RegisterStaffPageRead', (server) async {
      final result = await server.provider.query(
        QueryOptions(
          document: documentNodeQueryRegisterStaffPageRead,
          variables: Variables$Query$RegisterStaffPageRead(first: 1, languageCodeId: _zeroId).toJson(),
        ),
      );
      expect(result, isA<Ok<Map<dynamic, dynamic>>>(), reason: '$result');
      Query$RegisterStaffPageRead.fromJson(
        Map<String, dynamic>.from((result as Ok<Map<dynamic, dynamic>>).value),
      );
    });
    serverTest('RegisterStakeholderPageRead', (server) async {
      final result = await server.provider.query(
        QueryOptions(
          document: documentNodeQueryRegisterStakeholderPageRead,
          variables: Variables$Query$RegisterStakeholderPageRead(first: 1, languageCodeId: _zeroId).toJson(),
        ),
      );
      expect(result, isA<Ok<Map<dynamic, dynamic>>>(), reason: '$result');
      Query$RegisterStakeholderPageRead.fromJson(
        Map<String, dynamic>.from((result as Ok<Map<dynamic, dynamic>>).value),
      );
    });
    serverTest('RegisterWorkPlanPageRead', (server) async {
      final result = await server.provider.query(
        QueryOptions(
          document: documentNodeQueryRegisterWorkPlanPageRead,
          variables: Variables$Query$RegisterWorkPlanPageRead(first: 1, languageCodeId: _zeroId).toJson(),
        ),
      );
      expect(result, isA<Ok<Map<dynamic, dynamic>>>(), reason: '$result');
      Query$RegisterWorkPlanPageRead.fromJson(
        Map<String, dynamic>.from((result as Ok<Map<dynamic, dynamic>>).value),
      );
    });
    serverTest('RegisterWorkRecordPageRead', (server) async {
      final result = await server.provider.query(
        QueryOptions(
          document: documentNodeQueryRegisterWorkRecordPageRead,
          variables: Variables$Query$RegisterWorkRecordPageRead(first: 1).toJson(),
        ),
      );
      expect(result, isA<Ok<Map<dynamic, dynamic>>>(), reason: '$result');
      Query$RegisterWorkRecordPageRead.fromJson(
        Map<String, dynamic>.from((result as Ok<Map<dynamic, dynamic>>).value),
      );
    });
    serverTest('ShelfInventoryStatusPageRead', (server) async {
      final result = await server.provider.query(
        QueryOptions(
          document: documentNodeQueryShelfInventoryStatusPageRead,
          variables: Variables$Query$ShelfInventoryStatusPageRead(first: 1).toJson(),
        ),
      );
      expect(result, isA<Ok<Map<dynamic, dynamic>>>(), reason: '$result');
      Query$ShelfInventoryStatusPageRead.fromJson(
        Map<String, dynamic>.from((result as Ok<Map<dynamic, dynamic>>).value),
      );
    });
    serverTest('StockStatusPageRead', (server) async {
      final result = await server.provider.query(
        QueryOptions(
          document: documentNodeQueryStockStatusPageRead,
          variables: Variables$Query$StockStatusPageRead(first: 1).toJson(),
        ),
      );
      expect(result, isA<Ok<Map<dynamic, dynamic>>>(), reason: '$result');
      Query$StockStatusPageRead.fromJson(
        Map<String, dynamic>.from((result as Ok<Map<dynamic, dynamic>>).value),
      );
    });
    serverTest('VisiterHoldWithoutComplaintPageRead', (server) async {
      final result = await server.provider.query(
        QueryOptions(
          document: documentNodeQueryVisiterHoldWithoutComplaintPageRead,
          variables: Variables$Query$VisiterHoldWithoutComplaintPageRead(first: 1).toJson(),
        ),
      );
      expect(result, isA<Ok<Map<dynamic, dynamic>>>(), reason: '$result');
      Query$VisiterHoldWithoutComplaintPageRead.fromJson(
        Map<String, dynamic>.from((result as Ok<Map<dynamic, dynamic>>).value),
      );
    });
    serverTest('VisiterIssuablePageRead', (server) async {
      final result = await server.provider.query(
        QueryOptions(
          document: documentNodeQueryVisiterIssuablePageRead,
          variables: Variables$Query$VisiterIssuablePageRead(first: 1).toJson(),
        ),
      );
      expect(result, isA<Ok<Map<dynamic, dynamic>>>(), reason: '$result');
      Query$VisiterIssuablePageRead.fromJson(
        Map<String, dynamic>.from((result as Ok<Map<dynamic, dynamic>>).value),
      );
    });
    serverTest('VisiterLedgerIssuePageRead', (server) async {
      final result = await server.provider.query(
        QueryOptions(
          document: documentNodeQueryVisiterLedgerIssuePageRead,
          variables: Variables$Query$VisiterLedgerIssuePageRead(first: 1).toJson(),
        ),
      );
      expect(result, isA<Ok<Map<dynamic, dynamic>>>(), reason: '$result');
      Query$VisiterLedgerIssuePageRead.fromJson(
        Map<String, dynamic>.from((result as Ok<Map<dynamic, dynamic>>).value),
      );
    });
    serverTest('VisiterOriginCheckPageRead', (server) async {
      final result = await server.provider.query(
        QueryOptions(
          document: documentNodeQueryVisiterOriginCheckPageRead,
          variables: Variables$Query$VisiterOriginCheckPageRead(first: 1).toJson(),
        ),
      );
      expect(result, isA<Ok<Map<dynamic, dynamic>>>(), reason: '$result');
      Query$VisiterOriginCheckPageRead.fromJson(
        Map<String, dynamic>.from((result as Ok<Map<dynamic, dynamic>>).value),
      );
    });
    serverTest('VisiterOwnerPageRead', (server) async {
      final result = await server.provider.query(
        QueryOptions(
          document: documentNodeQueryVisiterOwnerPageRead,
          variables: Variables$Query$VisiterOwnerPageRead(first: 1).toJson(),
        ),
      );
      expect(result, isA<Ok<Map<dynamic, dynamic>>>(), reason: '$result');
      Query$VisiterOwnerPageRead.fromJson(
        Map<String, dynamic>.from((result as Ok<Map<dynamic, dynamic>>).value),
      );
    });
    serverTest('VisiterPageRead', (server) async {
      final result = await server.provider.query(
        QueryOptions(
          document: documentNodeQueryVisiterPageRead,
          variables: Variables$Query$VisiterPageRead(first: 1, languageCodeId: _zeroId).toJson(),
        ),
      );
      expect(result, isA<Ok<Map<dynamic, dynamic>>>(), reason: '$result');
      Query$VisiterPageRead.fromJson(
        Map<String, dynamic>.from((result as Ok<Map<dynamic, dynamic>>).value),
      );
    });
    serverTest('WorkRecordCertificatePageRead', (server) async {
      final result = await server.provider.query(
        QueryOptions(
          document: documentNodeQueryWorkRecordCertificatePageRead,
          variables: Variables$Query$WorkRecordCertificatePageRead(first: 1, languageCodeId: _zeroId, transWorkRecordId: _zeroId).toJson(),
        ),
      );
      expect(result, isA<Ok<Map<dynamic, dynamic>>>(), reason: '$result');
      Query$WorkRecordCertificatePageRead.fromJson(
        Map<String, dynamic>.from((result as Ok<Map<dynamic, dynamic>>).value),
      );
    });
    serverTest('WorkRecordPageRead', (server) async {
      final result = await server.provider.query(
        QueryOptions(
          document: documentNodeQueryWorkRecordPageRead,
          variables: Variables$Query$WorkRecordPageRead(first: 1, languageCodeId: _zeroId, transWorkPlanId: _zeroId).toJson(),
        ),
      );
      expect(result, isA<Ok<Map<dynamic, dynamic>>>(), reason: '$result');
      Query$WorkRecordPageRead.fromJson(
        Map<String, dynamic>.from((result as Ok<Map<dynamic, dynamic>>).value),
      );
    });
    serverTest('WorkRecordPickPageRead', (server) async {
      final result = await server.provider.query(
        QueryOptions(
          document: documentNodeQueryWorkRecordPickPageRead,
          variables: Variables$Query$WorkRecordPickPageRead(first: 1).toJson(),
        ),
      );
      expect(result, isA<Ok<Map<dynamic, dynamic>>>(), reason: '$result');
      Query$WorkRecordPickPageRead.fromJson(
        Map<String, dynamic>.from((result as Ok<Map<dynamic, dynamic>>).value),
      );
    });
  });

  group('通信の異常(代役サーバー)', () {
    late FaultyGraphqlServer server;
    setUp(() async => server = await FaultyGraphqlServer.start());
    tearDown(() => server.close());

    QueryOptions options() => QueryOptions(
      document: documentNodeQueryCertificatePageRead,
      variables: Variables$Query$CertificatePageRead(first: 1, languageCodeId: _zeroId).toJson(),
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

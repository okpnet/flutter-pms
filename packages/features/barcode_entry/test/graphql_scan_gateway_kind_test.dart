import 'package:barcode_entry/barcode_entry.dart';
import 'package:barcode_entry_model/scan_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graphql/client.dart';

/// 作業指示と発注明細が同じ symbol を持つ(symbol は表をまたいで重複しうる)クライアント。
class _CollidingClient extends ScanClient {
  _CollidingClient()
    : super(client: GraphQLClient(link: Link.from([]), cache: GraphQLCache()), languageCodeId: 'lang');

  ScanFound _found(ScanFoundKind kind) => ScanFound(
    kind: kind,
    id: kind.name,
    symbol: '2612-001R',
    itemName: '品',
    quantity: 4,
  );

  @override
  Future<ScanFound?> find(String symbol) async => _found(ScanFoundKind.workPlan);

  @override
  Future<ScanFound?> findWorkPlan(String symbol) async => _found(ScanFoundKind.workPlan);

  @override
  Future<ScanFound?> findPurchaseDetail(String symbol) async => _found(ScanFoundKind.purchaseDetail);
}

void main() {
  test('種類を渡すと、同じ symbol の作業指示ではなく発注明細を引く', () async {
    final gateway = GraphqlScanGateway(client: _CollidingClient());
    expect(await gateway.find('2612-001R'), isA<WorkOrderTarget>());
    expect(await gateway.find('2612-001R', kind: SymbolKind.purchase), isA<PurchaseTarget>());
  });
}

// スキップの警告(v_work_plan_skip・v_order_detail_skip)の通信テスト。検証用サーバーの読み取りだけ(データを変更しない)。
//
// データに依らず、ビューの値が「前の工程(同じ生産計画で工程順が小さい作業指示)に実績が無いか」と一致することを確かめる。
// ビューが無い・列が足りない・権限がない・関連(skip)が引けない、を検出する。
import 'package:barcode_entry_model/scan_client.dart';
import 'package:data_test_harness/data_test_harness.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graphql/client.dart';

GraphQLClient _clientTo(TestServer server) => GraphQLClient(
  link: HttpLink(server.url, defaultHeaders: server.provider.headers),
  cache: GraphQLCache(),
);

Future<List<Map<String, dynamic>>> _nodes(GraphQLClient c, String query, String field) async {
  final r = await c.query(QueryOptions(document: gql(query), fetchPolicy: FetchPolicy.noCache));
  if (r.hasException) throw r.exception!;
  return [for (final n in ((r.data?[field] as Map)['nodes'] as List)) Map<String, dynamic>.from(n as Map)];
}

void main() {
  serverTest('作業指示の skip(v_work_plan_skip)が、前の工程の実績の有無と一致する', (server) async {
    final c = _clientTo(server);
    final plans = await _nodes(c, '''
      query { allTransWorkPlans(first: 5000, filter: {remove: {equalTo: false}}) { nodes {
        transWorkPlanId transOperationsPlanId sequence transPurchaseDetailId
        skip: vWorkPlanSkipByTransWorkPlanId { skippedBefore skippedCount skippedSymbols hasRecord }
      } } }''', 'allTransWorkPlans');
    final records = await _nodes(
      c,
      'query { allTransWorkRecords(first: 20000, filter: {remove: {equalTo: false}}) { nodes { transWorkPlanId } } }',
      'allTransWorkRecords',
    );
    final recs = await _nodes(
      c,
      'query { allTransPurchaseRecs(first: 20000, filter: {remove: {equalTo: false}}) { nodes { transPurchaseDetailId } } }',
      'allTransPurchaseRecs',
    );
    final withRecord = {for (final r in records) r['transWorkPlanId'] as String};
    final purchaseWithRec = {for (final r in recs) r['transPurchaseDetailId'] as String};
    bool hasRecord(Map<String, dynamic> p) =>
        withRecord.contains(p['transWorkPlanId']) ||
        (p['transPurchaseDetailId'] != null && purchaseWithRec.contains(p['transPurchaseDetailId']));
    int seq(Map<String, dynamic> p) => (p['sequence'] as int?) ?? 1;

    var checked = 0;
    for (final p in plans) {
      final skip = p['skip'] as Map?;
      if (skip == null) continue; // 最上位の受注明細が無いなど、ビューの対象外
      checked++;
      final missing = [
        for (final q in plans)
          if (q['transOperationsPlanId'] == p['transOperationsPlanId'] &&
              q['transWorkPlanId'] != p['transWorkPlanId'] &&
              seq(q) < seq(p) &&
              !hasRecord(q))
            q,
      ];
      expect(skip['skippedBefore'], missing.isNotEmpty, reason: '作業指示 ${p['transWorkPlanId']}');
      expect(skip['skippedCount'], missing.length, reason: '作業指示 ${p['transWorkPlanId']}');
      expect(skip['hasRecord'], hasRecord(p), reason: '作業指示 ${p['transWorkPlanId']}');
    }
    expect(checked, greaterThan(0), reason: 'ビューから 1 件も引けない(関連 skip・権限の不備)');
  });

  serverTest('受注明細の v_order_detail_skip が引け、has_skip は件数と一致する', (server) async {
    final c = _clientTo(server);
    final rows = await _nodes(
      c,
      'query { allVOrderDetailSkips(first: 5000) { nodes { transOrderDetailId hasSkip skipPlanCount skippedSymbols } } }',
      'allVOrderDetailSkips',
    );
    expect(rows, isNotEmpty);
    for (final r in rows) {
      expect(r['hasSkip'], (r['skipPlanCount'] as int) > 0);
      if (r['hasSkip'] == true) expect(r['skippedSymbols'], isNotNull);
    }
  });

  serverTest('ScanClient.findWorkPlan の skipped が、ビューの skippedBefore と一致する', (server) async {
    final c = _clientTo(server);
    final plans = await _nodes(c, '''
      query { allTransWorkPlans(first: 300, filter: {remove: {equalTo: false}}) { nodes {
        symbol skip: vWorkPlanSkipByTransWorkPlanId { skippedBefore skippedSymbols }
      } } }''', 'allTransWorkPlans');
    final target = plans.where((p) => p['skip'] != null).toList();
    expect(target, isNotEmpty);
    final client = ScanClient(client: c);
    // 警告ありのもの(あれば)と、なしのもの(あれば)を 1 件ずつ確かめる
    for (final want in [true, false]) {
      final p = target.where((p) => (p['skip'] as Map)['skippedBefore'] == want).firstOrNull;
      if (p == null) continue;
      final found = await client.findWorkPlan(p['symbol'] as String);
      expect(found, isNotNull);
      expect(found!.skipped, want, reason: p['symbol']);
      if (want) expect(found.skippedSymbols, (p['skip'] as Map)['skippedSymbols']);
    }
  });

  // 画面の取得元(purchasing・sales・production_plan)が使う問い合わせの形が、サーバーで通る。
  serverTest('取得元の問い合わせ(受入実績・出荷指示・作業指示の警告の読み込み)が通る', (server) async {
    final c = _clientTo(server);
    await _nodes(c, '''
      query { allTransWorkPlans(first: 5, filter: {transPurchaseDetailId: {isNull: false}, remove: {equalTo: false}}) { nodes {
        transPurchaseDetailId vWorkPlanSkipByTransWorkPlanId { skippedBefore skippedSymbols } } } }''', 'allTransWorkPlans');
    await _nodes(c, '''
      query { allTransShippingOrderDetails(first: 5) { nodes { transShippingOrderDetailId
        transOrderDetailByTransOrderDetailId { vOrderDetailSkipByTransOrderDetailId { hasSkip skippedSymbols } } } } }''',
        'allTransShippingOrderDetails');
    await _nodes(c, '''
      query { allTransWorkPlans(first: 5, filter: {remove: {equalTo: false}}) { nodes { transWorkPlanId
        vWorkPlanWorkRecordCountByTransWorkPlanId { enableCount } vWorkPlanSkipByTransWorkPlanId { skippedBefore skippedSymbols } } } }''',
        'allTransWorkPlans');
  });
}

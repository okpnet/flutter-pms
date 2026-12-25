import 'dart:async';

import 'package:entity_screens/entity_screens.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graphql/client.dart';
import 'package:purchasing/purchasing.dart';

/// 操作名ごとに、決まった応答を返す代役(通信しない)。呼ばれた操作と変数を残す。
class _FakeLink extends Link {
  _FakeLink(this.responses);

  final Map<String, Object? Function(Map<String, dynamic> variables)> responses;
  final List<({String name, Map<String, dynamic> variables})> calls = [];

  @override
  Stream<Response> request(Request request, [NextLink? forward]) {
    final Object? first = request.operation.document.definitions.firstOrNull;
    final name = first == null ? '' : ((first as dynamic).name?.value as String? ?? '');
    final variables = Map<String, dynamic>.from(request.variables);
    calls.add((name: name, variables: variables));
    final r = responses[name];
    if (r == null) return Stream.value(Response(data: {}, response: const {}));
    return Stream.value(Response(data: _typed(r(variables) as Map<String, dynamic>, 'Query'), response: const {}));
  }
}

Object? _typedValue(Object? v) => v is Map<String, dynamic> ? _typed(v, 'T') : v is List ? [for (final e in v) _typedValue(e)] : v;

Map<String, dynamic> _typed(Map<String, dynamic> m, String name) => {
  for (final e in m.entries) e.key: _typedValue(e.value),
  '__typename': m['__typename'] ?? name,
  if (m['nodes'] is List && !m.containsKey('totalCount')) 'totalCount': (m['nodes'] as List).length,
  if (m['nodes'] is List && !m.containsKey('pageInfo')) 'pageInfo': {'hasNextPage': false, 'hasPreviousPage': false, '__typename': 'PageInfo'},
};

void main() {
  test('purdetail の台帳は、親を問わず DB から 1 回で読み、検索・並べ替え・続きの読み込みを DB へ渡す', () async {
    final link = _FakeLink({
      '': (_) => {
        'allSharedLanguageCodes': {
          'nodes': [
            {'sharedLanguageCodeId': 'ja-1', 'code': 'ja'},
          ],
        },
      },
      'PurchaseDetailLedgerPageRead': (_) => {
        'allTransPurchaseDetails': {
          'totalCount': 1200,
          'nodes': [
            {'transPurchaseDetailId': 'd-1', 'transPurchaseId': 'p-1', 'itemId': 'i-1', 'itemHistoryId': 'h-1', 'unitPrice': '1', 'cancelQuantity': '0', 'symbol': 'S1', 'quantity': '5.0', 'stop': false},
          ],
        },
      },
    });
    final repo = purchasingRepositories(GraphQLClient(link: link, cache: GraphQLCache())).firstWhere((r) => r.definition.key == 'purdetail') as IQueryableEntityRepository;

    final all = await repo.find(take: 500);
    expect(all.single.id, 'd-1');
    expect(all.single.parentId, 'p-1');
    expect(all.single.valueOf('quantity'), '5');
    // 親ごとの読み込み(N+1)をしない
    expect(link.calls.where((c) => c.name.endsWith('PageRead') && !c.name.contains('Ledger')), isEmpty);

    final page = await repo.query(const EntityQuery(keyword: 'yeast', sortKey: 'symbol', ascending: false, skip: 500, take: 500, filter: {'item_id': 'i-1'}));
    expect(page.total, 1200);
    final v = link.calls.last.variables;
    expect(v['offset'], 500);
    expect(v['first'], 500);
    expect(v['orderBy'], ['SYMBOL_DESC', 'TRANS_PURCHASE_DETAIL_ID_ASC']);
    final f = v['filter'] as Map;
    expect(f['itemId'], {'equalTo': 'i-1'});
    expect(f['or'], [
      {'symbol': {'includesInsensitive': 'yeast'}},
      {'vPurchaseDetailBalanceByTransPurchaseDetailId': {'itemSearchText': {'includesInsensitive': 'yeast'}}},
    ]);
  });

  test('発注(親)の台帳も、検索・並べ替え・id の絞り込みを DB へ渡す。子は親の id をまとめて渡す', () async {
    final link = _FakeLink({
      '': (_) => {'allSharedLanguageCodes': {'nodes': [{'sharedLanguageCodeId': 'ja-1', 'code': 'ja'}]}},
      'PurchasePageRead': (_) => {
        'allTransPurchases': {'totalCount': 900, 'nodes': [{'transPurchaseId': 'p-1', 'stakeholderHistoryId': 'h', 'stakeholderId': 's'}]},
      },
      'PurchaseDetailLedgerPageRead': (_) => {'allTransPurchaseDetails': {'nodes': []}},
    });
    final repos = purchasingRepositories(GraphQLClient(link: link, cache: GraphQLCache()));
    final parent = repos.firstWhere((r) => r.definition.key == 'purchase') as IQueryableEntityRepository;
    final page = await parent.query(const EntityQuery(keyword: 'A1', sortKey: 'deadline', ascending: false, take: 100, ids: {'p-1', 'p-2'}));
    expect(page.total, 900);
    final v = link.calls.last.variables;
    expect(v['first'], 100);
    expect(v['orderBy'], ['DEADLINE_DESC', 'TRANS_PURCHASE_ID_ASC']);
    final f = v['filter'] as Map;
    expect(f['transPurchaseId'], {'in': ['p-1', 'p-2']});
    expect((f['or'] as List).first, {'symbol': {'includesInsensitive': 'A1'}});

    final child = repos.firstWhere((r) => r.definition.key == 'purdetail') as IQueryableEntityRepository;
    await child.query(const EntityQuery(parentIds: {'p-1', 'p-2'}, take: 100000));
    expect((link.calls.last.variables['filter'] as Map)['transPurchaseId'], {'in': ['p-1', 'p-2']});
  });

  test('条件が何も無い問い合わせは、空の filter({})を送らない(PostGraphile は空のオブジェクトを拒否する)', () async {
    final link = _FakeLink({
      '': (_) => {'allSharedLanguageCodes': {'nodes': [{'sharedLanguageCodeId': 'ja-1', 'code': 'ja'}]}},
      'PurchasePageRead': (_) => {'allTransPurchases': {'nodes': []}},
      'PurchaseDetailLedgerPageRead': (_) => {'allTransPurchaseDetails': {'nodes': []}},
    });
    final repos = purchasingRepositories(GraphQLClient(link: link, cache: GraphQLCache()));
    await (repos.firstWhere((r) => r.definition.key == 'purchase') as IQueryableEntityRepository).query(const EntityQuery(take: 100));
    expect(link.calls.last.variables.containsKey('filter'), isFalse);
    await (repos.firstWhere((r) => r.definition.key == 'purdetail') as IQueryableEntityRepository).query(const EntityQuery(take: 100));
    expect(link.calls.last.variables.containsKey('filter'), isFalse);
  });
}

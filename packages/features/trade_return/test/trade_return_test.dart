import 'dart:async';

import 'package:entity_operation/entity_operation.dart';
import 'package:entity_screens/entity_screens.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graphql/client.dart';
import 'package:trade_return/src/graphql/return_history_repository.dart';
import 'package:trade_return/src/entities/return_history_definition.dart';
import 'package:trade_return/src/entities/trade_return_definitions.dart';
import 'package:trade_return/src/graphql/return_operation_repositories.dart';
import 'package:trade_return/trade_return.dart';
import 'package:trade_return/trade_return_api.dart';

/// 操作名ごとに、決まった応答を返す代役(通信しない)。呼ばれた操作と変数を残す。
class _FakeLink extends Link {
  _FakeLink(this.responses);

  final Map<String, Object? Function(Map<String, dynamic> variables)> responses;
  final List<({String name, Map<String, dynamic> variables})> calls = [];

  @override
  Stream<Response> request(Request request, [NextLink? forward]) {
    // 文書の最初の定義の名前(無名の問い合わせは空)
    final Object? first = request.operation.document.definitions.firstOrNull;
    final name = first == null ? '' : ((first as dynamic).name?.value as String? ?? '');
    final variables = Map<String, dynamic>.from(request.variables);
    calls.add((name: name, variables: variables));
    final r = responses[name];
    if (r == null) {
      return Stream.value(Response(data: {}, response: const {}));
    }
    final out = r(variables);
    if (out is GraphQLError) {
      return Stream.value(Response(errors: [out], response: const {}));
    }
    return Stream.value(Response(data: _typed(out as Map<String, dynamic>, 'Query'), response: const {}));
  }
}

/// 生成された型の読み取りは `__typename` を必ず読むため、応答の各階層に補う。
Object? _typedValue(Object? v) => v is Map<String, dynamic> ? _typed(v, 'T') : v is List ? [for (final e in v) _typedValue(e)] : v;

Map<String, dynamic> _typed(Map<String, dynamic> m, String name) => {
  for (final e in m.entries) e.key: _typedValue(e.value),
  '__typename': m['__typename'] ?? name,
  // 一覧(nodes)には、件数(totalCount)も要る
  if (m['nodes'] is List && !m.containsKey('totalCount')) 'totalCount': (m['nodes'] as List).length,
  if (m['nodes'] is List && !m.containsKey('pageInfo')) 'pageInfo': {'hasNextPage': false, 'hasPreviousPage': false, '__typename': 'PageInfo'},
};

GraphQLClient _client(_FakeLink link) =>
    GraphQLClient(link: link, cache: GraphQLCache());

_FakeLink _link({GraphQLError? registerError}) => _FakeLink({
  '': (_) => {
    'allSharedLanguageCodes': {
      'nodes': [
        {'sharedLanguageCodeId': 'ja-id', 'code': 'JA'},
      ],
    },
  },
  'ReturnOrderDetailContextPageRead': (_) => {
    'allTransOrderDetails': {
      'nodes': [
        {'transOrderDetailId': 'od-1', 'transOrderId': 'o-1', 'itemId': 'item-1', '__typename': 'TransOrderDetail'},
      ],
    },
  },
  'ReturnOrderContextPageRead': (_) => {
    'allTransOrders': {
      'nodes': [
        {'transOrderId': 'o-1', 'stakeholderId': 'cust-1', '__typename': 'TransOrder'},
      ],
    },
  },
  'ReturnPurchaseDetailContextPageRead': (_) => {
    'allTransPurchaseDetails': {
      'nodes': [
        {'transPurchaseDetailId': 'pd-1', 'transPurchaseId': 'p-1', 'itemId': 'item-2', '__typename': 'TransPurchaseDetail'},
      ],
    },
  },
  'ReturnPurchaseContextPageRead': (_) => {
    'allTransPurchases': {
      'nodes': [
        {'transPurchaseId': 'p-1', 'stakeholderId': 'sup-1', '__typename': 'TransPurchase'},
      ],
    },
  },
  'ReturnRegisterPageCall': (_) =>
      registerError ??
      {
        'returnRegister': {
          'transReturn': {
            'transReturnId': 'ret-1',
            'code': null,
            'returnKindId': 'kind-1',
            'returnAt': null,
            'stakeholderId': 'cust-1',
            'transOrderId': null,
            'transPurchaseId': null,
            'symbol': null,
            '__typename': 'TransReturn',
          },
          '__typename': 'ReturnRegisterPayload',
        },
      },
  'ReturnKindPageRead': (_) => {
    'allMstrReturnKinds': {
      'nodes': [
        {
          'mstrReturnKindId': 'kind-1',
          'code': 'RK1',
          'labels': {
            'sharedAppellationsId': 'ap-1',
            'sharedDictionaryBySharedDictionaryPronunciationId': null,
            'sharedDictionaryBySharedDictionaryNicknameId': null,
            'sharedDictionaryBySharedDictionaryNameId': {
              'sharedDictionaryId': 'd-1',
              'value': {
                'nodes': [
                  {'dictionaryValue': '不良返品'},
                ],
              },
            },
          },
          'receive': true,
          '__typename': 'MstrReturnKind',
        },
      ],
    },
  },
});

ReturnRegisterRepository _repo(TradeSide side, _FakeLink link) {
  final client = _client(link);
  return ReturnRegisterRepository(
    returnOperationDefinition(side),
    side,
    client,
    ReturnContextReader(client),
  );
}

EntityRecord _input(String target, {String quantity = '3', String replacement = flagOn, String lot = ''}) => EntityRecord(
  id: '',
  values: {'target': target, 'return_kind': 'kind-1', 'quantity': quantity, 'replacement': replacement, 'lot': lot, 'reason': '不良'},
);

void main() {
  group('定義', () {
    test('操作の実体は側ごとに 1 つ。返品区分の選択肢は向きごと', () {
      final keys = tradeReturnDefinitions.map((d) => d.key);
      expect(keys, containsAll(['actorderreturn', 'actpurreturn', returnKindReceiveKey, returnKindSendKey]));
      expect(returnOperationKeyOf(TradeSide.order), 'actorderreturn');
      final order = tradeReturnDefinitions.firstWhere((d) => d.key == 'actorderreturn');
      expect(order.field('return_kind')!.reference, returnKindReceiveKey);
      final purchase = tradeReturnDefinitions.firstWhere((d) => d.key == 'actpurreturn');
      expect(purchase.field('return_kind')!.reference, returnKindSendKey);
      expect(order.inMenu, isFalse);
    });

    test('機能が登録簿へ足す行の操作: 受注明細・発注明細に、名称(日本語・英語)つきで出る。全部キャンセル済みの行には出さない', () {
      const module = TradeReturnModule();
      final catalog = EntityCatalog()
        ..register(InMemoryEntityRepository(const EntityDefinition(key: 'orderdetail', fields: [])))
        ..register(InMemoryEntityRepository(const EntityDefinition(key: 'purdetail', fields: [])));
      for (final e in module.rowActionContributions.entries) {
        catalog.contributeRowActions(e.key, e.value);
      }
      final a = catalog.definition('orderdetail')!.rowActions.single;
      expect(a.target, 'actorderreturn');
      expect(a.labelFor('ja'), '返品');
      expect(a.labelFor('en'), 'Return');
      expect(a.initialValues['target'], RowAction.idSource);
      expect(a.visibleFor(const EntityRecord(id: 'x', values: {'cancel_closed': flagOn})), isFalse);
      expect(a.visibleFor(const EntityRecord(id: 'x', values: {})), isTrue);
      expect(catalog.definition('purdetail')!.rowActions.single.target, 'actpurreturn');
    });
  });

  group('返品の登録(通信は代役)', () {
    test('受注側: 顧客・受注・品目を明細から引き、受注側の明細で 1 回だけ呼ぶ', () async {
      final link = _link();
      final saved = await _repo(TradeSide.order, link).save(_input('od-1'));
      expect(saved.id, 'ret-1');
      final call = link.calls.singleWhere((c) => c.name == 'ReturnRegisterPageCall');
      final v = call.variables;
      expect(v['pReturnKindId'], 'kind-1');
      expect(v['pStakeholderId'], 'cust-1');
      expect(v['pOrderId'], 'o-1');
      expect(v.containsKey('pPurchaseId'), isFalse);
      expect(v['pReason'], '不良');
      // JSON スカラーは、文字列(JSON)で送る
      expect(v['pDetails'], '[{"item_id":"item-1","quantity":"3","replacement":true,"order_detail_id":"od-1"}]');
    });

    test('発注側: ロットを選ぶと、そのロットから払い出す(lot_id)。受注側はロットを送らない', () async {
      final link = _link();
      await _repo(TradeSide.purchase, link).save(_input('pd-1', lot: 'lot-1'));
      expect(link.calls.singleWhere((c) => c.name == 'ReturnRegisterPageCall').variables['pDetails'], contains('"lot_id":"lot-1"'));
      link.calls.clear();
      await _repo(TradeSide.order, link).save(_input('od-1', lot: 'lot-1'));
      expect(link.calls.singleWhere((c) => c.name == 'ReturnRegisterPageCall').variables['pDetails'], isNot(contains('lot_id')));
      // 定義: 発注側だけにロットの項目があり、同じ品目で絞る
      final lot = returnOperationDefinition(TradeSide.purchase).field('lot')!;
      expect([lot.reference, lot.picker, lot.pickFilter], ['lotvalpick', true, {'item': 'item'}]);
      expect(returnOperationDefinition(TradeSide.order).field('lot'), isNull);
    });

    test('発注側: 仕入先・発注を引き、発注側の明細で呼ぶ。代品なしは false', () async {
      final link = _link();
      await _repo(TradeSide.purchase, link).save(_input('pd-1', replacement: ''));
      final v = link.calls.singleWhere((c) => c.name == 'ReturnRegisterPageCall').variables;
      expect(v['pStakeholderId'], 'sup-1');
      expect(v['pPurchaseId'], 'p-1');
      expect(v.containsKey('pOrderId'), isFalse);
      expect(v['pDetails'], '[{"item_id":"item-2","quantity":"3","replacement":false,"purchase_detail_id":"pd-1"}]');
    });

    test('明細が見つからない: 種類つきの失敗(対象なし)。登録は呼ばない', () async {
      final link = _FakeLink({'ReturnOrderDetailContextPageRead': (_) => {'allTransOrderDetails': {'nodes': []}}});
      await expectLater(
        _repo(TradeSide.order, link).save(_input('none')),
        throwsA(isA<EntityFailureException>().having((e) => e.kind, 'kind', EntityFailureKind.notFound)),
      );
      expect(link.calls.where((c) => c.name == 'ReturnRegisterPageCall'), isEmpty);
    });

    test('DB の errcode: OPR02(数量・向きの誤り)は数量の項目のエラー、OPR03 は実行できない', () async {
      GraphQLError err(String code) =>
          GraphQLError(message: 'x', extensions: {'exception': {'errcode': code}});
      await expectLater(
        _repo(TradeSide.order, _link(registerError: err('OPR02'))).save(_input('od-1')),
        throwsA(isA<EntityValidationException>()),
      );
      await expectLater(
        _repo(TradeSide.order, _link(registerError: err('OPR03'))).save(_input('od-1')),
        throwsA(isA<EntityFailureException>().having((e) => e.kind, 'kind', EntityFailureKind.notAllowed)),
      );
    });
  });


  group('返品の履歴の台帳', () {
    test('ビューの行を 1 行ずつ出す。返品日の新しい順・ページ分け・絞り込みは DB へ渡す。書き込みは無い', () async {
      final base = _link();
      final link = _FakeLink({
        ...base.responses,
        // DB が返品日の新しい順に並べて返す
        'ReturnHistoryPageRead': (_) => {
          'allVReturnHistories': {
            'nodes': [
              {'transReturnDetailId': 'd-2', 'transReturnId': 'h-2', 'code': 'R-2', 'returnAt': '2026-12-10T00:00:00', 'returnKindId': 'kind-1', 'receive': false, 'stakeholderId': 'c-2', 'itemId': 'i-2', 'quantity': '5', 'replacement': false},
              {'transReturnDetailId': 'd-1', 'transReturnId': 'h-1', 'code': 'R-1', 'returnAt': '2026-12-01T00:00:00', 'returnKindId': 'kind-1', 'receive': true, 'stakeholderId': 'c-1', 'itemId': 'i-1', 'quantity': '2.00', 'replacement': true, 'reason': '不良'},
            ],
          },
        },
      });
      final client = _client(link);
      final language = LanguageCodeResolver(client);
      final kinds = [
        ReturnKindRepository(returnKindDefinition(returnKindReceiveKey), client, language, receive: true),
        ReturnKindRepository(returnKindDefinition(returnKindSendKey), client, language, receive: false),
      ];
      final repo = ReturnHistoryRepository(client, kinds);
      final rows = await repo.find(take: 10, skip: 20);
      expect(rows.map((r) => r.id), ['d-2', 'd-1']);
      final call = link.calls.firstWhere((c) => c.name == 'ReturnHistoryPageRead');
      expect(call.variables['orderBy'], ['RETURN_AT_DESC', 'TRANS_RETURN_DETAIL_ID_DESC']);
      expect(call.variables['first'], 10);
      expect(call.variables['offset'], 20);
      expect(rows.last.values['return_at'], '2026-12-01');
      expect(rows.last.values['receive'], flagOn);
      expect(rows.first.values['receive'], '');
      expect(rows.last.values['return_kind'], '不良返品');
      expect(rows.last.values['quantity'], '2');
      expect(rows.last.values['replacement'], flagOn);
      expect(rows.last.values['stakeholder'], 'c-1');
      expect(rows.last.values['reason'], '不良');
      // 絞り込み(品目・相手先・向き)は DB へ渡す
      await repo.findFiltered({'item': 'i-1', 'stakeholder': 'c-1', 'receive': flagOn}, take: 50);
      final filtered = link.calls.lastWhere((c) => c.name == 'ReturnHistoryPageRead').variables['filter'] as Map;
      expect(filtered['itemId'], {'equalTo': 'i-1'});
      expect(filtered['stakeholderId'], {'equalTo': 'c-1'});
      expect(filtered['receive'], {'equalTo': true});
      // 検索窓の文字と列の並べ替えも DB へ渡す(総件数は DB の totalCount)
      final page = await repo.query(const EntityQuery(keyword: '不良', sortKey: 'quantity', ascending: false, take: 30));
      final qv = link.calls.lastWhere((c) => c.name == 'ReturnHistoryPageRead').variables;
      expect(qv['first'], 30);
      expect(qv['orderBy'], ['QUANTITY_DESC', 'TRANS_RETURN_DETAIL_ID_DESC']);
      final words = (qv['filter'] as Map)['or'] as List;
      expect(words, [
        {'code': {'includesInsensitive': '不良'}},
        {'reason': {'includesInsensitive': '不良'}},
        {'symbol': {'includesInsensitive': '不良'}},
        {'itemSearchText': {'includesInsensitive': '不良'}},
      ]);
      expect(page.total, 2);
      await repo.query(const EntityQuery(skip: 500, take: 500));
      expect(link.calls.lastWhere((c) => c.name == 'ReturnHistoryPageRead').variables['offset'], 500);
      // DB に無い列(区分の名称など)の並べ替えは、既定のまま
      await repo.query(const EntityQuery(sortKey: 'return_kind'));
      expect(link.calls.lastWhere((c) => c.name == 'ReturnHistoryPageRead').variables['orderBy'], ['RETURN_AT_DESC', 'TRANS_RETURN_DETAIL_ID_DESC']);
      expect(returnHistoryDefinition.viewOnly, isTrue);
      expect(const TradeReturnModule().menuGroupId, 'trade_return');
      expect(() => repo.save(rows.first), throwsUnsupportedError);
    });
  });

  group('返品区分の選択肢', () {
    test('向き(receive)の boolean で絞り、日本語の名称を取り出す', () async {
      final link = _link();
      final client = _client(link);
      final repo = ReturnKindRepository(
        returnKindDefinition(returnKindReceiveKey),
        client,
        LanguageCodeResolver(client),
        receive: true,
      );
      final rows = await repo.find(take: 50);
      expect(rows.single.id, 'kind-1');
      expect(rows.single.valueOf('name'), '不良返品');
      final v = link.calls.singleWhere((c) => c.name == 'ReturnKindPageRead').variables;
      expect(v['languageCodeId'], 'ja-id');
      expect((v['filter'] as Map)['receive'], {'equalTo': true});
      expect(() => repo.remove('x'), throwsUnsupportedError);
    });
  });
}

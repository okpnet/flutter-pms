import 'dart:async';

import 'package:entity_screens/entity_screens.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graphql/client.dart';
import 'package:trade_shipping/src/graphql/shipping_operation_repositories.dart';
import 'package:trade_shipping/trade_shipping.dart';
import 'package:trade_shipping/src/entities/trade_shipping_definitions.dart';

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
    final out = r(variables);
    if (out is GraphQLError) return Stream.value(Response(errors: [out], response: const {}));
    return Stream.value(Response(data: _typed(out as Map<String, dynamic>, 'Query'), response: const {}));
  }
}

/// 生成された型の読み取りは `__typename` を必ず読むため、応答の各階層に補う。
Object? _typedValue(Object? v) => v is Map<String, dynamic> ? _typed(v, 'T') : v is List ? [for (final e in v) _typedValue(e)] : v;

Map<String, dynamic> _typed(Map<String, dynamic> m, String name) => {
  for (final e in m.entries) e.key: _typedValue(e.value),
  '__typename': m['__typename'] ?? name,
  // 一覧(nodes)には、件数・ページ情報も要る
  if (m['nodes'] is List && !m.containsKey('totalCount')) 'totalCount': (m['nodes'] as List).length,
  if (m['nodes'] is List && !m.containsKey('pageInfo')) 'pageInfo': {'hasNextPage': false, 'hasPreviousPage': false, '__typename': 'PageInfo'},
};

_FakeLink _link({GraphQLError? error}) => _FakeLink({
  'ShippingRecordRegisterPageCall': (_) =>
      error ??
      {
        'shippingRecordRegister': {
          'transShippingOrderDetailRecord': {
            'transShippingOrderDetailRecordId': 'rec-1',
            'transShippingOrderDetailId': 'sod-1',
            'shippingDate': '2026-12-25T00:00:00',
            'shippingQuantity': '3',
            'symbol': null,
          },
        },
      },
});

ShippingRecordRepository _repo(_FakeLink link) => ShippingRecordRepository(
  shipRecordDefinition,
  GraphQLClient(link: link, cache: GraphQLCache()),
);

EntityRecord _input({String qty = '3', String date = '', String remarks = ''}) => EntityRecord(
  id: '',
  values: {'target': 'sod-1', 'quantity': qty, 'date': date, 'remarks': remarks},
);

void main() {
  group('出荷実績の入力画面と行の操作', () {
    test('出荷オーダー明細の台帳に、名称(日本語・英語)つきの行の操作が足される', () {
      final catalog = EntityCatalog()
        ..register(InMemoryEntityRepository(const EntityDefinition(key: shipLineKey, fields: [])));
      for (final e in const TradeShippingModule().rowActionContributions.entries) {
        catalog.contributeRowActions(e.key, e.value);
      }
      final a = catalog.definition(shipLineKey)!.rowActions.single;
      expect(a.target, shipRecordKey);
      expect(a.labelFor('ja'), '出荷実績を登録');
      expect(a.labelFor('en'), 'Register shipment');
      expect(a.initialValues['quantity'], 'qty');
    });

    test('入力画面は追記のみ: メニューに出さず、確認つき', () {
      expect(shipRecordDefinition.inMenu, isFalse);
      expect(shipRecordDefinition.confirmSave, isTrue);
    });
  });

  group('出荷実績の登録(通信は代役)', () {
    test('数量・日付・備考を DB の関数へ渡し、作られた実績の id を返す', () async {
      final link = _link();
      final saved = await _repo(link).save(_input(date: '2026-12-25', remarks: '分納'));
      expect(saved.id, 'rec-1');
      final v = link.calls.singleWhere((c) => c.name == 'ShippingRecordRegisterPageCall').variables;
      expect(v['pShippingOrderDetailId'], 'sod-1');
      expect(v['pShippingQuantity'], '3');
      expect(v['pRemarks'], '分納');
      expect(v['pShippingDate'], isNotNull);
    });

    test('日付・備考が空のときは送らない', () async {
      final link = _link();
      await _repo(link).save(_input());
      final v = link.calls.single.variables;
      expect(v.containsKey('pShippingDate'), isFalse);
      expect(v.containsKey('pRemarks'), isFalse);
    });

    test('更新・削除はできない(追記のみ)', () async {
      final repo = _repo(_link());
      expect(() => repo.save(const EntityRecord(id: 'x', values: {})), throwsUnsupportedError);
      expect(() => repo.remove('x'), throwsUnsupportedError);
    });

    test('DB の errcode: OPR02 は数量の項目のエラー、OPR03 は実行できない', () async {
      GraphQLError err(String m) => GraphQLError(message: 'x', extensions: {'exception': {'errcode': m}});
      await expectLater(
        _repo(_link(error: err('OPR02'))).save(_input()),
        throwsA(isA<EntityValidationException>()),
      );
      await expectLater(
        _repo(_link(error: err('OPR03'))).save(_input()),
        throwsA(isA<EntityFailureException>().having((e) => e.kind, 'kind', EntityFailureKind.notAllowed)),
      );
    });
  });
}

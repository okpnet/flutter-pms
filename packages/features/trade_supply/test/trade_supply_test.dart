import 'dart:async';

import 'package:entity_operation/entity_operation.dart';
import 'package:entity_screens/entity_screens.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graphql/client.dart';
import 'package:trade_supply/src/entities/trade_supply_definitions.dart';
import 'package:trade_supply/src/graphql/supply_operation_repositories.dart';
import 'package:trade_supply/src/graphql/supply_receive_repositories.dart';
import 'package:trade_supply/trade_supply.dart';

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

_FakeLink _link({GraphQLError? registerError}) => _FakeLink({
  'SupplyOrderDetailContextPageRead': (_) => {
    'allTransOrderDetails': {
      'nodes': [
        {'transOrderDetailId': 'od-1', 'transOrderId': 'o-1', 'itemId': 'item-1'},
      ],
    },
  },
  'SupplyOrderContextPageRead': (_) => {
    'allTransOrders': {
      'nodes': [
        {'transOrderId': 'o-1', 'stakeholderId': 'cust-1'},
      ],
    },
  },
  'SupplyPurchaseDetailContextPageRead': (_) => {
    'allTransPurchaseDetails': {
      'nodes': [
        {'transPurchaseDetailId': 'pd-1', 'transPurchaseId': 'p-1', 'itemId': 'item-2'},
      ],
    },
  },
  'SupplyPurchaseContextPageRead': (_) => {
    'allTransPurchases': {
      'nodes': [
        {'transPurchaseId': 'p-1', 'stakeholderId': 'sup-1'},
      ],
    },
  },
  'SupplyRegisterPageCall': (_) =>
      registerError ??
      {
        'supplyRegister': {
          'transSupply': {
            'transSupplyId': 'sup-id-1',
            'code': null,
            'supplyAt': null,
            'stakeholderId': 'cust-1',
            'receive': true,
            'counterpartOwns': true,
            'companyOwns': false,
            'transOrderId': null,
            'transPurchaseId': null,
            'symbol': null,
          },
        },
      },
});

SupplyRegisterRepository _repo(TradeSide side, _FakeLink link) {
  final client = GraphQLClient(link: link, cache: GraphQLCache());
  return SupplyRegisterRepository(
    supplyOperationDefinition(side),
    side,
    client,
    SupplyContextReader(client),
  );
}

EntityRecord _input(String target, SupplyScene scene, {String price = '', String date = '', String lot = '', String complaint = '', String container = ''}) => EntityRecord(
  id: '',
  values: {'target': target, 'scene': scene.label, 'quantity': '5', 'unit_price': price, 'scheduled_at': date, 'reason': '', 'lot': lot, 'complaint': complaint, 'container': container},
);

void main() {
  group('場面', () {
    test('側ごとに選べる場面が決まり、boolean の組になる(両方の所有は無い)', () {
      expect(SupplyScene.of(TradeSide.order), [
        SupplyScene.customerSupplyPlan,
        SupplyScene.returnToCustomer,
        SupplyScene.transferToCompany,
      ]);
      expect(SupplyScene.of(TradeSide.purchase), [
        SupplyScene.freeToSupplier,
        SupplyScene.paidToSupplier,
        SupplyScene.handoverFree,
        SupplyScene.handoverPaid,
        SupplyScene.returnFromSupplier,
        SupplyScene.switchToPaid,
      ]);
      // ロットが要る場面と、予定だけの場面(ロットを指定しない)
      expect(SupplyScene.values.where((s) => s.needsLot).map((s) => s.name), [
        'returnToCustomer',
        'transferToCompany',
        'handoverFree',
        'handoverPaid',
        'returnFromSupplier',
        'switchToPaid',
      ]);
      expect(SupplyScene.values.where((s) => s.needsComplaint), [SupplyScene.switchToPaid]);
      // ルートの CLAUDE.md の表
      expect([SupplyScene.returnToCustomer.receive, SupplyScene.returnToCustomer.counterpartOwns, SupplyScene.returnToCustomer.companyOwns], [false, false, false]);
      expect([SupplyScene.transferToCompany.receive, SupplyScene.transferToCompany.counterpartOwns, SupplyScene.transferToCompany.companyOwns], [false, false, true]);
      expect([SupplyScene.returnFromSupplier.receive, SupplyScene.returnFromSupplier.counterpartOwns, SupplyScene.returnFromSupplier.companyOwns], [true, false, false]);
      expect([SupplyScene.switchToPaid.receive, SupplyScene.switchToPaid.counterpartOwns, SupplyScene.switchToPaid.companyOwns], [false, true, false]);
      for (final s in SupplyScene.values) {
        expect(s.counterpartOwns && s.companyOwns, isFalse, reason: s.name);
        expect(SupplyScene.byLabel(s.label), s);
      }
      expect(SupplyScene.customerSupplyPlan.receive, isTrue);
      expect(SupplyScene.freeToSupplier.counterpartOwns, isFalse);
      expect(SupplyScene.paidToSupplier.counterpartOwns, isTrue);
      expect(SupplyScene.byLabel('無い場面'), isNull);
    });
  });

  group('定義', () {
    test('操作の実体は側ごとに 1 つ。場面の選択肢は側ごと', () {
      expect(tradeSupplyDefinitions.map((d) => d.key), ['actordersupply', 'actpursupply', 'supplylot', 'actordersupplyreceive', 'supplyreceivable']);
      expect(supplyOperationKeyOf(TradeSide.purchase), 'actpursupply');
      final order = tradeSupplyDefinitions.first;
      expect(order.field('scene')!.options, hasLength(3));
      expect(tradeSupplyDefinitions[1].field('scene')!.options, hasLength(6));
      // ロットは、同じ画面の品目で絞って選ぶ
      final lot = order.field('lot')!;
      expect([lot.reference, lot.picker, lot.pickFilter], ['supplylot', true, {'item': 'item'}]);
      expect(tradeSupplyDefinitions[2].viewOnly, isTrue);
      // 受入・検品の入力画面は、同じ受注明細の、未受入が残っている支給明細だけを選ばせる
      final receive = tradeSupplyDefinitions[3].field('supply_detail')!;
      expect([receive.reference, receive.picker, receive.pickFilter], ['supplyreceivable', true, {'order_detail': 'target'}]);
      expect(order.inMenu, isFalse);
    });

    test('機能が登録簿へ足す行の操作: 受注明細・発注明細に、名称(日本語・英語)つきで出る', () {
      const module = TradeSupplyModule();
      final catalog = EntityCatalog()
        ..register(InMemoryEntityRepository(const EntityDefinition(key: 'orderdetail', fields: [])))
        ..register(InMemoryEntityRepository(const EntityDefinition(key: 'purdetail', fields: [])));
      for (final e in module.rowActionContributions.entries) {
        catalog.contributeRowActions(e.key, e.value);
      }
      final actions = catalog.definition('orderdetail')!.rowActions;
      expect(actions.map((a) => a.target), ['actordersupply', 'actordersupplyreceive']);
      expect(actions.last.labelFor('ja'), '支給の受入・検品');
      expect(actions.last.initialValues['item'], 'item_id');
      final a = actions.first;
      expect(a.labelFor('ja'), '支給予定');
      expect(a.labelFor('en'), 'Supply plan');
      expect(a.visibleFor(const EntityRecord(id: 'x', values: {'cancel_closed': flagOn})), isFalse);
      expect(catalog.definition('purdetail')!.rowActions.single.target, 'actpursupply');
    });
  });

  group('支給の登録(通信は代役)', () {
    test('受注側: 顧客から受ける予定。受け取り・相手先の所有の boolean と、受注側の明細で送る', () async {
      final link = _link();
      final saved = await _repo(TradeSide.order, link).save(_input('od-1', SupplyScene.customerSupplyPlan, date: '2026-12-31'));
      expect(saved.id, 'sup-id-1');
      final v = link.calls.singleWhere((c) => c.name == 'SupplyRegisterPageCall').variables;
      expect(v['pStakeholderId'], 'cust-1');
      expect([v['pReceive'], v['pCounterpartOwns'], v['pCompanyOwns']], [true, true, false]);
      expect(v['pOrderId'], 'o-1');
      expect(v.containsKey('pPurchaseId'), isFalse);
      expect(v['pDetails'], '[{"item_id":"item-1","quantity":"5","scheduled_at":"2026-12-31T00:00:00","order_detail_id":"od-1"}]');
      // 充てる資材計画を選ぶと、resource_plan_id で送る(MRP が支給予定として数える)
      link.calls.clear();
      await _repo(TradeSide.order, link).save(const EntityRecord(id: '', values: {'target': 'od-1', 'scene': '顧客から支給を受ける(予定)', 'quantity': '5', 'resource_plan': 'rp-1'}));
      expect(link.calls.singleWhere((c) => c.name == 'SupplyRegisterPageCall').variables['pDetails'], contains('"resource_plan_id":"rp-1"'));
    });

    test('発注側: 有償で渡す予定は、単価つき。相手先の所有が true。無償は false', () async {
      final link = _link();
      await _repo(TradeSide.purchase, link).save(_input('pd-1', SupplyScene.paidToSupplier, price: '120'));
      await _repo(TradeSide.purchase, link).save(_input('pd-1', SupplyScene.freeToSupplier));
      final calls = link.calls.where((c) => c.name == 'SupplyRegisterPageCall').toList();
      expect([calls[0].variables['pReceive'], calls[0].variables['pCounterpartOwns']], [false, true]);
      expect(calls[0].variables['pPurchaseId'], 'p-1');
      expect(calls[0].variables['pDetails'], '[{"item_id":"item-2","quantity":"5","unit_price":"120","purchase_detail_id":"pd-1"}]');
      expect(calls[1].variables['pCounterpartOwns'], isFalse);
      expect(calls[1].variables['pDetails'], '[{"item_id":"item-2","quantity":"5","purchase_detail_id":"pd-1"}]');
    });

    test('ロットを選ぶ場面: 選んだロットを lot_id で送る(顧客へ返す)', () async {
      final link = _link();
      await _repo(TradeSide.order, link).save(_input('od-1', SupplyScene.returnToCustomer, lot: 'lot-1'));
      final v = link.calls.singleWhere((c) => c.name == 'SupplyRegisterPageCall').variables;
      expect([v['pReceive'], v['pCounterpartOwns'], v['pCompanyOwns']], [false, false, false]);
      expect(v['pDetails'], '[{"item_id":"item-1","quantity":"5","lot_id":"lot-1","order_detail_id":"od-1"}]');
      expect(v.containsKey('pComplaintId'), isFalse);
    });

    test('返却不要(譲渡)は company_owns、発注先から戻るは receive で、ロットをつなぐ', () async {
      final link = _link();
      await _repo(TradeSide.order, link).save(_input('od-1', SupplyScene.transferToCompany, lot: 'lot-2'));
      await _repo(TradeSide.purchase, link).save(_input('pd-1', SupplyScene.returnFromSupplier, lot: 'lot-3'));
      final calls = link.calls.where((c) => c.name == 'SupplyRegisterPageCall').toList();
      expect([calls[0].variables['pReceive'], calls[0].variables['pCompanyOwns']], [false, true]);
      expect(calls[0].variables['pDetails'], contains('"lot_id":"lot-2"'));
      expect([calls[1].variables['pReceive'], calls[1].variables['pCompanyOwns']], [true, false]);
      expect(calls[1].variables['pDetails'], contains('"lot_id":"lot-3"'));
    });

    test('発注先へ実際に渡す: ロットと、移すコンテナ(container_id)を送る。コンテナが無いとエラー', () async {
      final link = _link();
      await _repo(TradeSide.purchase, link).save(_input('pd-1', SupplyScene.handoverPaid, price: '80', lot: 'lot-5', container: 'c-9'));
      final v = link.calls.singleWhere((c) => c.name == 'SupplyRegisterPageCall').variables;
      expect([v['pReceive'], v['pCounterpartOwns'], v['pCompanyOwns']], [false, true, false]);
      expect(v['pDetails'], contains('"lot_id":"lot-5","container_id":"c-9"'));
      link.calls.clear();
      await expectLater(
        _repo(TradeSide.purchase, link).save(_input('pd-1', SupplyScene.handoverFree, lot: 'lot-5')),
        throwsA(isA<EntityValidationException>().having((e) => e.errors, 'errors', {'container': EntityFieldError.required})),
      );
      expect(link.calls, isEmpty);
    });

    test('無償 → 有償の切り替えは、起因の異常(pComplaintId)を送る', () async {
      final link = _link();
      await _repo(TradeSide.purchase, link).save(_input('pd-1', SupplyScene.switchToPaid, price: '90', lot: 'lot-4', complaint: 'cmp-1'));
      final v = link.calls.singleWhere((c) => c.name == 'SupplyRegisterPageCall').variables;
      expect(v['pComplaintId'], 'cmp-1');
      expect([v['pReceive'], v['pCounterpartOwns'], v['pCompanyOwns']], [false, true, false]);
      expect(v['pDetails'], contains('"unit_price":"90"'));
    });

    test('ロット・異常が要る場面で選んでいないと、その項目のエラー。DB は呼ばない', () async {
      final link = _link();
      await expectLater(
        _repo(TradeSide.order, link).save(_input('od-1', SupplyScene.returnToCustomer)),
        throwsA(isA<EntityValidationException>().having((e) => e.errors, 'errors', {'lot': EntityFieldError.required})),
      );
      await expectLater(
        _repo(TradeSide.purchase, link).save(_input('pd-1', SupplyScene.switchToPaid, lot: 'lot-4')),
        throwsA(isA<EntityValidationException>().having((e) => e.errors, 'errors', {'complaint': EntityFieldError.required})),
      );
      expect(link.calls, isEmpty);
    });

    test('ロットの取得元: 品目・数量・仮止め・社外の所有を、ビューの列のまま写す', () async {
      final link = _FakeLink({
        'SupplyLotPageRead': (_) => {
          'allVVisiterValuations': {
            'nodes': [
              {'transVisiterId': 'lot-1', 'symbol': 'S-1', 'itemId': 'item-1', 'itemCode': 'MT-FLOUR', 'quantity': '300.00', 'held': true, 'externalOwned': true, 'transferred': false, 'evaluated': false},
            ],
          },
        },
      });
      final repo = SupplyLotRepository(GraphQLClient(link: link, cache: GraphQLCache()));
      final r = (await repo.find(take: 10)).single;
      expect(r.id, 'lot-1');
      expect(r.values, {'symbol': 'S-1', 'item': 'item-1', 'quantity': '300', 'held': flagOn, 'external_owned': flagOn, 'transferred': ''});
      expect((await repo.findById('lot-1'))!.id, 'lot-1');
      expect(link.calls.last.variables['filter'], isNotNull);
      expect(() => repo.save(r), throwsUnsupportedError);
    });

    test('顧客支給の受入・検品: 合格・不合格を、支給明細・入庫先つきで送る', () async {
      final link = _FakeLink({
        'SupplyReceivePageCall': (_) => {
          'supplyReceive': {
            'results': [
              {'passVisiterId': 'lot-p', 'failVisiterId': 'lot-f', 'complaintId': 'cmp-1'},
            ],
          },
        },
      });
      final repo = SupplyReceiveRepository(GraphQLClient(link: link, cache: GraphQLCache()));
      final saved = await repo.save(const EntityRecord(id: '', values: {
        'target': 'od-1', 'supply_detail': 'sd-1', 'pass_quantity': '60', 'container': 'c-1',
        'fail_quantity': '10', 'fail_container': 'c-2', 'reason': '異物',
      }));
      expect(saved.id, 'lot-p');
      final v = link.calls.single.variables;
      expect(v['pSupplyDetailId'], 'sd-1');
      expect([v['pPassQty'], v['pContainerId'], v['pFailQty'], v['pFailContainerId'], v['pReason']], ['60', 'c-1', '10', 'c-2', '異物']);
    });

    test('受入・検品: 合格だけのときは不合格の項目を送らない。足りない項目は、その項目のエラー(DB は呼ばない)', () async {
      final link = _FakeLink({
        'SupplyReceivePageCall': (_) => {
          'supplyReceive': {
            'results': [
              {'passVisiterId': 'lot-p', 'failVisiterId': null, 'complaintId': null},
            ],
          },
        },
      });
      final repo = SupplyReceiveRepository(GraphQLClient(link: link, cache: GraphQLCache()));
      await repo.save(const EntityRecord(id: '', values: {'supply_detail': 'sd-1', 'pass_quantity': '5', 'container': 'c-1'}));
      final v = link.calls.single.variables;
      expect(v.containsKey('pFailQty'), isFalse);
      expect(v.containsKey('pReason'), isFalse);
      link.calls.clear();
      Future<Map<String, EntityFieldError>> errorsOf(Map<String, String> values) async {
        try {
          await repo.save(EntityRecord(id: '', values: values));
        } on EntityValidationException catch (e) {
          return e.errors;
        }
        return {};
      }
      expect(await errorsOf({'pass_quantity': '5', 'container': 'c-1'}), {'supply_detail': EntityFieldError.required});
      expect(await errorsOf({'supply_detail': 'sd-1'}), {'pass_quantity': EntityFieldError.notAboveMinimum});
      expect(await errorsOf({'supply_detail': 'sd-1', 'pass_quantity': '5'}), {'container': EntityFieldError.required});
      expect(await errorsOf({'supply_detail': 'sd-1', 'fail_quantity': '2'}), {
        'fail_container': EntityFieldError.required,
        'reason': EntityFieldError.required,
      });
      expect(link.calls, isEmpty);
    });

    test('受入・検品: DB の OPR02(未受入を超える)は、合格の数量のエラー', () async {
      final link = _FakeLink({
        'SupplyReceivePageCall': (_) => GraphQLError(message: 'x', extensions: {'exception': {'errcode': 'OPR02'}}),
      });
      final repo = SupplyReceiveRepository(GraphQLClient(link: link, cache: GraphQLCache()));
      await expectLater(
        repo.save(const EntityRecord(id: '', values: {'supply_detail': 'sd-1', 'pass_quantity': '999', 'container': 'c-1'})),
        throwsA(isA<EntityValidationException>().having((e) => e.errors.keys, 'keys', ['pass_quantity'])),
      );
    });

    test('受け入れられる支給明細の取得元: 受け取る支給で未受入が残るものを、ビューの列のまま写す', () async {
      final link = _FakeLink({
        'SupplyDetailBalancePageRead': (_) => {
          'allVSupplyDetailBalances': {
            'nodes': [
              {'transSupplyDetailId': 'sd-1', 'symbol': 'S-1', 'itemId': 'item-1', 'transOrderDetailId': 'od-1', 'scheduledAt': '2027-01-15T00:00:00', 'quantity': '300.00', 'linkedLotQuantity': '0', 'remainingQuantity': '300.00'},
            ],
          },
        },
      });
      final repo = SupplyReceivableRepository(GraphQLClient(link: link, cache: GraphQLCache()));
      final r = (await repo.find(take: 10)).single;
      expect(r.id, 'sd-1');
      expect(r.values['order_detail'], 'od-1');
      expect(r.values['scheduled_at'], '2027-01-15');
      expect([r.values['quantity'], r.values['linked_lot_quantity'], r.values['remaining_quantity']], ['300', '0', '300']);
      final filter = link.calls.single.variables['filter'] as Map;
      expect(filter['receive'], isNotNull);
      expect(filter['remainingQuantity'], isNotNull);
      expect(() => repo.save(r), throwsUnsupportedError);
    });

    test('別の側の場面・知らない場面は、場面の項目のエラー。DB は呼ばない', () async {
      final link = _link();
      await expectLater(
        _repo(TradeSide.order, link).save(_input('od-1', SupplyScene.freeToSupplier)),
        throwsA(isA<EntityValidationException>()),
      );
      expect(link.calls, isEmpty);
    });

    test('DB の errcode: OPR03 は実行できない。明細が無いときは対象なし', () async {
      GraphQLError err(String code) => GraphQLError(message: 'x', extensions: {'exception': {'errcode': code}});
      await expectLater(
        _repo(TradeSide.order, _link(registerError: err('OPR03'))).save(_input('od-1', SupplyScene.customerSupplyPlan)),
        throwsA(isA<EntityFailureException>().having((e) => e.kind, 'kind', EntityFailureKind.notAllowed)),
      );
      final none = _FakeLink({'SupplyOrderDetailContextPageRead': (_) => {'allTransOrderDetails': {'nodes': []}}});
      await expectLater(
        _repo(TradeSide.order, none).save(_input('x', SupplyScene.customerSupplyPlan)),
        throwsA(isA<EntityFailureException>().having((e) => e.kind, 'kind', EntityFailureKind.notFound)),
      );
    });
  });
}

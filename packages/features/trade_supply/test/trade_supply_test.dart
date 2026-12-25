import 'dart:async';

import 'package:entity_operation/entity_operation.dart';
import 'package:entity_screens/entity_screens.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graphql/client.dart';
import 'package:trade_supply/src/entities/trade_supply_definitions.dart';
import 'package:trade_supply/src/entities/supply_history_definition.dart';
import 'package:trade_supply/src/entities/supply_inspect_definitions.dart';
import 'package:trade_supply/src/graphql/supply_inspect_repositories.dart';
import 'package:trade_supply/src/graphql/supply_history_repository.dart';
import 'package:trade_supply/src/graphql/supply_operation_repositories.dart';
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
  group('顧客支給の 2 段階の受入(通信は代役)', () {
    _FakeLink link() => _FakeLink({
      'SupplyReceiveHoldPageCall': (_) => {
        'supplyReceiveHold': {'transVisiter': {'transVisiterId': 'lot-1', 'symbol': 'L1'}},
      },
      'SupplyInspectablePageRead': (_) => {
        'allVSupplyInspectables': {
          'nodes': [
            {
              'transVisiterId': 'lot-1',
              'symbol': 'L1',
              'itemId': 'item-1',
              'quantity': '40.00',
              'transOrderDetailId': 'od-1',
            },
          ],
        },
      },
      'SupplyInspectPageCall': (_) => {
        'supplyInspect': {
          'results': [
            {'passVisiterId': 'lot-1', 'failVisiterId': 'lot-2', 'complaintId': 'c-1'},
          ],
        },
      },
    });

    EntityRecord hold({String qty = '40', String container = 'c-1', String detail = 'sd-1'}) => EntityRecord(
      id: '',
      values: {'target': 'od-1', 'supply_detail': detail, 'quantity': qty, 'container': container, 'remarks': ''},
    );
    EntityRecord inspect({String lot = 'lot-1', String pass = '30', String reason = '異物'}) => EntityRecord(
      id: '',
      values: {'target': 'od-1', 'lot': lot, 'pass_quantity': pass, 'reason': reason},
    );
    Future<void> fieldError(Future<Object?> f, String key, EntityFieldError e) => expectLater(
      f,
      throwsA(isA<EntityValidationException>().having((x) => x.errors[key], key, e)),
    );

    test('定義: 受注明細の行の操作に「受入(検品の前)」「検品」が足される。入力画面はメニューに出さない', () {
      final catalog = EntityCatalog()..register(InMemoryEntityRepository(const EntityDefinition(key: 'orderdetail', fields: [])));
      for (final e in const TradeSupplyModule().rowActionContributions.entries) {
        catalog.contributeRowActions(e.key, e.value);
      }
      final keys = catalog.definition('orderdetail')!.rowActions.map((a) => a.key);
      expect(keys, containsAll(['do_order_supplyhold', 'do_order_supplyinspect']));
      expect([supplyHoldDefinition.inMenu, supplyInspectDefinition.inMenu, supplyInspectableDefinition.inMenu], [false, false, false]);
      expect(supplyInspectDefinition.field('lot')!.pickFilter, {'order_detail': 'target'});
    });

    test('受入: 数量・入庫先を DB の関数へ渡す(仮止めの入庫)。不正な入力は DB へ送らない', () async {
      final l = link();
      final repo = SupplyReceiveHoldRepository(GraphQLClient(link: l, cache: GraphQLCache()));
      final saved = await repo.save(hold());
      expect(saved.id, 'lot-1');
      final v = l.calls.singleWhere((c) => c.name == 'SupplyReceiveHoldPageCall').variables;
      expect([v['pSupplyDetailId'], v['pQty'], v['pContainerId']], ['sd-1', '40', 'c-1']);
      l.calls.clear();
      await fieldError(repo.save(hold(qty: '0')), 'quantity', EntityFieldError.notAboveMinimum);
      await fieldError(repo.save(hold(container: '')), 'container', EntityFieldError.required);
      await fieldError(repo.save(hold(detail: '')), 'supply_detail', EntityFieldError.required);
      expect(l.calls, isEmpty);
    });

    test('検品: ロットの数量(検品待ちのビュー)と合格の数量から、不合格の理由の要否を決める', () async {
      final l = link();
      final client = GraphQLClient(link: l, cache: GraphQLCache());
      final lots = SupplyInspectableRepository(client);
      final repo = SupplyInspectRepository(client, lots);
      expect((await repo.save(inspect())).id, 'lot-1');
      final v = l.calls.singleWhere((c) => c.name == 'SupplyInspectPageCall').variables;
      expect([v['pVisiterId'], v['pPassQty'], v['pReason']], ['lot-1', '30', '異物']);
      // 全部合格なら理由は要らない(送らない)
      l.calls.clear();
      await repo.save(inspect(pass: '40', reason: ''));
      expect(l.calls.singleWhere((c) => c.name == 'SupplyInspectPageCall').variables.containsKey('pReason'), isFalse);
      // 不正な入力は DB へ送らない
      l.calls.clear();
      await fieldError(repo.save(inspect(pass: '41')), 'pass_quantity', EntityFieldError.aboveMaximum);
      await fieldError(repo.save(inspect(pass: '-1')), 'pass_quantity', EntityFieldError.belowMinimum);
      await fieldError(repo.save(inspect(pass: '')), 'pass_quantity', EntityFieldError.required);
      await fieldError(repo.save(inspect(pass: '10', reason: '')), 'reason', EntityFieldError.required);
      await fieldError(repo.save(inspect(lot: '')), 'lot', EntityFieldError.required);
      expect(l.calls.where((c) => c.name == 'SupplyInspectPageCall'), isEmpty);
    });

    test('検品待ちのロットの取得元: ビューの列を写す。書き込みは無い', () async {
      final repo = SupplyInspectableRepository(GraphQLClient(link: link(), cache: GraphQLCache()));
      final r = (await repo.find(take: 10)).single;
      expect(r.values, {'symbol': 'L1', 'item': 'item-1', 'quantity': '40', 'order_detail': 'od-1'});
      expect(() => repo.save(r), throwsUnsupportedError);
    });
  });

  test('支給の履歴の台帳: ビューの列を写す(boolean・数量・請求額)。読み取り専用でメニューに出る', () async {
    final link = _FakeLink({
      'SupplyDetailBalancePageRead': (_) => {
        'allVSupplyDetailBalances': {
          'nodes': [
            {
              'transSupplyDetailId': 'sd-1',
              'symbol': 'SP1',
              'stakeholderId': 'sup-1',
              'receive': false,
              'counterpartOwns': true,
              'companyOwns': false,
              'paidSupply': true,
              'paidBySwitch': false,
              'unitPrice': '80.00',
              'paidAmount': '8000.00',
              'itemId': 'item-1',
              'transPurchaseDetailId': 'pd-1',
              'scheduledAt': '2026-12-20T00:00:00',
              'quantity': '100.00',
              'linkedLotQuantity': '100.00',
              'remainingQuantity': '0.00',
              'currentQuantity': '100.00',
            },
          ],
        },
      },
    });
    final repo = SupplyHistoryRepository(GraphQLClient(link: link, cache: GraphQLCache()));
    final r = (await repo.find(take: 10)).single;
    expect(r.id, 'sd-1');
    expect(r.values['scheduled_at'], '2026-12-20');
    expect(r.values['stakeholder'], 'sup-1');
    expect([r.values['receive'], r.values['counterpart_owns'], r.values['paid_supply']], ['', flagOn, flagOn]);
    expect([r.values['quantity'], r.values['remaining_quantity'], r.values['current_quantity']], ['100', '0', '100']);
    expect([r.values['unit_price'], r.values['paid_amount'], r.values['purchase_detail']], ['80', '8000', 'pd-1']);
    expect(supplyHistoryDefinition.viewOnly, isTrue);
    expect(const TradeSupplyModule().menuGroupId, 'trade_supply');
    expect(() => repo.save(r), throwsUnsupportedError);
    expect(() => repo.remove('sd-1'), throwsUnsupportedError);

    // 検索窓の文字・列の並べ替え・続きの行・絞り込みは DB へ渡し、全件数を受ける
    final page = await repo.query(const EntityQuery(keyword: 'SP', sortKey: 'remaining_quantity', skip: 500, take: 500, filter: {'item': 'i-1'}));
    expect(page.total, 1);
    final v = link.calls.last.variables;
    expect(v['offset'], 500);
    expect(v['orderBy'], ['REMAINING_QUANTITY_ASC', 'TRANS_SUPPLY_DETAIL_ID_DESC']);
    expect((v['filter'] as Map)['or'], [
      {'symbol': {'includesInsensitive': 'SP'}},
      {'itemSearchText': {'includesInsensitive': 'SP'}},
    ]);
    expect((v['filter'] as Map)['itemId'], {'equalTo': 'i-1'});
  });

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
      expect(tradeSupplyDefinitions.map((d) => d.key), ['actordersupply', 'actpursupply', 'actordersupplyreceive', 'supplyreceivable', 'actordersupplyhold', 'actordersupplyinspect', 'supplyinspectable', 'supplyhistory']);
      expect(supplyOperationKeyOf(TradeSide.purchase), 'actpursupply');
      final order = tradeSupplyDefinitions.first;
      expect(order.field('scene')!.options, hasLength(3));
      expect(tradeSupplyDefinitions[1].field('scene')!.options, hasLength(6));
      // ロットは、同じ画面の品目で絞って選ぶ
      final lot = order.field('lot')!;
      expect([lot.reference, lot.picker, lot.pickFilter], ['lotvalpick', true, {'item': 'item'}]);
      // 受入・検品の入力画面は、同じ受注明細の、未受入が残っている支給明細だけを選ばせる
      final receive = tradeSupplyDefinitions[2].field('supply_detail')!;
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
      expect(actions.map((a) => a.target), ['actordersupply', 'actordersupplyreceive', 'actordersupplyhold', 'actordersupplyinspect']);
      final receive = actions[1];
      expect(receive.labelFor('ja'), '支給の受入・検品');
      expect(receive.initialValues['item'], 'item_id');
      expect(actions[2].labelFor('ja'), '支給の受入(検品の前)');
      expect(actions[3].labelFor('ja'), '支給の検品');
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

  test('場面の選択肢は、言語ごとの表示の文(日本語・英語)を持つ。値は日本語のまま', () {
    for (final s in SupplyScene.values) {
      expect(s.labelEn, isNotEmpty);
      expect(s.labelEn, isNot(s.label));
    }
    final scene = supplyOperationDefinition(TradeSide.order).fields.firstWhere((f) => f.key == 'scene');
    final first = scene.options.first;
    expect(scene.optionLabel(first, 'ja'), first);
    expect(scene.optionLabel(first, 'en'), SupplyScene.byLabel(first)!.labelEn);
  });
}

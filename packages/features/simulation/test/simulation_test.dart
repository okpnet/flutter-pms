import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screen_mvvm/screen_mvvm.dart';
import 'package:simulation/simulation.dart';
import 'package:simulation/src/simulation_labels.dart';
import 'package:simulation/src/simulation_view.dart';

Map<String, Object?> sampleSnapshot() {
  final days = <Map<String, Object?>>[];
  for (var i = 0; i < 14; i++) {
    final d = DateTime.utc(2026, 12, 21 + i);
    final off = d.weekday >= 6;
    days.add({
      'equipment_id': 'E1',
      'work_date': d.toIso8601String().substring(0, 10),
      'start_time': '08:00:00',
      'work_hours': off ? 0 : 8,
      'holiday': off,
    });
  }
  return {
    'generated_at': '2026-12-21T07:00:00+09:00',
    'horizon_days': 14,
    'settings': <String, Object?>{},
    'candidate': [],
    'equipment': [
      {'equipment_id': 'E1', 'equipment_code': 'EQ-1'}
    ],
    'equipment_day': days,
    'item_route': [
      {
        'item_id': 'A',
        'item_code': 'ITEM-A',
        'sequence': 1,
        'task_id': 'T1',
        'standard_hours': 10,
        'equipment_ids': ['E1'],
        'outsourceable': false,
        'fully_outsourced': false,
      }
    ],
    'item_bom': [],
    'item_supplier': [],
    'open_order': [
      {
        'trans_order_detail_id': 'O1',
        'symbol': 'O-1',
        'item_id': 'A',
        'customer_id': 'C0000001-0000-0000-0000-000000000000',
        'open_quantity': 1,
        'stop': false,
        'due_at': '2026-12-23T00:00:00',
      }
    ],
    'plan': [],
    'wip': [],
    'supply': [],
    'calibration': {'task': [], 'supplier': [], 'arrival': [], 'cancel': [], 'equipment': []},
  };
}

void main() {
  test('条件を読み込むと、候補なしの結果が出る', () async {
    final vm = SimulationViewModel(gateway: SampleSimulationGateway(sampleSnapshot()));
    await vm.reload.execute();
    expect(vm.loaded, isTrue);
    expect(vm.items.single.code, 'ITEM-A');
    expect(vm.result!.jobs.single.isLate, isFalse);
    expect(vm.loadSeries, isNotEmpty);
  });

  test('特急の候補を入れると、既存の受注の余裕が減る', () async {
    final vm = SimulationViewModel(gateway: SampleSimulationGateway(sampleSnapshot()));
    await vm.reload.execute();
    vm.addCandidate();
    vm.candidates.single
      ..express = true
      ..desiredDue = DateTime.utc(2026, 12, 22);
    await vm.run.execute();
    expect(vm.result!.candidates.single.express, isTrue);
    final o1 = vm.result!.jobs.firstWhere((j) => j.id == 'O1');
    expect(o1.isLate, isTrue);
    expect(vm.baselineSlackDays('O1')! > o1.slackDays!, isTrue);
  });

  test('設定の入力(移動時間)が結果に反映される', () async {
    final vm = SimulationViewModel(gateway: SampleSimulationGateway(sampleSnapshot()));
    await vm.reload.execute();
    final before = vm.result!.jobs.single.completionAt;
    vm.transferHours = 5;
    await vm.run.execute();
    expect(vm.result!.jobs.single.completionAt.difference(before), const Duration(hours: 5));
  });

  test('数量が 0 以下なら、入力の不備として止める', () async {
    final vm = SimulationViewModel(gateway: SampleSimulationGateway(sampleSnapshot()));
    await vm.reload.execute();
    vm.addCandidate();
    vm.candidates.single.quantity = 0;
    await vm.run.execute();
    expect((vm.run.lastError as SimulationInputException).kind, SimulationInputError.badQuantity);
  });

  test('MRP の事前検証: 顧客・納期が無ければ止め、あれば件数を出す', () async {
    final vm = SimulationViewModel(gateway: SampleSimulationGateway(sampleSnapshot(), preview: {
      'suggestion': [1, 2],
      'pegging': [1],
      'load': [],
      'rolled_back': true,
    }));
    await vm.reload.execute();
    vm.addCandidate();
    await vm.mrpPreview.execute();
    expect((vm.mrpPreview.lastError as SimulationInputException).kind, SimulationInputError.noDue);
    vm.candidates.single.desiredDue = DateTime.utc(2026, 12, 30);
    await vm.mrpPreview.execute();
    expect(vm.mrpSummary!.suggestions, 2);
    expect(vm.mrpSummary!.rolledBack, isTrue);
  });

  test('結果を保存すると、履歴に出る(追記のみ)', () async {
    final vm = SimulationViewModel(gateway: SampleSimulationGateway(sampleSnapshot()));
    await vm.reload.execute();
    expect(vm.save.canExecute, isTrue);
    vm.remarks = '試算';
    vm.addCandidate();
    vm.candidates.single.express = true;
    await vm.run.execute();
    await vm.save.execute();
    await vm.save.execute();
    expect(vm.history.length, 2);
    expect(vm.history.first.remarks, '試算');
    expect(vm.history.first.summary['candidates'], 1);
    expect(vm.history.first.answerDue, isNotNull);
  });

  test('見積: 候補から登録し、受注にできる。顧客が無い・混在は止める', () async {
    final vm = SimulationViewModel(gateway: SampleSimulationGateway(sampleSnapshot()));
    await vm.reload.execute();
    expect(vm.registerQuotation.canExecute, isTrue);
    vm.addCandidate();
    vm.candidates.single.customerId = null;
    await vm.registerQuotation.execute();
    expect((vm.registerQuotation.lastError as SimulationInputException).kind, SimulationInputError.noCustomer);

    vm.candidates.single
      ..customerId = 'C1'
      ..unitPrice = 1200;
    vm.addCandidate();
    vm.candidates.last.customerId = 'C2';
    await vm.registerQuotation.execute();
    expect((vm.registerQuotation.lastError as SimulationInputException).kind, SimulationInputError.mixedCustomers);

    vm.removeCandidate(1);
    vm.remarks = '見積メモ';
    await vm.registerQuotation.execute();
    expect(vm.registerQuotation.lastError, isNull);
    expect(vm.quotations.single.ordered, isFalse);
    expect(vm.quotations.single.remarks, '見積メモ');

    await vm.orderFromQuotation(vm.quotations.single.id);
    expect(vm.quotations.single.ordered, isTrue);
    expect(vm.lastOrderNumber, isNotEmpty);
    // 受注済みは、もう一度受注にできない(エラーは ViewModel のエラーに入る)
    await vm.orderFromQuotation(vm.quotations.single.id);
    expect(vm.error, isNotNull);
  });

  test('見積: 明細の表示・失注の印・改訂(改訂元つきの新しい見積)', () async {
    final vm = SimulationViewModel(gateway: SampleSimulationGateway(sampleSnapshot()));
    await vm.reload.execute();
    vm.addCandidate();
    vm.candidates.single
      ..customerId = 'C1'
      ..unitPrice = 1200
      ..quantity = 3;
    await vm.registerQuotation.execute();
    final q = vm.quotations.single;

    await vm.showQuotationDetails(q.id);
    expect(vm.quotationDetails[q.id]!.single.quantity, 3);
    expect(vm.quotationDetails[q.id]!.single.unitPrice, 1200);
    vm.hideQuotationDetails(q.id);
    expect(vm.quotationDetails, isEmpty);

    await vm.setLost(q.id, true);
    expect(vm.quotations.single.lost, isTrue);
    await vm.setLost(q.id, false);
    expect(vm.quotations.single.lost, isFalse);

    await vm.reviseQuotation(q);
    expect(vm.reviseOf?.id, q.id);
    expect(vm.candidates.single.quantity, 3);
    expect(vm.candidates.single.unitPrice, 1200);
    expect(vm.result, isNull); // 計算し直すまで登録できない
    vm.run.execute();
    vm.candidates.single.quantity = 5;
    vm.run.execute();
    await vm.registerQuotation.execute();
    expect(vm.registerQuotation.lastError, isNull);
    expect(vm.reviseOf, isNull);
    expect(vm.quotations.length, 2);

    // 受注済みは失注にできない
    await vm.orderFromQuotation(vm.quotations.last.id);
    await vm.setLost(vm.quotations.last.id, true);
    expect(vm.error, isNotNull);
  });

  test('設定の編集: 保存すると、計算に反映される。他の節は残る。不正な値は止める', () async {
    final gw = SampleSimulationGateway(sampleSnapshot());
    await gw.saveSettings({'stamp': {'keep': true}, 'simulation': {'trials': 200}});
    final vm = SimulationViewModel(gateway: gw, canManage: true);
    await vm.reload.execute();
    await vm.loadSettings.execute();
    expect(vm.settingsDraft['trials'], 200);

    vm.setSettingNum('transferHours', 'abc');
    await vm.saveSettings.execute();
    expect((vm.saveSettings.lastError as SimulationInputException).kind, SimulationInputError.badSettings);

    vm.setSettingNum('transferHours', '4');
    vm.setSettingFlag('useDefectRate', true);
    vm.setTemplateValue('quantity', '2');
    await vm.saveSettings.execute();
    expect(vm.saveSettings.lastError, isNull);
    final saved = await gw.loadSettings();
    expect(saved['stamp'], {'keep': true});
    expect((saved['simulation'] as Map)['transferHours'], 4);
    expect((saved['simulation'] as Map)['trials'], 200);
    expect(((saved['simulation'] as Map)['futureOrderTemplate'] as Map)['quantity'], 2);

    // 空にすると、その設定は消える
    vm.setSettingNum('transferHours', '');
    expect(vm.settingNum('transferHours'), isNull);
  });

  test('設定の編集: 管理者でなければ保存できない', () async {
    final vm = SimulationViewModel(gateway: SampleSimulationGateway(sampleSnapshot()));
    await vm.reload.execute();
    expect(vm.saveSettings.canExecute, isFalse);
  });

  test('顧客の名称: 名称があれば「コード 名称」、無ければコード(ID の先頭)で出す', () async {
    final named = SimulationViewModel(
      gateway: SampleSimulationGateway(sampleSnapshot(), customers: const [
        CustomerOption(id: 'C0000001-0000-0000-0000-000000000000', code: 'C-001', name: 'デモ顧客'),
      ]),
    );
    await named.reload.execute();
    expect(named.customerLabel('C0000001-0000-0000-0000-000000000000'), 'C-001 デモ顧客');
    expect(named.customerLabel('zzzzzzzz-1'), 'zzzzzzzz');
    expect(named.customerLabel(null), '');

    final plain = SimulationViewModel(gateway: SampleSimulationGateway(sampleSnapshot()));
    await plain.reload.execute();
    expect(plain.customers.single.label, 'C0000001');

    // 見積の一覧に、顧客が入る
    named.addCandidate();
    named.candidates.single.customerId = 'C0000001-0000-0000-0000-000000000000';
    await named.registerQuotation.execute();
    expect(named.quotations.single.stakeholderId, 'C0000001-0000-0000-0000-000000000000');
  });

  testWidgets('画面: 結果の表・負荷のグラフ・前提が出る', (tester) async {
    tester.view.physicalSize = const Size(1400, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [simulationGatewayProvider.overrideWithValue(SampleSimulationGateway(sampleSnapshot()))],
      child: MaterialApp(
        home: LabelScope(
          catalog: simulationLabels(),
          child: const Scaffold(body: SimulationScreen()),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('O-1'), findsOneWidget);
    expect(find.text('Model assumptions'), findsOneWidget);
    expect(find.textContaining('Input needed'), findsWidgets);
    await tester.tap(find.text('Add candidate'));
    await tester.pumpAndSettle();
    expect(find.text('ITEM-A'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}

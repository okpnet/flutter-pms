import 'dart:convert';

import 'package:factory_sim/factory_sim.dart';
import 'package:test/test.dart';

// 2026-12-21 は月曜。設備 E1 は 08:00〜16:00(8 時間)。土日は休み。
List<Map<String, Object?>> days(String eq, {List<String> holidays = const []}) {
  final out = <Map<String, Object?>>[];
  for (var i = 0; i < 14; i++) {
    final d = DateTime.utc(2026, 12, 21 + i);
    final ds = d.toIso8601String().substring(0, 10);
    final off = d.weekday >= 6 || holidays.contains(ds);
    out.add({
      'equipment_id': eq,
      'work_date': ds,
      'start_time': '08:00:00',
      'work_hours': off ? 0 : 8,
      'holiday': off,
    });
  }
  return out;
}

Map<String, Object?> route(String item, int seq, String task, double h,
        {List<String> eqs = const ['E1'], bool out = false, double? outH}) =>
    {
      'item_id': item,
      'sequence': seq,
      'task_id': task,
      'standard_hours': h,
      'equipment_ids': eqs,
      'outsourceable': out,
      'fully_outsourced': out && eqs.isEmpty,
      'outsource_delivery_hours': outH,
    };

Map<String, Object?> order(String id, String item, double q, String due) => {
      'trans_order_detail_id': id,
      'symbol': id,
      'item_id': item,
      'open_quantity': q,
      'stop': false,
      'due_at': due,
    };

Map<String, Object?> snap({
  List<Map<String, Object?>>? routes,
  List<Map<String, Object?>> orders = const [],
  List<Map<String, Object?>> bom = const [],
  List<Map<String, Object?>> suppliers = const [],
  List<Map<String, Object?>> wip = const [],
  List<Map<String, Object?>> candidate = const [],
  List<Map<String, Object?>>? eqDays,
  Map<String, Object?> settings = const {},
}) =>
    {
      'generated_at': '2026-12-21T07:00:00+09:00',
      'horizon_days': 14,
      'settings': settings,
      'candidate': candidate,
      'equipment_day': eqDays ?? days('E1'),
      'item_route': routes ?? [route('A', 1, 'T1', 10)],
      'item_bom': bom,
      'item_supplier': suppliers,
      'open_order': orders,
      'plan': [],
      'wip': wip,
      'supply': [],
      'calibration': {'task': [], 'supplier': [], 'arrival': [], 'cancel': [], 'equipment': []},
    };

SimulationResult run(Map<String, Object?> s) => FactorySimulator(s).run();

void main() {
  test('設備 1 台・工程 1: 8 時間 + 2 時間で翌日 10:00 に終わる', () {
    final r = run(snap(orders: [order('O1', 'A', 1, '2026-12-23T00:00:00')]));
    final j = r.jobs.single;
    expect(j.completionAt, DateTime.utc(2026, 12, 22, 10));
    expect(j.slackDays, closeTo(14 / 24, 1e-9));
    expect(j.isLate, isFalse);
  });

  test('休日をまたぐ: 金曜から月曜へ進む', () {
    // 12/25(金)を休みにし、月曜起点で 10h → 12/21 8h + 12/22 2h は変わらない。
    // 工程 20h にして 12/21,22 (16h) + 12/23 4h
    final r = run(snap(
      routes: [route('A', 1, 'T1', 20)],
      eqDays: days('E1', holidays: ['2026-12-22']),
      orders: [order('O1', 'A', 1, '2026-12-30T00:00:00')],
    ));
    // 12/21 8h, 12/22 休み, 12/23 8h, 12/24 4h
    expect(r.jobs.single.completionAt, DateTime.utc(2026, 12, 24, 12));
  });

  test('移動時間は工程の後に足される', () {
    final r = run(snap(
      settings: {'transferHours': 3},
      orders: [order('O1', 'A', 1, '2026-12-30T00:00:00')],
    ));
    expect(r.jobs.single.completionAt, DateTime.utc(2026, 12, 22, 13));
    expect(r.assumptions.any((a) => a.text.contains('3.0 時間')), isTrue);
  });

  test('移動時間が未入力なら、前提に「入力が足りない」と出す', () {
    final r = run(snap(orders: [order('O1', 'A', 1, '2026-12-30T00:00:00')]));
    final a = r.assumptions.firstWhere((a) => a.text.contains('移動時間'));
    expect(a.missingInput, isTrue);
  });

  test('部品表: 子の完了後に親が始まる(2 段)', () {
    final r = run(snap(
      routes: [route('A', 1, 'T1', 4), route('B', 1, 'T2', 6)],
      bom: [
        {'parent_item_id': 'A', 'child_item_id': 'B', 'quantity': 2}
      ],
      orders: [order('O1', 'A', 1, '2026-12-30T00:00:00')],
    ));
    // B: 12/21 08:00-14:00、A: 14:00-16:00 と 12/22 08:00-10:00 → 10:00
    expect(r.jobs.single.completionAt, DateTime.utc(2026, 12, 22, 10));
    expect(r.jobs.single.criticalPath.map((p) => p.itemId), ['B', 'A']);
  });

  test('購入の子: 納期 + 受入検査の時間だけ待つ', () {
    final r = run(snap(
      routes: [route('A', 1, 'T1', 2)],
      bom: [
        {'parent_item_id': 'A', 'child_item_id': 'P', 'quantity': 1}
      ],
      suppliers: [
        {'item_id': 'P', 'supplier_id': 'S1', 'priority': 1, 'delivery_hours': 48, 'inspection_hours': 4}
      ],
      orders: [order('O1', 'A', 1, '2026-12-30T00:00:00')],
    ));
    // 12/21 07:00 + 52h = 12/23 11:00。A は 12/23 11:00-13:00
    expect(r.jobs.single.completionAt, DateTime.utc(2026, 12, 23, 13));
  });

  test('仕入先の遅れ(expected): 割合 × 日数を足す', () {
    final s = snap(
      routes: [route('A', 1, 'T1', 2)],
      bom: [
        {'parent_item_id': 'A', 'child_item_id': 'P', 'quantity': 1}
      ],
      suppliers: [
        {'item_id': 'P', 'supplier_id': 'S1', 'priority': 1, 'delivery_hours': 24, 'inspection_hours': 0}
      ],
      orders: [order('O1', 'A', 1, '2026-12-30T00:00:00')],
      settings: {'supplierDelay': 'expected'},
    );
    (s['calibration'] as Map)['supplier'] = [
      {'supplier_id': 'S1', 'late_rate': 0.5, 'late_days_mean': 2}
    ];
    // 24h + 0.5*2*24 = 48h → 12/23 07:00 → A は 12/23 08:00-10:00
    expect(run(s).jobs.single.completionAt, DateTime.utc(2026, 12, 23, 10));
  });

  test('在庫があれば作らない', () {
    final r = run(snap(
      wip: [
        {'item_id': 'A', 'quantity': 5, 'finished': true, 'held': false, 'external_owned': false}
      ],
      orders: [order('O1', 'A', 3, '2026-12-30T00:00:00')],
    ));
    expect(r.jobs.single.completionAt, DateTime.utc(2026, 12, 21, 7));
  });

  test('押さえ・社外所有・仕掛の在庫は使わない', () {
    final r = run(snap(
      wip: [
        {'item_id': 'A', 'quantity': 5, 'finished': true, 'held': true, 'external_owned': false},
        {'item_id': 'A', 'quantity': 5, 'finished': true, 'held': false, 'external_owned': true},
        {'item_id': 'A', 'quantity': 5, 'finished': false, 'held': false, 'external_owned': false},
      ],
      orders: [order('O1', 'A', 3, '2026-12-30T00:00:00')],
    ));
    expect(r.jobs.single.completionAt, DateTime.utc(2026, 12, 22, 10));
  });

  test('納期の早い順に設備を取る(後の受注は待たされる)', () {
    final r = run(snap(orders: [
      order('O2', 'A', 1, '2026-12-28T00:00:00'),
      order('O1', 'A', 1, '2026-12-23T00:00:00'),
    ]));
    final byId = {for (final j in r.jobs) j.id: j};
    expect(byId['O1']!.completionAt, DateTime.utc(2026, 12, 22, 10));
    expect(byId['O2']!.completionAt, DateTime.utc(2026, 12, 23, 12));
  });

  test('特急の候補は先頭に入り、既存の受注が遅れる', () {
    final base = snap(orders: [order('O1', 'A', 1, '2026-12-23T00:00:00')]);
    final without = run(base).jobs.single;
    expect(without.isLate, isFalse);

    final withExpress = snap(
      orders: [order('O1', 'A', 1, '2026-12-23T00:00:00')],
      candidate: [
        {'item_id': 'A', 'quantity': 1, 'express': true, 'desired_due': '2026-12-22T00:00:00'}
      ],
    );
    final r = run(withExpress);
    final cand = r.candidates.single;
    final o1 = r.jobs.firstWhere((j) => j.id == 'O1');
    expect(cand.completionAt, DateTime.utc(2026, 12, 22, 10));
    expect(o1.completionAt, DateTime.utc(2026, 12, 23, 12));
    expect(o1.isLate, isTrue);
    expect(cand.express, isTrue);
  });

  test('特急でない候補は、納期順に並ぶ', () {
    final r = run(snap(
      orders: [order('O1', 'A', 1, '2026-12-23T00:00:00')],
      candidate: [
        {'item_id': 'A', 'quantity': 1, 'express': false, 'desired_due': '2026-12-29T00:00:00'}
      ],
    ));
    expect(r.jobs.firstWhere((j) => j.id == 'O1').completionAt, DateTime.utc(2026, 12, 22, 10));
    expect(r.candidates.single.completionAt, DateTime.utc(2026, 12, 23, 12));
  });

  test('設備が 2 台なら、早く終わる方を選ぶ', () {
    final r = run(snap(
      routes: [route('A', 1, 'T1', 8, eqs: ['E1', 'E2'])],
      eqDays: [...days('E1'), ...days('E2')],
      orders: [
        order('O1', 'A', 1, '2026-12-23T00:00:00'),
        order('O2', 'A', 1, '2026-12-24T00:00:00'),
      ],
    ));
    expect(r.jobs.map((j) => j.completionAt), everyElement(DateTime.utc(2026, 12, 21, 16)));
    expect(r.jobs.map((j) => j.criticalPath.single.equipmentId).toSet(), {'E1', 'E2'});
  });

  test('作業者 1 人なら、設備が 2 台でも直列になる', () {
    final r = run(snap(
      routes: [route('A', 1, 'T1', 8, eqs: ['E1', 'E2'])],
      eqDays: [...days('E1'), ...days('E2')],
      settings: {'workers': 1},
      orders: [
        order('O1', 'A', 1, '2026-12-23T00:00:00'),
        order('O2', 'A', 1, '2026-12-24T00:00:00'),
      ],
    ));
    expect(r.jobs[0].completionAt, DateTime.utc(2026, 12, 21, 16));
    expect(r.jobs[1].completionAt, DateTime.utc(2026, 12, 22, 16));
  });

  test('外注は納期の時間で戻る', () {
    final r = run(snap(
      routes: [route('A', 1, 'T1', 2, eqs: [], out: true, outH: 72)],
      orders: [order('O1', 'A', 1, '2026-12-30T00:00:00')],
    ));
    expect(r.jobs.single.completionAt, DateTime.utc(2026, 12, 24, 7));
    expect(r.jobs.single.criticalPath.single.kind, 'outsource');
  });

  test('実績の比で作業時間が変わる', () {
    final s = snap(orders: [order('O1', 'A', 1, '2026-12-30T00:00:00')]);
    (s['calibration'] as Map)['task'] = [
      {'item_id': 'A', 'task_id': 'T1', 'record_count': 3, 'time_ratio_mean': 1.2, 'defect_rate': 0}
    ];
    expect(run(s).jobs.single.completionAt, DateTime.utc(2026, 12, 22, 12)); // 12h
    s['settings'] = {'useCalibration': false};
    expect(run(s).jobs.single.completionAt, DateTime.utc(2026, 12, 22, 10));
  });

  test('期間の外に出たら未完了', () {
    final r = run(snap(
      routes: [route('A', 1, 'T1', 500)],
      orders: [order('O1', 'A', 1, '2026-12-30T00:00:00')],
    ));
    expect(r.jobs.single.unfinished, isTrue);
    expect(r.jobs.single.isLate, isTrue);
  });

  test('停止中の受注は計算に入れない', () {
    final o = order('O1', 'A', 0, '2026-12-30T00:00:00')..['stop'] = true;
    final r = run(snap(orders: [o]));
    expect(r.jobs, isEmpty);
    expect(r.assumptions.any((a) => a.text.contains('停止中')), isTrue);
  });

  test('負荷の時系列: 日ごとに稼働と能力が出る', () {
    final r = run(snap(orders: [order('O1', 'A', 1, '2026-12-30T00:00:00')]));
    final days = r.loadSeries(Granularity.day, equipmentId: 'E1');
    final d1 = days.firstWhere((b) => b.start == DateTime.utc(2026, 12, 21));
    final d2 = days.firstWhere((b) => b.start == DateTime.utc(2026, 12, 22));
    expect(d1.busyHours, 8);
    expect(d1.capacityHours, 8);
    expect(d1.utilization, 1);
    expect(d2.busyHours, 2);
    final weeks = r.loadSeries(Granularity.week);
    expect(weeks.first.start, DateTime.utc(2026, 12, 21));
    expect(weeks.first.busyHours, 10);
    final months = r.loadSeries(Granularity.month);
    expect(months.map((b) => b.start), [DateTime.utc(2026, 12), DateTime.utc(2027, 1)]);
    final hours = r.loadSeries(Granularity.hour);
    expect(hours.first.start, DateTime.utc(2026, 12, 21, 8));
  });

  test('残業は稼働時間を足す', () {
    final r = run(snap(
      settings: {'overtimeHoursPerDay': 2},
      orders: [order('O1', 'A', 1, '2026-12-30T00:00:00')],
    ));
    expect(r.jobs.single.completionAt, DateTime.utc(2026, 12, 21, 18));
  });

  test('設備の故障: 修理時間が無ければ見込まない。あれば稼働が減る', () {
    final s = snap(
      settings: {'equipmentFailure': true},
      orders: [order('O1', 'A', 1, '2026-12-30T00:00:00')],
    );
    (s['calibration'] as Map)['equipment'] = [
      {'equipment_id': 'E1', 'complaint_count': 1, 'worked_days': 4}
    ];
    final none = run(s);
    expect(none.assumptions.any((a) => a.text.contains('修理時間') && a.missingInput), isTrue);
    expect(none.jobs.single.completionAt, DateTime.utc(2026, 12, 22, 10));
    s['settings'] = {'equipmentFailure': true, 'repairHours': 8};
    // 率 1/4 × 8h / 8h = 0.25 → 10h / 0.75 = 13.333h
    expect(run(s).jobs.single.completionAt, DateTime.utc(2026, 12, 22, 13, 20));
  });

  test('決定的: 同じ入力は同じ結果、入力の並びを入れ替えても同じ結果', () {
    Map<String, Object?> make(bool reversed) {
      final orders = [
        for (var i = 0; i < 8; i++)
          order('O$i', 'A', 1.0 + (i % 3), '2026-12-${24 + (i % 4)}T00:00:00'),
      ];
      return snap(
        routes: [route('A', 1, 'T1', 3, eqs: ['E1', 'E2'])],
        eqDays: [...days('E1'), ...days('E2')],
        orders: reversed ? orders.reversed.toList() : orders,
      );
    }

    String enc(SimulationResult r) => jsonEncode(r.toJson());
    final a = enc(run(make(false)));
    expect(enc(run(make(false))), a);
    expect(enc(run(make(true))), a);
  });

  test('将来の受注: 型の入力が無ければ足さず、前提に出す', () {
    final s = snap(settings: {'useFutureOrders': true});
    (s['calibration'] as Map)['arrival'] = [
      {'week_start': '2026-12-14', 'detail_count': 2, 'quantity': 4}
    ];
    final r = run(s);
    expect(r.jobs, isEmpty);
    expect(r.assumptions.any((a) => a.text.contains('futureOrderTemplate') && a.missingInput), isTrue);
    s['settings'] = {
      'useFutureOrders': true,
      'futureOrderTemplate': {'item_id': 'A', 'quantity': 1, 'due_offset_days': 5}
    };
    final r2 = run(s);
    expect(r2.jobs.length, 4); // 14 日 = 2 週 × 週 2 件
    expect(r2.jobs.every((j) => j.isForecast), isTrue);
  });
}

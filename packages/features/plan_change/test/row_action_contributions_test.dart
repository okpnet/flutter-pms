import 'package:entity_screens/entity_screens.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plan_change/src/plan_change_module.dart';

/// 受注明細・発注明細・生産計画の台帳に足す行の操作。出し分けは状態の真偽の列だけで決める。
void main() {
  final contributions = const PlanChangeModule().rowActionContributions;
  Map<String, RowAction> byKey(String entity) => {
    for (final a in contributions[entity]!) a.key: a,
  };
  EntityRecord row(Map<String, String> v) => EntityRecord(id: 'x', values: v);

  test('足す先は受注明細・発注明細・生産計画。操作は操作の実体を開き、名称を自分で持つ', () {
    expect(contributions.keys, ['orderdetail', 'purdetail', 'opsplan']);
    final order = byKey('orderdetail');
    expect(order['do_order_cancel']?.target, 'actordercancel');
    expect(order['do_order_stop']?.target, 'actorderstop');
    expect(order['do_order_resume']?.target, 'actorderresume');
    expect(order['do_order_change']?.target, 'actorderchange');
    expect(order['do_order_cancel']?.initialValues['target'], 'id');
    final purchase = byKey('purdetail');
    expect(purchase['do_purchase_cancel']?.target, 'actpurcancel');
    expect(purchase['do_purchase_stop']?.target, 'actpurstop');
    expect(purchase['do_purchase_resume']?.target, 'actpurresume');
    expect(purchase['do_purchase_change']?.target, 'actpurchange');
    final plan = byKey('opsplan');
    expect(plan['do_plan_stop']?.target, 'actopsstop');
    expect(plan['do_plan_resume']?.target, 'actopsresume');
    expect(plan['do_plan_discontinue']?.target, 'actopsdiscontinue');
    for (final list in contributions.values) {
      for (final a in list) {
        expect(a.labelFor('ja'), isNotEmpty, reason: a.key);
        expect(a.labelFor('en'), isNotEmpty, reason: a.key);
      }
    }
    expect(
      [for (final list in contributions.values) for (final a in list) a.key],
      isNot(contains('reserve')),
    );
  });

  test('受注明細・発注明細: キャンセルは全部キャンセル済みに、停止は停止中・全部キャンセル済みに出さない。再開は停止中だけ', () {
    final open = row({'stop': '', 'cancel_closed': ''});
    final stopped = row({'stop': flagOn, 'cancel_closed': ''});
    final closed = row({'stop': '', 'cancel_closed': flagOn});
    for (final (entity, cancel, stop, resume) in [
      ('orderdetail', 'do_order_cancel', 'do_order_stop', 'do_order_resume'),
      ('purdetail', 'do_purchase_cancel', 'do_purchase_stop', 'do_purchase_resume'),
    ]) {
      final a = byKey(entity);
      expect(a[cancel]!.visibleFor(open), isTrue);
      expect(a[cancel]!.visibleFor(stopped), isTrue);
      expect(a[cancel]!.visibleFor(closed), isFalse);
      expect(a[stop]!.visibleFor(open), isTrue);
      expect(a[stop]!.visibleFor(stopped), isFalse);
      expect(a[stop]!.visibleFor(closed), isFalse);
      expect(a[resume]!.visibleFor(stopped), isTrue);
      expect(a[resume]!.visibleFor(open), isFalse);
    }
  });

  test('生産計画: 停止中・打ち切り済みで出し分ける(打ち切りは戻せない)', () {
    final a = byKey('opsplan');
    final open = row({'stop': '', 'discontinue': ''});
    final stopped = row({'stop': flagOn, 'discontinue': ''});
    final done = row({'stop': '', 'discontinue': flagOn});
    final doneStopped = row({'stop': flagOn, 'discontinue': flagOn});
    expect(a['do_plan_stop']!.visibleFor(open), isTrue);
    expect(a['do_plan_stop']!.visibleFor(stopped), isFalse);
    expect(a['do_plan_stop']!.visibleFor(done), isFalse);
    expect(a['do_plan_resume']!.visibleFor(stopped), isTrue);
    expect(a['do_plan_resume']!.visibleFor(open), isFalse);
    expect(a['do_plan_resume']!.visibleFor(doneStopped), isFalse);
    expect(a['do_plan_discontinue']!.visibleFor(open), isTrue);
    expect(a['do_plan_discontinue']!.visibleFor(stopped), isTrue);
    expect(a['do_plan_discontinue']!.visibleFor(done), isFalse);
  });
}

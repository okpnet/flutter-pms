import 'package:entity_screens/entity_screens.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sales/src/entities/sales_definitions.dart';

/// 受注明細の台帳の行の操作(キャンセル・停止・再開)。実体は `plan_change` が持つ(機能同士は依存しない)。
void main() {
  test('受注明細の行の操作: キャンセル・停止・再開が、操作の実体を開く。再開は停止中の行だけ', () {
    final d = salesDefinitions.firstWhere((d) => d.key == 'orderdetail');
    final byKey = {for (final a in d.rowActions) a.key: a};
    expect(byKey['do_order_cancel']?.target, 'actordercancel');
    expect(byKey['do_order_stop']?.target, 'actorderstop');
    expect(byKey['do_order_resume']?.target, 'actorderresume');
    expect(byKey['do_order_resume']?.whenAny, ['stop']);
    expect(byKey['do_order_cancel']?.initialValues['target'], 'id');
  });

  test('受注明細の行の操作: キャンセルは全部キャンセル済みの行に、停止は停止中・全部キャンセル済みの行に出さない(boolean で判定)', () {
    final d = salesDefinitions.firstWhere((d) => d.key == 'orderdetail');
    final byKey = {for (final a in d.rowActions) a.key: a};
    EntityRecord row(Map<String, String> v) => EntityRecord(id: 'x', values: v);
    final open = row({'stop': '', 'cancel_closed': ''});
    final stopped = row({'stop': flagOn, 'cancel_closed': ''});
    final closed = row({'stop': '', 'cancel_closed': flagOn});
    expect(byKey['do_order_cancel']!.visibleFor(open), isTrue);
    expect(byKey['do_order_cancel']!.visibleFor(stopped), isTrue);
    expect(byKey['do_order_cancel']!.visibleFor(closed), isFalse);
    expect(byKey['do_order_stop']!.visibleFor(open), isTrue);
    expect(byKey['do_order_stop']!.visibleFor(stopped), isFalse);
    expect(byKey['do_order_stop']!.visibleFor(closed), isFalse);
    expect(byKey['do_order_resume']!.visibleFor(stopped), isTrue);
    expect(byKey['do_order_resume']!.visibleFor(open), isFalse);
  });
}

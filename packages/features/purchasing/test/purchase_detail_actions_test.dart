import 'package:entity_screens/entity_screens.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:purchasing/src/entities/purchasing_definitions.dart';

/// 発注明細の台帳の行の操作(キャンセル・停止・再開)。実体は `plan_change` が持つ(機能同士は依存しない)。
void main() {
  final d = purchasingDefinitions.firstWhere((d) => d.key == 'purdetail');
  final byKey = {for (final a in d.rowActions) a.key: a};
  EntityRecord row(Map<String, String> v) => EntityRecord(id: 'x', values: v);

  test('発注明細の行の操作: 操作の実体を開く。引当予約は残る', () {
    expect(byKey['reserve']?.target, 'stockrez');
    expect(byKey['do_purchase_cancel']?.target, 'actpurcancel');
    expect(byKey['do_purchase_stop']?.target, 'actpurstop');
    expect(byKey['do_purchase_resume']?.target, 'actpurresume');
    expect(byKey['do_purchase_cancel']?.initialValues['target'], 'id');
  });

  test('発注明細の行の操作: 状態の boolean で出し分ける', () {
    final open = row({'stop': '', 'cancel_closed': ''});
    final stopped = row({'stop': flagOn, 'cancel_closed': ''});
    final closed = row({'stop': '', 'cancel_closed': flagOn});
    expect(byKey['do_purchase_cancel']!.visibleFor(stopped), isTrue);
    expect(byKey['do_purchase_cancel']!.visibleFor(closed), isFalse);
    expect(byKey['do_purchase_stop']!.visibleFor(open), isTrue);
    expect(byKey['do_purchase_stop']!.visibleFor(stopped), isFalse);
    expect(byKey['do_purchase_stop']!.visibleFor(closed), isFalse);
    expect(byKey['do_purchase_resume']!.visibleFor(stopped), isTrue);
    expect(byKey['do_purchase_resume']!.visibleFor(open), isFalse);
  });
}

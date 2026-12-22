import 'package:entity_screens/entity_screens.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:production_plan/src/entities/production_plan_definitions.dart';

/// 生産計画の台帳の行の操作(停止・再開・打ち切り)。実体は `plan_change` が持つ(機能同士は依存しない)。
void main() {
  final d = productionPlanDefinitions.firstWhere((d) => d.key == 'opsplan');
  final byKey = {for (final a in d.rowActions) a.key: a};
  EntityRecord row(Map<String, String> v) => EntityRecord(id: 'x', values: v);

  test('生産計画の行の操作: 操作の実体を開く。引当予約は残る', () {
    expect(byKey['reserve']?.target, 'stockrez');
    expect(byKey['do_plan_stop']?.target, 'actopsstop');
    expect(byKey['do_plan_resume']?.target, 'actopsresume');
    expect(byKey['do_plan_discontinue']?.target, 'actopsdiscontinue');
  });

  test('生産計画の行の操作: 停止中・打ち切り済みで出し分ける(打ち切りは戻せない)', () {
    final open = row({'stop': '', 'discontinue': ''});
    final stopped = row({'stop': flagOn, 'discontinue': ''});
    final done = row({'stop': '', 'discontinue': flagOn});
    final doneStopped = row({'stop': flagOn, 'discontinue': flagOn});
    expect(byKey['do_plan_stop']!.visibleFor(open), isTrue);
    expect(byKey['do_plan_stop']!.visibleFor(stopped), isFalse);
    expect(byKey['do_plan_stop']!.visibleFor(done), isFalse);
    expect(byKey['do_plan_resume']!.visibleFor(stopped), isTrue);
    expect(byKey['do_plan_resume']!.visibleFor(open), isFalse);
    expect(byKey['do_plan_resume']!.visibleFor(doneStopped), isFalse);
    expect(byKey['do_plan_discontinue']!.visibleFor(open), isTrue);
    expect(byKey['do_plan_discontinue']!.visibleFor(stopped), isTrue);
    expect(byKey['do_plan_discontinue']!.visibleFor(done), isFalse);
  });
}

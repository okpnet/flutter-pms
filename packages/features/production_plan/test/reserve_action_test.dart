import 'package:entity_screens/entity_screens.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graphql/client.dart';
import 'package:production_plan/src/graphql/production_plan_repositories.dart';

/// 取得元(GraphQL 版)の生産計画は、手動の予約の操作(reserve)を出さない(引当予約は MRP の確定が作る)。
void main() {
  test('GraphQL 版の生産計画の行の操作に reserve が無く、停止・再開・打ち切りは残る', () {
    final client = GraphQLClient(
      link: Link.function((_, [__]) => const Stream.empty()),
      cache: GraphQLCache(),
    );
    final repos = productionPlanRepositories(client);
    final ops = repos.firstWhere((r) => r.definition.key == 'opsplan');
    final keys = [for (final a in ops.definition.rowActions) a.key];
    expect(keys, isNot(contains('reserve')));
    expect(keys, containsAll(['do_plan_stop', 'do_plan_resume', 'do_plan_discontinue']));
  });
}

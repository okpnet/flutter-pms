import 'package:flutter_test/flutter_test.dart';
import 'package:graphql/client.dart';
import 'package:production_plan/src/entities/production_plan_definitions.dart';
import 'package:production_plan/src/graphql/production_plan_repositories.dart';

/// 取得元(GraphQL 版)の定義は、生成された定義の行の操作を落とさない(落とすと、生産計画の停止・再開・打ち切りが出ない)。通信はしない。
void main() {
  final client = GraphQLClient(
    link: HttpLink('http://localhost:1/graphql'),
    cache: GraphQLCache(),
  );
  for (final repository in productionPlanRepositories(client)) {
    test('${repository.definition.key}: 行の操作を引き継ぐ', () {
      final d = repository.definition;
      final source = productionPlanDefinitions.firstWhere((s) => s.key == d.key);
      // 手動の予約(reserve)だけは出さない(引当予約は MRP の確定が作る)
      expect(d.rowActions, [for (final a in source.rowActions) if (a.key != 'reserve') a]);
      expect(d.owner, source.owner);
    });
  }
}

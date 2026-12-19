import 'package:entity_screens/entity_screens.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graphql/client.dart';
import 'package:sales/src/entities/sales_definitions.dart';
import 'package:sales/src/graphql/sales_repositories.dart';

/// 取得元(GraphQL 版)の定義は、生成された定義の画面の振る舞い(表の中の表・行の操作・木・メニュー)を落とさない。
/// 落とすと、台帳が「読み込めません」になる(子の台帳が親へ入れない)。通信はしない。
void main() {
  final client = GraphQLClient(
    link: HttpLink('http://localhost:1/graphql'),
    cache: GraphQLCache(),
  );
  final repositories = salesRepositories(client);

  for (final repository in repositories) {
    test('${repository.definition.key}: 画面の振る舞いを引き継ぐ', () {
      final d = repository.definition;
      final source = salesDefinitions.firstWhere((s) => s.key == d.key);
      expect(d.nest, same(source.nest));
      expect(d.rowActions, source.rowActions);
      expect(d.owner, source.owner);
      expect(d.isTree, source.isTree);
      expect(d.viewOnly, source.viewOnly);
      expect(d.inMenu, source.inMenu);
      expect(d.uniqueKeys, source.uniqueKeys);
      expect(d.reverseLists, source.reverseLists);
      expect(d.dimWhen, source.dimWhen);
    });
  }
}

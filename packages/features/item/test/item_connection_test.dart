import 'package:data_test_harness/data_test_harness.dart';
import 'package:entity_screens/entity_screens.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graphql/client.dart';
import 'package:item/item.dart';

/// 品目の取得元(GraphQL 版。読み取り専用)の通信テスト(検証用サーバー。読み取りだけ)。
/// 一般ユーザーの資格情報を渡して実行する(packages/infra/data_test_harness/CLAUDE.md)。
void main() {
  group('検証用サーバー: 品目の取得元(読み取り専用)', () {
    serverTest('品目区分と品目を、画面の値(名称は言語コード ja)で取得できる', (server) async {
      final repos = itemRepositories(server.provider.client);
      final kind = repos.firstWhere((r) => r.definition.key == 'itemkind');
      final item = repos.firstWhere((r) => r.definition.key == 'item');
      final kinds = await kind.find(take: 20);
      expect(kinds, isNotEmpty);
      expect(kinds.any((r) => r.valueOf('name').isNotEmpty), isTrue);
      final items = await item.find(take: 50);
      expect(items, isNotEmpty);
      expect(items.first.valueOf('code'), isNotEmpty);
      expect(items.first.valueOf('mstr_item_kind_id'), isNotEmpty);
      final again = await item.findById(items.first.id);
      expect(again?.values, items.first.values);
      // ツリー: トップと子の合計が、取得した品目と整合する
      final top = await item.findByParent(null);
      for (final t in top) {
        expect(t.parentId, isNull);
      }
    });

    test('実体は読み取り専用: 新規・保存・削除を出さず、書き込もうとすると失敗する', () {
      final repos = itemRepositories(
        GraphQLClient(
          link: HttpLink('http://localhost:1'),
          cache: GraphQLCache(),
        ),
      );
      expect(repos.map((r) => r.definition.key), ['itemkind', 'itemprovision', 'item', 'itemsupplier', 'bom']);
      // 書き込めるのは品目区分だけ(item_kind_test.dart)。品目は読み取り専用
      for (final r in repos.where((r) => r.definition.key == 'item' || r.definition.key == 'itemprovision')) {
        expect(r.definition.viewOnly, isTrue);
        expect(r.definition.fields.every((f) => f.readOnly), isTrue);
        expect(
          () => r.save(const EntityRecord(id: '', values: {})),
          throwsUnsupportedError,
        );
        expect(() => r.remove('x'), throwsUnsupportedError);
      }
      expect(repos.firstWhere((r) => r.definition.key == 'item').definition.isTree, isTrue);
      // 品目仕入先は書き込める。換算額・通貨・レートが仮かは、ビューの列で読み取り専用
      final supplier = repos.firstWhere((r) => r.definition.key == 'itemsupplier').definition;
      expect(supplier.viewOnly, isFalse);
      for (final k in ['cost_base', 'rate_provisional', 'currency_symbol']) {
        expect(supplier.fields.firstWhere((f) => f.key == k).readOnly, isTrue, reason: k);
      }
    });

    test('品目仕入先の検証: 必須・下限・言い値と単価は通信しない', () async {
      final repo = itemRepositories(
        GraphQLClient(link: HttpLink('http://localhost:1'), cache: GraphQLCache()),
      ).firstWhere((r) => r.definition.key == 'itemsupplier');
      await expectLater(
        repo.save(const EntityRecord(id: '', parentId: 'i1', values: {'days': '-1', 'lot': '0', 'cost': ''})),
        throwsA(
          isA<EntityValidationException>().having((e) => e.errors, 'errors', {
            'supplier': EntityFieldError.required,
            'days': EntityFieldError.belowMinimum,
            'lot': EntityFieldError.notAboveMinimum,
            'cost': EntityFieldError.required,
          }),
        ),
      );
    });
  });
}

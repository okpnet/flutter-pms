import 'dart:async';

import 'package:entity_screens/entity_screens.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graphql/client.dart';
import 'package:item/item.dart';
import 'package:item/src/entities/bom_definition.dart';
import 'package:item/src/graphql/bom_repository.dart';
import 'package:pms_graphql/pms_graphql.dart' show AuditUser;

/// 操作名ごとに決まった応答を返す代役(通信しない)。呼ばれた操作と変数を残す。
class _FakeLink extends Link {
  final List<({String name, Map<String, dynamic> variables})> calls = [];

  @override
  Stream<Response> request(Request request, [NextLink? forward]) {
    final Object? first = request.operation.document.definitions.firstOrNull;
    final name = first == null ? '' : ((first as dynamic).name?.value as String? ?? '');
    calls.add((name: name, variables: Map<String, dynamic>.from(request.variables)));
    if (name == 'BomPageRead') {
      return Stream.value(
        Response(
          data: {
            '__typename': 'Query',
            'allMstrItemTrees': {
              '__typename': 'MstrItemTreesConnection',
              'totalCount': 1,
              'pageInfo': {'__typename': 'PageInfo', 'hasNextPage': false, 'hasPreviousPage': false},
              'nodes': [
                {
                  '__typename': 'MstrItemTree',
                  'mstrItemTreeId': 't-1',
                  'mstrItemId': 'child',
                  'parentMstrItemId': 'parent',
                  'quantity': '0.006000',
                  'remarks': null,
                },
              ],
            },
          },
          response: const {},
        ),
      );
    }
    return Stream.value(Response(
        data: {
          '__typename': 'Mutation',
          'updateMstrItemTreeByMstrItemTreeId': null,
        },
        response: const {},
      ));
  }
}

void main() {
  test('部品表: 行の追加・削除を出さない(fixedRows)。所要量は 0 より大きく小数 6 桁', () {
    expect(bomDefinition.fixedRows, isTrue);
    expect(bomDefinition.viewOnly, isFalse);
    final q = bomDefinition.field('quantity')!;
    expect([q.gt, q.scale], [0, 6]);
    expect(bomDefinition.field('parent')!.readOnly && bomDefinition.field('item')!.readOnly, isTrue);
    expect(const ItemModule().definitions.map((d) => d.key), contains('bom'));
  });

  test('取得元: 親のある行だけを読み、所要量の小数の 0 は省く', () async {
    final link = _FakeLink();
    final repo = BomRepository(GraphQLClient(link: link, cache: GraphQLCache()), null);
    final r = (await repo.find(take: 10)).single;
    expect(r.id, 't-1');
    expect(r.values, {'parent': 'parent', 'item': 'child', 'quantity': '0.006', 'remarks': ''});
    expect(link.calls.single.variables['filter'].toString(), contains('isNull'));
  });

  test('保存: 所要量と備考だけを、更新者つきで送る。不正な数量は DB へ送らない', () async {
    final link = _FakeLink();
    final repo = BomRepository(
      GraphQLClient(link: link, cache: GraphQLCache()),
      () async => const AuditUser(staffId: 's-1', staffHistoryId: 'h-1'),
    );
    await repo.save(const EntityRecord(id: 't-1', values: {'quantity': '0.0075', 'remarks': '見直し'}));
    final v = link.calls.firstWhere((c) => c.name == 'BomPageEdit').variables;
    expect(v['mstrItemTreeId'], 't-1');
    expect(v['quantity'], '0.0075');
    expect(v['remarks'], '見直し');
    expect(v['updateUserId'], 's-1');
    expect(v['updateUserHistoryId'], 'h-1');
    expect(v.containsKey('parentMstrItemId'), isFalse);

    link.calls.clear();
    for (final bad in ['', 'x', '0', '-1', '0.0000001']) {
      await expectLater(
        repo.save(EntityRecord(id: 't-1', values: {'quantity': bad})),
        throwsA(isA<EntityValidationException>()),
        reason: '数量 "$bad"',
      );
    }
    expect(link.calls, isEmpty);
    expect(() => repo.save(const EntityRecord(id: '', values: {'quantity': '1'})), throwsUnsupportedError);
    expect(() => repo.remove('t-1'), throwsUnsupportedError);
  });
}

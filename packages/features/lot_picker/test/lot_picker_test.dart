import 'dart:async';

import 'package:entity_screens/entity_screens.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graphql/client.dart';
import 'package:lot_picker/lot_picker.dart';
import 'package:lot_picker/src/entities/lot_picker_definitions.dart';
import 'package:lot_picker/src/graphql/lot_pick_repository.dart';

/// 決まった応答を返す代役(通信しない)。呼ばれた変数を残す。
class _FakeLink extends Link {
  final List<Map<String, dynamic>> calls = [];

  @override
  Stream<Response> request(Request request, [NextLink? forward]) {
    calls.add(Map<String, dynamic>.from(request.variables));
    return Stream.value(
      Response(
        data: {
          '__typename': 'Query',
          'allVVisiterValuations': {
            '__typename': 'VVisiterValuationsConnection',
            'totalCount': 1,
            'pageInfo': {'__typename': 'PageInfo', 'hasNextPage': false, 'hasPreviousPage': false},
            'nodes': [
              {
                '__typename': 'VVisiterValuation',
                'transVisiterId': 'lot-1',
                'symbol': 'S-1',
                'itemId': 'item-1',
                'itemCode': 'MT-FLOUR',
                'quantity': '300.00',
                'held': true,
                'externalOwned': true,
                'transferred': false,
                'evaluated': false,
              },
            ],
          },
        },
        response: const {},
      ),
    );
  }
}

void main() {
  test('契約: 実体のキーは lotvalpick。選択画面専用(メニューに出さない・読み取り専用)', () {
    expect(lotValPickKey, 'lotvalpick');
    expect(lotPickDefinition.key, lotValPickKey);
    expect(lotPickDefinition.inMenu, isFalse);
    expect(lotPickDefinition.viewOnly, isTrue);
    expect(lotPickDefinition.field('item')!.reference, 'item');
  });

  test('モジュールは、ロットの実体だけを持つ', () {
    expect(const LotPickerModule().definitions.map((d) => d.key), ['lotvalpick']);
  });

  test('取得元: 品目・数量・仮止め・社外の所有を、ビューの列のまま写す。書き込みは無い', () async {
    final link = _FakeLink();
    final repo = LotPickRepository(GraphQLClient(link: link, cache: GraphQLCache()));
    final r = (await repo.find(take: 10)).single;
    expect(r.id, 'lot-1');
    expect(r.values, {'symbol': 'S-1', 'item': 'item-1', 'quantity': '300', 'held': flagOn, 'external_owned': flagOn, 'transferred': ''});
    expect((await repo.findById('lot-1'))!.id, 'lot-1');
    expect(link.calls.last['filter'], isNotNull);
    expect(() => repo.save(r), throwsUnsupportedError);
    expect(() => repo.remove('lot-1'), throwsUnsupportedError);
  });

  test('品目の絞り込みは DB へ渡す(itemId)。ほかの項目の条件は取得後に絞る', () async {
    final link = _FakeLink();
    final repo = LotPickRepository(GraphQLClient(link: link, cache: GraphQLCache()));
    expect((await repo.findFiltered({'item': 'item-1'}, take: 10)).single.id, 'lot-1');
    expect(link.calls.last['filter'].toString(), contains('item-1'));
    // 品目が合わない行は、取得後に外れる
    expect(await repo.findFiltered({'item': 'item-1', 'held': ''}, take: 10), isEmpty);
  });
}

import 'package:data_strategist/lib.dart';
import 'package:entity_screens/entity_screens.dart';
import 'package:entity_screens/src/pages/entity_scope.dart';
import 'package:flutter_test/flutter_test.dart';

/// 一覧を返さず、1 件だけ引ける取得元(親ごとにしか読めない実体の代役)。
class _ByIdOnlyRepository extends InMemoryEntityRepository {
  _ByIdOnlyRepository(super.definition, super.records);

  @override
  Future<List<EntityRecord>> find({
    required int take,
    int skip = 0,
    Expression? predicate,
    SortExpression? orders,
  }) async => const [];
}

void main() {
  test('選択肢に無い参照の id は、参照先の 1 件から表示名を足す', () async {
    const task = EntityDefinition(
      key: 'task',
      fields: [FieldDefinition(key: 'name')],
    );
    const plan = EntityDefinition(
      key: 'plan',
      fields: [
        FieldDefinition(
          key: 'task_id',
          kind: FieldKind.reference,
          reference: 'task',
        ),
      ],
    );
    const rec = EntityDefinition(
      key: 'rec',
      fields: [
        FieldDefinition(
          key: 'plan_id',
          kind: FieldKind.reference,
          reference: 'plan',
        ),
      ],
    );
    final catalog = EntityCatalog()
      ..register(
        InMemoryEntityRepository(task, [
          EntityRecord(id: 't1', values: {'name': '切削'}),
        ]),
      )
      ..register(
        _ByIdOnlyRepository(plan, [
          EntityRecord(id: 'p1', values: {'task_id': 't1'}),
        ]),
      );
    final rows = [
      EntityRecord(id: 'r1', values: {'plan_id': 'p1'}),
      EntityRecord(id: 'r2', values: {'plan_id': 'zzz'}),
    ];
    final options = await loadReferenceOptions(catalog, rec);
    expect(namesOf(options)['plan_id'], isEmpty);
    final names = await namesWithMissing(catalog, rec, options, rows);
    expect(names['plan_id']!['p1'], '切削');
    expect(names['plan_id']!.containsKey('zzz'), isFalse);
  });
}

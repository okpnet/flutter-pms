import 'package:entity_operation/entity_operation.dart';
import 'package:entity_screens/entity_screens.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graphql/client.dart';

class _Op extends AppendOnlyOperationRepository {
  _Op(super.definition, this.onExecute);
  final Future<EntityRecord> Function(EntityRecord) onExecute;
  @override
  Future<EntityRecord> execute(EntityRecord record) => onExecute(record);
}

const _def = EntityDefinition(
  key: 'actorderreturn',
  fields: [FieldDefinition(key: 'quantity', kind: FieldKind.number)],
);

void main() {
  group('TradeSide', () {
    test('操作の実体のキーと、明細の実体のキーが、側ごとに決まる', () {
      expect(TradeSide.order.operationKey('return'), 'actorderreturn');
      expect(TradeSide.purchase.operationKey('return'), 'actpurreturn');
      expect(TradeSide.order.detailEntityKey, 'orderdetail');
      expect(TradeSide.purchase.detailEntityKey, 'purdetail');
    });

    test('行の操作: 対象に明細の id、品目を渡す。追加の初期値・出さない条件が入る', () {
      final a = TradeSide.order.rowAction(
        operation: 'return',
        actionKey: 'do_order_return',
        extraInitialValues: {'quantity': 'shipped_quantity'},
        whenNone: ['cancel_closed'],
      );
      expect(a.target, 'actorderreturn');
      expect(a.initialValues, {
        'target': RowAction.idSource,
        'item': 'item_id',
        'quantity': 'shipped_quantity',
      });
      expect(a.whenNone, ['cancel_closed']);
      expect(TradeSide.purchase.toJson()['side'], 'purchase');
    });
  });

  group('追記のみの操作の取得元', () {
    test('保存すると、実行して結果を返す。一覧は空・取得は null', () async {
      final r = _Op(_def, (rec) async => EntityRecord(id: 'new', values: rec.values));
      final saved = await r.save(const EntityRecord(id: '', values: {'quantity': '1'}));
      expect(saved.id, 'new');
      expect(await r.find(take: 10), isEmpty);
      expect(await r.findById('x'), isNull);
    });

    test('更新・削除はできない', () async {
      final r = _Op(_def, (rec) async => rec);
      await expectLater(r.save(const EntityRecord(id: 'x', values: {})), throwsUnsupportedError);
      expect(() => r.remove('x'), throwsUnsupportedError);
    });

    test('errcode: OPR02 は数量の項目のエラー、OPR03 などは種類つきの失敗、知らない errcode はそのまま', () async {
      Future<Object?> run(String code, [EntityDefinition d = _def]) async {
        final r = _Op(d, (_) async => throw OperationFailure(code, 'm'));
        try {
          await r.save(const EntityRecord(id: '', values: {}));
        } catch (e) {
          return e;
        }
        return null;
      }

      expect(await run('OPR02'), isA<EntityValidationException>());
      expect(
        (await run('OPR02', const EntityDefinition(key: 'k', fields: [])) as EntityFailureException).kind,
        EntityFailureKind.invalidInput,
      );
      expect((await run('OPR03') as EntityFailureException).kind, EntityFailureKind.notAllowed);
      expect((await run('OPR01') as EntityFailureException).kind, EntityFailureKind.notFound);
      expect((await run('NETWORK') as EntityFailureException).kind, EntityFailureKind.unavailable);
      expect(await run('XXX999'), isA<OperationFailure>());
    });
  });

  group('checkOperation', () {
    test('失敗が無ければ何もしない。errcode つきの失敗は OperationFailure、無いものは NETWORK', () {
      checkOperation(null);
      final withCode = OperationException(
        graphqlErrors: [
          const GraphQLError(message: 'bad', extensions: {'exception': {'errcode': 'OPR03'}}),
        ],
      );
      expect(() => checkOperation(withCode), throwsA(isA<OperationFailure>().having((e) => e.errcode, 'errcode', 'OPR03')));
      final network = OperationException(linkException: ServerException(originalException: Exception('down')));
      expect(() => checkOperation(network), throwsA(isA<OperationFailure>().having((e) => e.errcode, 'errcode', 'NETWORK')));
    });
  });

  group('dictionaryNameOf', () {
    test('名称の JSON から文字を取り出す。無いときは空', () {
      expect(
        dictionaryNameOf({
          'sharedDictionaryBySharedDictionaryNameId': {
            'value': {
              'nodes': [
                {'dictionaryValue': '返品'},
              ],
            },
          },
        }),
        '返品',
      );
      expect(dictionaryNameOf(null), '');
      expect(dictionaryNameOf({'sharedDictionaryBySharedDictionaryNameId': {'value': {'nodes': []}}}), '');
    });
  });
}

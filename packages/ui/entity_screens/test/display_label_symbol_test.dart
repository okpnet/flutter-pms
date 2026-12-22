import 'package:entity_screens/entity_screens.dart';
import 'package:flutter_test/flutter_test.dart';

/// 他の実体から選ぶときの表示。名称もコードも持たない実体は、取得元が値として返す symbol(番号)を出す(UUID のまま出さない)。
void main() {
  const noName = EntityDefinition(
    key: 'x',
    fields: [FieldDefinition(key: 'quantity', kind: FieldKind.number, required: false)],
  );
  const withSymbolField = EntityDefinition(
    key: 'y',
    fields: [
      FieldDefinition(key: 'symbol', required: false, readOnly: true),
      FieldDefinition(key: 'quantity', kind: FieldKind.number, required: false),
    ],
  );

  test('項目に symbol が無い実体は、値の symbol を表示にする', () {
    final r = EntityRecord(id: 'uuid-1', values: {'symbol': '2612-0005', 'quantity': '2'});
    expect(EntityCatalog.displayLabel(noName, r), '2612-0005');
  });

  test('symbol の値が無いときは、これまでどおり(項目の値、無ければ id)', () {
    expect(EntityCatalog.displayLabel(noName, EntityRecord(id: 'uuid-1', values: {'quantity': '2'})), '2');
    expect(EntityCatalog.displayLabel(noName, const EntityRecord(id: 'uuid-1', values: {})), 'uuid-1');
  });

  test('項目に symbol がある実体は、これまでどおり項目の値を並べる', () {
    final r = EntityRecord(id: 'uuid-1', values: {'symbol': '2612-0013', 'quantity': '1000'});
    expect(EntityCatalog.displayLabel(withSymbolField, r), '2612-0013 1000');
  });
}

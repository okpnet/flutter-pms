import 'package:entity_screens/entity_screens.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('dimWhen: 真偽の項目がオンの行だけ、行の書式の規則に当てはまる', () {
    const d = EntityDefinition(
      key: 'x',
      dimWhen: ['cancel_closed'],
      fields: [
        FieldDefinition(key: 'cancel_closed', kind: FieldKind.flag),
      ],
    );
    final rule = d.rowStyles.single;
    expect(
      rule.when(const EntityRecord(id: '1', values: {'cancel_closed': flagOn})),
      isTrue,
    );
    expect(
      rule.when(const EntityRecord(id: '2', values: {'cancel_closed': ''})),
      isFalse,
    );
    expect(
      const EntityDefinition(key: 'y', fields: []).rowStyles,
      isEmpty,
    );
  });
}

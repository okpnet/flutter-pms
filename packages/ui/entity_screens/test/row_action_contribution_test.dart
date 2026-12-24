import 'package:entity_screens/entity_screens.dart';
import 'package:flutter_test/flutter_test.dart';

EntityDefinition _def() => const EntityDefinition(
  key: 'orderdetail',
  fields: [FieldDefinition(key: 'name')],
  dimWhen: ['stop'],
  rowActions: [RowAction(key: 'own', target: 'a')],
);

const _extra = RowAction(key: 'do_return', target: 'actreturn', whenNone: ['cancel_closed']);

void main() {
  test('実体を登録したあとに足した操作が、定義に加わる。元の項目・既存の操作・行の書式は変わらない', () {
    final catalog = EntityCatalog()..register(InMemoryEntityRepository(_def()));
    catalog.contributeRowActions('orderdetail', [_extra]);
    final d = catalog.definition('orderdetail')!;
    expect(d.rowActions.map((a) => a.key), ['own', 'do_return']);
    expect(d.dimWhen, ['stop']);
    expect(d.fields.single.key, 'name');
  });

  test('実体の登録の前に足した操作も、登録のときに加わる(機能の読み込み順に依存しない)', () {
    final catalog = EntityCatalog()..contributeRowActions('orderdetail', [_extra]);
    catalog.register(InMemoryEntityRepository(_def()));
    expect(catalog.definition('orderdetail')!.rowActions.map((a) => a.key), ['own', 'do_return']);
  });

  test('同じキーの操作は重ねない。取得元を差し替えても操作は残る', () {
    final catalog = EntityCatalog()..register(InMemoryEntityRepository(_def()));
    catalog.contributeRowActions('orderdetail', [_extra]);
    catalog.contributeRowActions('orderdetail', [_extra]);
    catalog.register(InMemoryEntityRepository(_def()));
    expect(catalog.definition('orderdetail')!.rowActions.map((a) => a.key), ['own', 'do_return']);
  });

  test('足す操作が無い実体は、取得元を包まない。包んだ取得元の読み書きは元に任せる', () async {
    final catalog = EntityCatalog();
    final plain = InMemoryEntityRepository(_def());
    catalog.register(plain);
    expect(catalog.repository('orderdetail'), same(plain));
    catalog.contributeRowActions('orderdetail', [_extra]);
    final wrapped = catalog.repository('orderdetail')!;
    final saved = await wrapped.save(const EntityRecord(id: '', values: {'name': 'x'}));
    expect((await plain.findById(saved.id))?.valueOf('name'), 'x');
  });

  test('操作の名称: 言語ごとに持つ。無い言語は日本語。名称が無ければ null(台帳の機能の名称を使う)', () {
    const a = RowAction(key: 'k', target: 't', labels: {'ja': '返品', 'en': 'Return'});
    expect(a.labelFor('en'), 'Return');
    expect(a.labelFor('fr'), '返品');
    expect(const RowAction(key: 'k', target: 't').labelFor('ja'), isNull);
    expect(a.toJson()['labels'], {'ja': '返品', 'en': 'Return'});
  });
}

import 'package:entity_screens/entity_screens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logger_provider/logger_provider.dart';
import 'package:theme_lib/theme_lib.dart';

class _Labels implements EntityLabels {
  @override
  String entity(String entityKey) => entityKey;
  @override
  String field(String entityKey, String fieldKey) => '$entityKey.$fieldKey';
  @override
  String reverse(String entityKey, String reverseEntityKey) => reverseEntityKey;
}

const _item = EntityDefinition(
  key: 'item',
  fields: [FieldDefinition(key: 'name')],
);

const _lot = EntityDefinition(
  key: 'lot',
  fields: [
    FieldDefinition(key: 'symbol'),
    FieldDefinition(
      key: 'item',
      kind: FieldKind.reference,
      reference: 'item',
    ),
  ],
);

// 品目を決めたあと、その品目のロットだけを選ばせる入力画面
const _operation = EntityDefinition(
  key: 'op',
  fields: [
    FieldDefinition(
      key: 'item',
      kind: FieldKind.reference,
      required: false,
      reference: 'item',
      readOnly: true,
    ),
    FieldDefinition(
      key: 'lot',
      kind: FieldKind.reference,
      required: false,
      reference: 'lot',
      picker: true,
      pickFilter: {'item': 'item'},
    ),
  ],
);

EntityCatalog _catalog() => EntityCatalog()
  ..register(
    InMemoryEntityRepository(_item, [
      EntityRecord(id: 'i1', values: {'name': '小麦粉'}),
    ]),
  )
  ..register(
    InMemoryEntityRepository(_lot, [
      EntityRecord(id: 'l1', values: {'symbol': 'L1', 'item': 'i1'}),
    ]),
  )
  ..register(InMemoryEntityRepository(_operation, []));

Widget _host(Widget child) => ProviderScope(
  overrides: [
    themeLoggerProvider.overrideWithValue(const NoopLoggerProvider()),
  ],
  child: Consumer(
    builder: (context, ref, _) =>
        MaterialApp(theme: ref.watch(lightThemeProvider), home: child),
  ),
);

void main() {
  testWidgets('選択画面は、この画面の別の項目の値で絞り込む指定(pickFilter)を受け取る', (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final asked = <Map<String, String>>[];
    await tester.pumpWidget(
      _host(
        EntityEditPage(
          entityKey: 'op',
          scope: EntityScope(
            catalog: _catalog(),
            labels: _Labels(),
            strings: EntityScreenLocale.ja.buildSync(),
          ),
          initialValues: const {'item': 'i1'},
          onOpenChild: (_, _, _) async {},
          onPick: (key, filter) async {
            asked.add(filter);
            return null;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('選択'));
    await tester.pumpAndSettle();
    expect(asked, [
      {'item': 'i1'},
    ]);
  });

  test('pickFilter は定義の JSON に出る', () {
    expect(_operation.fields.last.toJson()['pickFilter'], {'item': 'item'});
  });
}

import 'package:flgtable_lib/flgtable_lib.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

List<ColumnDefinition<Map<String, String>>> cols() => [
  for (final k in ['a', 'b', 'c'])
    ColumnDefinition<Map<String, String>>(
      key: k,
      label: 'L$k',
      getter: (m) => m[k] ?? '',
    ),
];

Widget host({
  ColumnLayout? layout,
  ValueChanged<ColumnLayout>? onChanged,
}) => ProviderScope(
  child: MaterialApp(
    home: Scaffold(
      body: SizedBox(
        height: 400,
        child: FlgTable<Map<String, String>>(
          columns: cols(),
          items: const [
            {'a': '1', 'b': '2', 'c': '3'},
          ],
          columnLayout: layout,
          onColumnLayoutChanged: onChanged,
        ),
      ),
    ),
  ),
);

void main() {
  test('ColumnLayout は JSON で往復でき、不正な値は無視する', () {
    const l = ColumnLayout(widths: {'a': 120}, hidden: {'b'});
    expect(ColumnLayout.fromJson(l.toJson()), l);
    expect(ColumnLayout.fromJson('x').isEmpty, isTrue);
    expect(
      ColumnLayout.fromJson({
        'widths': {'a': -1, 'b': 'x', 'c': 50},
        'hidden': ['d', 3],
      }),
      const ColumnLayout(widths: {'c': 50}, hidden: {'d'}),
    );
  });

  testWidgets('通知先が無いと、列の選択も幅のつまみも出ない', (tester) async {
    tester.view.physicalSize = const Size(1000, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(host());
    expect(find.byKey(const Key('columnChooser')), findsNothing);
    expect(find.byKey(const Key('resize.a')), findsNothing);
  });

  testWidgets('保存してあった非表示が反映され、列の選択で切り替えて通知する', (tester) async {
    tester.view.physicalSize = const Size(1000, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    ColumnLayout? last;
    await tester.pumpWidget(
      host(
        layout: const ColumnLayout(hidden: {'b'}),
        onChanged: (l) => last = l,
      ),
    );
    expect(find.text('La'), findsOneWidget);
    expect(find.text('Lb'), findsNothing);

    await tester.tap(find.byKey(const Key('columnChooser')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('columnToggle.b')));
    await tester.pumpAndSettle();
    expect(find.text('Lb'), findsOneWidget);
    expect(last!.hidden, isEmpty);

    await tester.tap(find.byKey(const Key('columnChooser')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('columnToggle.c')));
    await tester.pumpAndSettle();
    expect(find.text('Lc'), findsNothing);
    expect(last!.hidden, {'c'});
  });

  testWidgets('境界のドラッグで列幅が変わり、通知される。標準に戻すで消える', (tester) async {
    tester.view.physicalSize = const Size(1000, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    ColumnLayout? last;
    await tester.pumpWidget(host(onChanged: (l) => last = l));
    final before = tester.getSize(find.byKey(const Key('header.a'))).width;
    await tester.drag(find.byKey(const Key('resize.a')), const Offset(-60, 0));
    await tester.pumpAndSettle();
    final after = tester.getSize(find.byKey(const Key('header.a'))).width;
    expect(after, closeTo(before - 60, 1));
    expect(last!.widths['a'], closeTo(after, 1));

    await tester.tap(find.byKey(const Key('columnChooser')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('columnReset')));
    await tester.pumpAndSettle();
    expect(last!.isEmpty, isTrue);
    expect(
      tester.getSize(find.byKey(const Key('header.a'))).width,
      closeTo(before, 1),
    );
  });
}

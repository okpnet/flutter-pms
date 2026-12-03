import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graph_provider_example/main.dart';

void main() {
  Widget app({GraphWidth? width}) => MaterialApp(
    home: GraphGallery(mode: ThemeMode.light, onMode: (_) {}, now: DateTime(2026, 12, 3)),
  );

  testWidgets('3 種類のグラフが出る。標準の範囲は月、幅は 1/2', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1400, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(app());
    expect(find.text('売上(円)'), findsOneWidget);
    expect(find.text('良品率(%)'), findsOneWidget);
    expect(find.text('力量'), findsOneWidget);
    // 幅 1/2 = (1400 - 24 - 12) / 2 = 682、高さは幅の 1/3
    final size = tester.getSize(find.byKey(const ValueKey('graphFrame')).first);
    expect(size.width, 682);
    expect(size.height, closeTo(682 / 3, 0.01));
    expect(tester.takeException(), isNull);
  });

  testWidgets('範囲(時・日・年)と幅(1/1)を切り替えられる', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1400, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(app());
    for (final label in ['時', '日', '年', '月']) {
      await tester.tap(find.descendant(of: find.byKey(const Key('range')), matching: find.text(label)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: label);
    }
    await tester.tap(find.descendant(of: find.byKey(const Key('width')), matching: find.text('1/1')));
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byKey(const ValueKey('graphFrame')).first).width, 1376);
  });
}

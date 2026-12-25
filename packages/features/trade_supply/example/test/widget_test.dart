import 'package:flutter/material.dart' show Size;
import 'package:flutter_test/flutter_test.dart';
import 'package:logger_provider/logger_provider.dart';
import 'package:trade_supply_example/main.dart';

void main() {
  testWidgets('example が起動し、操作を足す先の台帳を開ける', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const ExampleApp(logger: NoopLoggerProvider()));
    await tester.pumpAndSettle();
    expect(find.text('支給 (example)'), findsOneWidget);
    await tester.tap(find.text('受注'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}

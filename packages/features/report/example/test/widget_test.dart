import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logger_provider/logger_provider.dart';
import 'package:report_example/main.dart';

void main() {
  testWidgets('起動して、帳票の出力の画面へ遷移し、見本がプレビューされる', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1600, 1000);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const ExampleApp(logger: NoopLoggerProvider()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('プレビューと印刷').last);
    await tester.pumpAndSettle();
    expect(find.text('請求書(見本)'), findsOneWidget);
    expect(find.text('株式会社サンプル'), findsOneWidget);
  });
}

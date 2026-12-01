import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:report_designer/report_designer.dart';

import 'support/fakes.dart';

/// 組み込み(アプリの中の 1 画面): 組み込み側が MaterialApp を持ち、デザイナーは [ReportDesignerHost] で置く。
void main() {
  testWidgets('組み込み側のアプリの中に置ける(固定ラベルは、デザイナーの言語の選択に従う)', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1700, 1000);
    addTearDown(tester.view.reset);
    late DesignerViewModel vm;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: AppBar(title: const Text('組み込み側のタイトル')),
          body: ReportDesignerHost(
            labels: designerLabels(),
            viewModel: () => vm = makeViewModel(FakeFiles()),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('組み込み側のタイトル'), findsOneWidget);
    expect(find.text('帳票作成'), findsOneWidget);
    expect(find.text('請求書'), findsWidgets);
    await tester.tap(find.text('English'));
    await tester.pump();
    expect(find.text('Report Designer'), findsOneWidget);
    expect(vm.uiLanguage, startsWith('en'));
  });
}

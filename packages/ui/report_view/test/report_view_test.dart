import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:report_template/report_template.dart';
import 'package:report_view/report_view.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: SingleChildScrollView(scrollDirection: Axis.horizontal, child: child)),
);

void main() {
  final template = sampleInvoiceTemplate();

  testWidgets('見本の帳票を、データと言語で表示する(PDF と同じ文字)', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1200, 1000);
    addTearDown(tester.view.reset);
    Future<void> pump(String language) => tester.pumpWidget(
      _host(
        ReportPageView(
          template: template,
          resolver: ReportResolver(
            template: template,
            data: template.sampleData,
            language: language,
          ),
          zoom: 2,
        ),
      ),
    );
    await pump('ja');
    expect(find.text('請求書'), findsOneWidget);
    expect(find.text('株式会社サンプル'), findsOneWidget);
    expect(find.text('部品 1'), findsOneWidget);
    expect(find.text('395,000'), findsOneWidget);
    expect(find.text('1 / 1'), findsOneWidget);
    await pump('en');
    expect(find.text('Invoice'), findsOneWidget);
    expect(find.text('Bill to'), findsOneWidget);
  });

  testWidgets('データを表示しないときは、値のパスを出す。要素の組み立てを差し込める', (tester) async {
    final tapped = <String>[];
    await tester.pumpWidget(
      _host(
        ReportPageView(
          template: template,
          resolver: ReportResolver(template: template, data: template.sampleData),
          zoom: 2,
          showData: false,
          elementBuilder: (context, e, content) => Positioned(
            left: e.x * 2,
            top: e.y * 2,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => tapped.add(e.id),
              child: content,
            ),
          ),
        ),
      ),
    );
    expect(find.text('‹customer.name›'), findsOneWidget);
    expect(find.text('株式会社サンプル'), findsNothing);
    await tester.tap(find.text('‹customer.name›'));
    expect(tapped, ['e3']);
  });

  testWidgets('バーコード: 黒い部分を描く。書き込めないデータは印を出す。人が読める文字を下に出す', (tester) async {
    ReportElement bc(String text, {BarcodeKind kind = BarcodeKind.code128}) => ReportElement(
      id: 'b',
      kind: ElementKind.barcode,
      barcodeType: kind.name,
      text: text,
      w: 70,
      h: 20,
      barcodeFit: true,
    );
    Future<void> pump(ReportElement e) => tester.pumpWidget(
      _host(
        ReportElementView(
          element: e,
          resolver: ReportResolver(template: ReportTemplate(elements: [e]), data: const {'c': 'ABC-123'}),
          zoom: 3,
        ),
      ),
    );
    await pump(bc('{c}'));
    expect(find.text('ABC-123'), findsOneWidget);
    expect(find.byIcon(Icons.error_outline), findsNothing);
    expect(
      find.descendant(of: find.byType(ReportElementView), matching: find.byType(CustomPaint)),
      findsWidgets,
    );
    await pump(bc('ABC', kind: BarcodeKind.ean13));
    expect(find.byIcon(Icons.error_outline), findsOneWidget);
  });

  test('色の読み取り', () {
    expect(parseHexColor('#FF0000'), const Color(0xFFFF0000));
    expect(parseHexColor('red'), Colors.black);
  });
}

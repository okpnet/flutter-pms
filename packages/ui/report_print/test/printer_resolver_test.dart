import 'package:flutter_test/flutter_test.dart';
import 'package:report_print/report_print.dart';

void main() {
  const resolver = PrinterResolver();
  const printers = [
    PrinterInfo(name: 'Office LJ', isDefault: true),
    PrinterInfo(name: 'Label-Zebra'),
    PrinterInfo(name: 'Broken', isAvailable: false),
  ];

  test('優先順位: アプリの指定 > 帳票の共通部 > 既定のプリンタ', () {
    var r = resolver.resolve(
      appPrinter: 'Label-Zebra',
      reportPrinter: 'Office LJ',
      printers: printers,
    );
    expect((r.printer!.name, r.source), ('Label-Zebra', PrinterSource.app));
    r = resolver.resolve(reportPrinter: 'Label-Zebra', printers: printers);
    expect((r.printer!.name, r.source), ('Label-Zebra', PrinterSource.report));
    r = resolver.resolve(printers: printers);
    expect((r.printer!.name, r.source), ('Office LJ', PrinterSource.defaultPrinter));
  });

  test('名前の比較は、空白と大文字小文字を無視する。識別子(url)でも指定できる', () {
    expect(
      resolver.resolve(appPrinter: '  label-zebra ', printers: printers).printer!.name,
      'Label-Zebra',
    );
    expect(
      resolver
          .resolve(
            appPrinter: 'ipp://x/1',
            printers: const [PrinterInfo(name: 'A', url: 'ipp://x/1')],
          )
          .printer!
          .name,
      'A',
    );
  });

  test('指定のプリンタが無い・使えないときは、別のプリンタへ回さず、決まらない(指定した名前を返す)', () {
    var r = resolver.resolve(appPrinter: 'Nothing', printers: printers);
    expect(r.isChosen, isFalse);
    expect(r.problem, PrinterProblem.specifiedNotFound);
    expect(r.specifiedName, 'Nothing');
    r = resolver.resolve(reportPrinter: 'Broken', printers: printers);
    expect(r.problem, PrinterProblem.specifiedNotFound, reason: '使えないプリンタ');
    // アプリの指定が見つからないとき、帳票の共通部の指定には回さない
    r = resolver.resolve(appPrinter: 'Nothing', reportPrinter: 'Office LJ', printers: printers);
    expect(r.problem, PrinterProblem.specifiedNotFound);
  });

  test('指定が無く、既定のプリンタも無いときは、決まらない(プレビューには切り替えない)', () {
    final r = resolver.resolve(printers: const [PrinterInfo(name: 'Label-Zebra')]);
    expect(r.problem, PrinterProblem.noPrinterAvailable);
    expect(resolver.resolve(printers: const []).problem, PrinterProblem.noPrinterAvailable);
  });
}

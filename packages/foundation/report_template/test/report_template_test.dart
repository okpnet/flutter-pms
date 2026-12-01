import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:localized_values/localized_values.dart';
import 'package:report_template/report_template.dart';
import 'package:test/test.dart';

ReportFonts _fonts() {
  // markdown_pdf が同梱するフォント(リポジトリの中の相対パス)
  Uint8List read(String name) =>
      File('../markdown_pdf/assets/fonts/$name').readAsBytesSync();
  return ReportFonts(
    regular: read('BIZUDPMincho-Regular.ttf'),
    bold: read('BIZUDPMincho-Bold.ttf'),
  );
}

int _pages(Uint8List pdf) =>
    RegExp(r"/Type */Page[^s]").allMatches(latin1.decode(pdf)).length;

void main() {
  group('データのパスと書式', () {
    final data = {
      'a': {
        'b': [
          {'c': 1},
          {'c': 2},
        ],
      },
      'n': null,
    };

    test('. と [番号] で引く。無ければ null', () {
      expect(DataPath.resolve(data, 'a.b[1].c'), 2);
      expect(DataPath.resolve(data, 'a.b[5].c'), isNull);
      expect(DataPath.resolve(data, 'a.x'), isNull);
      expect(DataPath.list(data, 'a.b'), hasLength(2));
      expect(DataPath.list(data, 'a'), isEmpty);
      expect(DataPath.exists(data, 'n'), isTrue, reason: '値が null でもキーはある');
      expect(DataPath.exists(data, 'a.zz'), isFalse);
    });

    test('number・date の書式。読めない値はそのまま', () {
      expect(ValueFormat.format(1234567.891, 'number:2'), '1,234,567.89');
      expect(ValueFormat.format(-1234, 'number:0'), '-1,234');
      expect(ValueFormat.format('1200', 'number:0'), '1,200');
      expect(ValueFormat.format('abc', 'number:0'), 'abc');
      expect(ValueFormat.format('2026-12-01', 'date:yyyy/MM/dd'), '2026/12/01');
      expect(ValueFormat.format(DateTime(2026, 1, 2)), '2026/01/02');
      expect(ValueFormat.format(null, 'number:2'), '');
    });
  });

  group('定義の JSON と検査', () {
    final t = sampleInvoiceTemplate();

    test('JSON の往復で、同じ定義に戻る', () {
      final back = ReportTemplate.fromJson(
        jsonDecode(jsonEncode(t.toJson())) as Map<String, Object?>,
      );
      expect(jsonEncode(back.toJson()), jsonEncode(t.toJson()));
      expect(back.elements, hasLength(t.elements.length));
      expect(t.nextElementId(), 'e10');
    });

    test('壊れた JSON でも失敗せず、既定で読む', () {
      final back = ReportTemplate.fromJson({
        'elements': [
          'x',
          {'kind': 'unknown'},
        ],
        'page': {'paper': 'zzz'},
      });
      expect(back.elements.single.kind, ElementKind.text);
      expect(back.page.paper, PaperSize.a4);
    });

    test('見本の帳票は、問題が無い(翻訳もそろっている)', () {
      expect(
        const ReportValidator().validate(t, languages: ['ja', 'en']),
        isEmpty,
      );
    });

    test('問題を種類で返す', () {
      final bad = t.copyWith(
        page: const PageSetup(marginMm: 15),
        elements: [
          ...t.elements,
          const ReportElement(id: 'e1', kind: ElementKind.label, labelKey: 'nothing', x: 0, y: 0),
          const ReportElement(id: 'e20', kind: ElementKind.field, binding: 'no.such', x: 20, y: 20, color: 'red'),
          const ReportElement(id: 'e21', kind: ElementKind.table, x: 20, y: 20, w: 0),
        ],
        labels: t.labelCatalog.withValue('invoice.title', 'en', ''),
      );
      final kinds = {
        for (final p in const ReportValidator().validate(bad, languages: ['en']))
          p.kind,
      };
      expect(
        kinds,
        containsAll([
          ReportProblemKind.duplicateId,
          ReportProblemKind.missingLabel,
          ReportProblemKind.unknownPath,
          ReportProblemKind.badColor,
          ReportProblemKind.incompleteTable,
          ReportProblemKind.badSize,
          ReportProblemKind.outOfPrintArea,
          ReportProblemKind.untranslatedLabel,
        ]),
      );
    });
  });

  group('文字の決定(画面と PDF で共通)', () {
    final t = sampleInvoiceTemplate();

    test('固定ラベルは言語で変わり、注入した一覧が帳票の一覧を上書きする', () {
      final ja = ReportResolver(template: t, data: t.sampleData);
      final en = ReportResolver(template: t, data: t.sampleData, language: 'en');
      expect(ja.textOf(t.elementById('e1')!), '請求書');
      expect(en.textOf(t.elementById('e1')!), 'Invoice');
      final injected = ReportResolver(
        template: t,
        data: t.sampleData,
        language: 'en',
        injectedLabels: LabelCatalog.fromJson({
          'labels': {
            'invoice.title': {'en': 'Tax Invoice'},
          },
        }),
      );
      expect(injected.textOf(t.elementById('e1')!), 'Tax Invoice');
      expect(injected.label('invoice.total'), 'Total');
    });

    test('値・書式・ページ・表の行', () {
      final r = ReportResolver(template: t, data: t.sampleData);
      expect(r.textOf(t.elementById('e3')!), '株式会社サンプル');
      expect(r.textOf(t.elementById('e5')!), '2026/12/01');
      expect(r.textOf(t.elementById('e8')!), '395,000');
      expect(r.textOf(t.elementById('e9')!, page: 1), '1 / 1');
      final table = t.elementById('e6')!;
      expect(r.headerOf(table), ['品名', '数量', '単価', '金額']);
      expect(r.rowsOnPage(table, 1).first, ['部品 1', '10', '1,300', '13,000']);
      expect(r.rowsOnPage(table, 2), isEmpty);
    });

    test('表の行が多いと、ページが増える(1 ページ目 22 行、2 ページ目からデータ部の全体で 24 行)', () {
      final table = sampleInvoiceTemplate().elementById('e6')!;
      expect(table.rowsPerPage, 22);
      final data = {
        ...t.sampleData,
        'items': [
          for (var i = 0; i < 60; i++)
            {'name': 'n$i', 'quantity': 1, 'price': 1, 'amount': 1},
        ],
      };
      final r = ReportResolver(template: t, data: data);
      expect(r.pageCount, 3);
      expect(r.rowsOnPage(table, 1), hasLength(22));
      expect(r.rowsOnPage(table, 2), hasLength(24));
      expect(r.rowsOnPage(table, 3), hasLength(14));
      expect(r.textOf(t.elementById('e9')!, page: 2), '2 / 3');
    });
  });

  group('PDF の出力', () {
    test('PDF を作る(%PDF で始まる。ページ数は表の行数で決まる)', () async {
      final t = sampleInvoiceTemplate();
      const renderer = ReportPdfRenderer();
      final one = await renderer.render(t, fonts: _fonts(), data: t.sampleData);
      expect(String.fromCharCodes(one.take(5)), '%PDF-');
      final many = await renderer.render(
        t,
        fonts: _fonts(),
        language: 'en',
        data: {
          ...t.sampleData,
          'items': [
            for (var i = 0; i < 60; i++)
              {'name': 'n$i', 'quantity': 1, 'price': 1, 'amount': 1},
          ],
        },
      );
      final out = Platform.environment['REPORT_TEMPLATE_OUT'];
      if (out != null && out.isNotEmpty) {
        File('$out/sample_invoice_ja.pdf').writeAsBytesSync(one);
        File('$out/sample_invoice_en_3pages.pdf').writeAsBytesSync(many);
      }
      expect(_pages(one), 1);
      expect(_pages(many), 3);
    });
  });
}

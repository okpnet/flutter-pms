import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:report_template/report_template.dart';
import 'package:test/test.dart';

ReportFonts _fonts() {
  Uint8List read(String n) =>
      File('../markdown_pdf/assets/fonts/$n').readAsBytesSync();
  return ReportFonts(
    regular: read('BIZUDPMincho-Regular.ttf'),
    bold: read('BIZUDPMincho-Bold.ttf'),
  );
}

int _pages(Uint8List pdf) =>
    RegExp(r'/Type */Page[^s]').allMatches(latin1.decode(pdf)).length;

String _line(int i) => jsonEncode({'name': 'n$i', 'quantity': 1, 'price': 100, 'amount': 100});

/// 行を任意のチャンクで切って流すストリーム(行の途中で切れる)。
Stream<String> _chunks(Iterable<String> lines, {int size = 37}) async* {
  final text = '${lines.join('\n')}\n';
  for (var i = 0; i < text.length; i += size) {
    yield text.substring(i, i + size > text.length ? text.length : i + size);
  }
}

void main() {
  directPrintJsonTest();
  final t = sampleInvoiceTemplate();
  final table = t.dataTable!;

  group('構成(ヘッダー部・フッター部・データ部)', () {
    test('ヘッダー部・フッター部は全ページ、データ部の表以外は先頭ページだけ。表は行が残るページ', () {
      // 3 ページ分の明細
      final r = ReportResolver(
        template: t,
        data: {
          ...t.sampleData,
          'items': [for (var i = 0; i < 60; i++) {'name': 'n$i'}],
        },
      );
      List<String> ids(int p) => [for (final e in r.placedElements(p)) e.id];
      expect(ids(1), ['e1', 'e2', 'e3', 'e4', 'e5', 'e6', 'e7', 'e8', 'e9']);
      expect(ids(2), ['e1', 'e2', 'e3', 'e4', 'e5', 'e6', 'e7', 'e8', 'e9'], reason: '表は続き');
      expect(ids(3), ['e1', 'e2', 'e3', 'e4', 'e5', 'e6', 'e7', 'e8', 'e9']);
      // 2 ページ目の表は、データ部の全体(ヘッダーの下 ~ フッターの上)
      final cont = r.placedElements(2).firstWhere((e) => e.id == 'e6');
      expect(cont.y, t.dataTopMm);
      expect(cont.h, t.dataBottomMm - t.dataTopMm);
      expect(cont.x, table.x);
    });

    test('データ部の表以外は先頭ページだけ。行が少ない(1 ページ)なら全部 1 ページ', () {
      final body = t.copyWith(
        elements: [
          ...t.elements,
          const ReportElement(id: 'note', kind: ElementKind.text, text: '備考', x: 12, y: 60, w: 30, h: 6),
        ],
      );
      final r = ReportResolver(
        template: body,
        data: {'items': [for (var i = 0; i < 50; i++) {'name': 'n$i'}]},
      );
      expect(r.pageCount, 3);
      expect([for (final e in r.placedElements(1)) e.id], contains('note'));
      expect([for (final e in r.placedElements(2)) e.id], isNot(contains('note')));
      expect(ReportResolver(template: body).pageCount, 1);
    });

    test('ヘッダー・フッターの高さと帯の位置', () {
      expect(t.headerBottomMm, 50);
      expect(t.dataTopMm, 50);
      expect(t.footerTopMm, 257);
      expect(t.dataBottomMm, 257);
    });

    test('JSON の往復(共通部の設定・要素の部)と、古い形式(部なし)の読み込み', () {
      final back = ReportTemplate.fromJson(
        jsonDecode(jsonEncode(t.copyWith(printerName: 'Office-LJ').toJson())) as Map<String, Object?>,
      );
      expect(back.headerHeightMm, 40);
      expect(back.footerHeightMm, 30);
      expect(back.printerName, 'Office-LJ');
      expect(back.elementById('e9')!.section, ReportSection.footer);
      final old = ReportTemplate.fromJson({
        'elements': [
          {'id': 'a', 'kind': 'text'},
        ],
      });
      expect(old.elements.single.section, ReportSection.body);
      expect(old.printerName, '');
      expect(old.headerHeightMm, 0);
    });

    test('検査: 帯からのはみ出し・表の部・帯が高すぎる', () {
      const v = ReportValidator();
      Set<ReportProblemKind> kinds(ReportTemplate x) => {for (final p in v.validate(x)) p.kind};
      expect(kinds(t), isEmpty);
      final moved = t.copyWith(
        elements: [
          for (final e in t.elements)
            e.id == 'e1' ? e.copyWith(y: 60) : e.id == 'e9' ? e.copyWith(y: 100) : e,
        ],
      );
      expect(kinds(moved), contains(ReportProblemKind.outOfBand));
      final tableInHeader = t.copyWith(
        elements: [
          for (final e in t.elements) e.id == 'e6' ? e.copyWith(section: ReportSection.header) : e,
        ],
      );
      expect(kinds(tableInHeader), contains(ReportProblemKind.tableNotInBody));
      expect(
        kinds(t.copyWith(headerHeightMm: 150, footerHeightMm: 120)),
        contains(ReportProblemKind.bandsTooTall),
      );
    });
  });

  group('ページ番号(開始番号だけを受け付ける)', () {
    test('{page} は開始番号から、{pages} は最後の番号、{count} はページ数', () {
      final r = ReportResolver(
        template: t.copyWith(
          elements: [
            ...t.elements,
            const ReportElement(
              id: 'n',
              section: ReportSection.footer,
              kind: ElementKind.text,
              text: '{page}/{pages}/{count}',
              x: 12,
              y: 270,
              w: 40,
              h: 6,
            ),
          ],
        ),
        data: {'items': [for (var i = 0; i < 60; i++) {'name': 'n$i'}]},
        startPage: 5,
      );
      final n = r.template.elementById('n')!;
      expect(r.pageCount, 3);
      expect(r.textOf(n, page: 1), '5/7/3');
      expect(r.textOf(n, page: 3), '7/7/3');
      expect(r.pageNumber(2), 6);
      expect(r.lastPageNumber, 7);
    });
  });

  group('データの流し込み(共通値 + 明細のテキストストリーム)', () {
    test('JSON Lines のストリームを 1 行ずつ読む。チャンクが行の途中で切れても、つながる', () async {
      final r = await ReportResolver.fromInput(
        t,
        ReportInput(common: t.sampleData, jsonLines: _chunks([for (var i = 0; i < 60; i++) _line(i)])),
      );
      expect(r.rowCountOf(table), 60);
      expect(r.pageCount, 3);
      expect(r.rowsOnPage(table, 1).first, ['n0', '1', '100', '100']);
      expect(r.rowsOnPage(table, 3).last, ['n59', '1', '100', '100']);
      expect(r.badLines, isEmpty);
    });

    test('読めない行・空行は読み飛ばし、行番号を記録する(止めない)', () async {
      final lines = [_line(0), '壊れた行', '', _line(1), '{"name": "x"', _line(2)];
      final r = await ReportResolver.fromInput(
        t,
        ReportInput(common: t.sampleData, jsonLines: Stream.fromIterable(['${lines.join('\n')}\n'])),
      );
      expect(r.rowCountOf(table), 3);
      expect(r.badLines, [2, 5]);
    });

    test('バイト列のストリーム(UTF-8。日本語・チャンクの切れ目が文字の途中でも読める)', () async {
      final bytes = utf8.encode('${[
        jsonEncode({'name': '部品 あ', 'quantity': 1}),
        jsonEncode({'name': '部品 い', 'quantity': 2}),
      ].join('\n')}\n');
      Stream<List<int>> split() async* {
        for (var i = 0; i < bytes.length; i += 5) {
          yield bytes.sublist(i, i + 5 > bytes.length ? bytes.length : i + 5);
        }
      }

      final r = await ReportResolver.fromInput(t, ReportInput.jsonLinesBytes(split(), common: t.sampleData));
      expect(r.rowsOnPage(table, 1).map((x) => x.first), ['部品 あ', '部品 い']);
    });

    test('メモリ上の rows と、共通値の中の配列でも同じ', () async {
      final a = await ReportResolver.fromInput(
        t,
        ReportInput(common: t.sampleData, rows: [for (var i = 0; i < 5; i++) {'name': 'n$i'}]),
      );
      expect(a.rowCountOf(table), 5);
      final b = await ReportResolver.fromInput(t, ReportInput(common: t.sampleData));
      expect(b.rowCountOf(table), 5, reason: 'sampleData.items');
    });

    test('大容量: 20,000 行のストリームから PDF を作る(ページ数・開始番号・読み飛ばし)', () async {
      final lines = [for (var i = 0; i < 20000; i++) _line(i)];
      lines.insert(10, 'bad');
      final result = await const ReportPdfRenderer().renderResult(
        t,
        fonts: _fonts(),
        input: ReportInput(common: t.sampleData, jsonLines: _chunks(lines, size: 4096)),
        startPage: 10,
      );
      // 1 ページ目 22 行、2 ページ目から 24 行
      expect(result.pageCount, 1 + ((20000 - 22) / 24).ceil());
      expect(result.badLines, [11]);
      expect(_pages(result.bytes), result.pageCount);
      expect(String.fromCharCodes(result.bytes.take(5)), '%PDF-');
    }, timeout: const Timeout(Duration(minutes: 3)));
  });
}

void directPrintJsonTest() {
  test('即時印刷(directPrint)は JSON で往復し、無いときは false', () {
    final t = sampleInvoiceTemplate().copyWith(directPrint: true);
    expect(ReportTemplate.fromJson(t.toJson()).directPrint, isTrue);
    expect(ReportTemplate.fromJson(const {}).directPrint, isFalse);
  });
}

import 'dart:io';
import 'dart:typed_data';

import 'package:report_template/report_template.dart';
import 'package:test/test.dart';

ReportElement _bc(
  BarcodeKind kind, {
  String text = '{code}',
  int maxLength = 10,
  bool fit = false,
  double w = 60,
  double h = 20,
  double module = 0.4,
  bool showText = true,
  TextAlignment align = TextAlignment.left,
}) => ReportElement(
  id: 'b1',
  kind: ElementKind.barcode,
  barcodeType: kind.name,
  text: text,
  maxLength: maxLength,
  barcodeFit: fit,
  w: w,
  h: h,
  moduleWidthMm: module,
  showText: showText,
  align: align,
);

double _right(BarcodeDrawing d) =>
    d.bars.map((b) => b.left + b.width).reduce((a, b) => a > b ? a : b);
double _left(BarcodeDrawing d) =>
    d.bars.map((b) => b.left).reduce((a, b) => a < b ? a : b);

void main() {
  group('大きさ(最大文字数で固定)', () {
    test('1 次元は、最大文字数が増えると幅が増え、高さは変わらない', () {
      final a = BarcodeLayout.naturalSize(_bc(BarcodeKind.code128, maxLength: 10));
      final b = BarcodeLayout.naturalSize(_bc(BarcodeKind.code128, maxLength: 20));
      expect(b.w, greaterThan(a.w));
      expect(a.h, 20);
      expect(b.h, 20);
      // Code128: 11 モジュール × 文字数 + 35(開始・検査・終了)
      final modules = BarcodeLayout.modulesForLength(BarcodeKind.code128, 10);
      expect(modules, 145);
      expect(a.w, closeTo((modules + 20) * 0.4, 1e-9), reason: '余白は左右 10 モジュール');
    });

    test('2 次元(QR・DataMatrix)は、縦横が同じに変わる(文字の高さを足す)', () {
      final small = BarcodeLayout.naturalSize(
        _bc(BarcodeKind.qrCode, maxLength: 10, showText: false),
      );
      final large = BarcodeLayout.naturalSize(
        _bc(BarcodeKind.qrCode, maxLength: 200, showText: false),
      );
      expect(small.w, small.h);
      expect(large.w, large.h);
      expect(large.w, greaterThan(small.w));
      final withText = BarcodeLayout.naturalSize(_bc(BarcodeKind.qrCode, maxLength: 10));
      expect(withText.w, small.w);
      expect(withText.h, greaterThan(withText.w));
      final dm = BarcodeLayout.naturalSize(
        _bc(BarcodeKind.dataMatrix, maxLength: 10, showText: false),
      );
      expect(dm.w, dm.h);
    });

    test('桁数の決まった種類は、最大文字数に関係なく同じ幅(EAN-13・UPC-A = 95、EAN-8 = 67 モジュール)', () {
      for (final (k, m) in [
        (BarcodeKind.ean13, 95),
        (BarcodeKind.ean8, 67),
        (BarcodeKind.upcA, 95),
      ]) {
        expect(BarcodeLayout.modulesForLength(k, 1), m);
        expect(BarcodeLayout.modulesForLength(k, 50), m);
      }
    });
  });

  group('描画', () {
    test('固定のとき、データが短くても幅は同じ。空きは位置(左・中央・右)に寄せる', () {
      final e = _bc(BarcodeKind.code39, maxLength: 12);
      final size = BarcodeLayout.naturalSize(e);
      final boxed = e.copyWith(w: size.w);
      final left = BarcodeLayout.layout(boxed, 'AB');
      final right = BarcodeLayout.layout(boxed.copyWith(align: TextAlignment.right), 'AB');
      final center = BarcodeLayout.layout(boxed.copyWith(align: TextAlignment.center), 'AB');
      expect(left.valid, isTrue);
      expect(left.shrunk, isFalse);
      expect(_left(left), closeTo(10 * 0.4, 1e-6), reason: '左の余白 10 モジュール');
      expect(_right(right), closeTo(size.w - 10 * 0.4, 0.41), reason: '右の余白(終わりの隙間 1 モジュール以内)');
      expect(_left(center), greaterThan(_left(left)));
      expect(_left(center), lessThan(_left(right)));
    });

    test('固定で、最大文字数を超えるデータは、箱に収まるよう縮めて描く', () {
      final e = _bc(BarcodeKind.code128, maxLength: 5);
      final size = BarcodeLayout.naturalSize(e);
      final boxed = e.copyWith(w: size.w);
      final ok = BarcodeLayout.layout(boxed, 'ABCDE');
      final over = BarcodeLayout.layout(boxed, 'ABCDEFGHIJ');
      expect(ok.shrunk, isFalse);
      expect(over.shrunk, isTrue);
      expect(_right(over), lessThanOrEqualTo(size.w + 1e-6));
    });

    test('箱に合わせるとき、1 次元は箱の幅いっぱい、2 次元は正方形を保つ', () {
      final one = BarcodeLayout.layout(
        _bc(BarcodeKind.code128, fit: true, w: 80, h: 25),
        '12345',
      );
      final unit = 80 / (BarcodeLayout.modulesOf(BarcodeKind.code128, '12345') + 20);
      expect(_left(one), closeTo(10 * unit, 1e-6));
      expect(_right(one), closeTo(80 - 10 * unit, 1e-6));
      final qr = BarcodeLayout.layout(
        _bc(BarcodeKind.qrCode, fit: true, w: 40, h: 30, showText: false),
        'HELLO',
      );
      final w = _right(qr) - _left(qr);
      final h = qr.bars.map((b) => b.top + b.height).reduce((a, b) => a > b ? a : b) -
          qr.bars.map((b) => b.top).reduce((a, b) => a < b ? a : b);
      expect(w, closeTo(h, 0.5), reason: '正方形');
      expect(h, lessThanOrEqualTo(30));
    });

    test('書き込めないデータは valid = false(EAN の桁・数字以外・空)', () {
      expect(BarcodeLayout.layout(_bc(BarcodeKind.ean13), 'ABC').valid, isFalse);
      expect(BarcodeLayout.layout(_bc(BarcodeKind.itf), '12A4').valid, isFalse);
      expect(BarcodeLayout.layout(_bc(BarcodeKind.code128), '').valid, isFalse);
      final ok = BarcodeLayout.layout(_bc(BarcodeKind.ean13), '4901234567894');
      expect(ok.valid, isTrue);
      expect(ok.bars, isNotEmpty);
    });

    test('主なバーコードがすべて描ける', () {
      const data = {
        BarcodeKind.code128: 'ABC-123',
        BarcodeKind.code39: 'ABC123',
        BarcodeKind.ean13: '4901234567894',
        BarcodeKind.ean8: '49012347',
        BarcodeKind.upcA: '012345678905',
        BarcodeKind.itf: '123456',
        BarcodeKind.qrCode: 'https://example.com/x',
        BarcodeKind.dataMatrix: 'DM-001',
      };
      expect(data.keys.toSet(), BarcodeKind.values.toSet());
      for (final e in data.entries) {
        final d = BarcodeLayout.layout(_bc(e.key, fit: true, w: 60, h: 30), e.value);
        expect(d.valid, isTrue, reason: e.key.name);
        expect(d.bars, isNotEmpty, reason: e.key.name);
      }
    });
  });

  group('帳票の中のバーコード', () {
    ReportTemplate template(ReportElement e) => ReportTemplate(
      page: const PageSetup(),
      elements: [e.copyWith(x: 20, y: 20)],
      sampleData: const {'code': 'ABC123', 'long': 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'},
    );

    test('JSON の往復と、検査(空・書き込めない・最大文字数超え・変数のパス)', () {
      final e = _bc(BarcodeKind.code128, maxLength: 10).copyWith(w: 80);
      final back = ReportTemplate.fromJson(template(e).toJson());
      expect(back.elements.single.barcodeKind, BarcodeKind.code128);
      expect(back.elements.single.maxLength, 10);
      expect(back.elements.single.barcodeFit, isFalse);
      const v = ReportValidator();
      Set<ReportProblemKind> kinds(ReportElement x) => {
        for (final p in v.validate(template(x))) p.kind,
      };
      expect(kinds(e), isNot(contains(ReportProblemKind.barcodeInvalid)));
      expect(kinds(e.copyWith(text: '')), contains(ReportProblemKind.barcodeEmpty));
      expect(kinds(e.copyWith(text: '{long}')), contains(ReportProblemKind.barcodeTooLong));
      expect(
        kinds(e.copyWith(text: '{long}', barcodeFit: true)),
        isNot(contains(ReportProblemKind.barcodeTooLong)),
      );
      expect(kinds(e.copyWith(barcodeType: 'ean13')), contains(ReportProblemKind.barcodeInvalid));
      expect(kinds(e.copyWith(text: '{nothing}')), contains(ReportProblemKind.unknownPath));
    });

    test('PDF にできる(データを差し込む)。全種類の見本は REPORT_TEMPLATE_OUT に出す', () async {
      Uint8List read(String n) =>
          File('../markdown_pdf/assets/fonts/$n').readAsBytesSync();
      final fonts = ReportFonts(
        regular: read('BIZUDPMincho-Regular.ttf'),
        bold: read('BIZUDPMincho-Bold.ttf'),
      );
      final t = template(_bc(BarcodeKind.qrCode, maxLength: 20, w: 30, h: 36));
      final bytes = await const ReportPdfRenderer().render(t, fonts: fonts, data: t.sampleData);
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
      final out = Platform.environment['REPORT_TEMPLATE_OUT'];
      if (out != null && out.isNotEmpty) {
        final all = ReportTemplate(
          elements: [
            for (final (i, k) in BarcodeKind.values.indexed)
              _bc(
                k,
                text: k.numericOnly ? '490123456789' : 'ABC-123',
                maxLength: 12,
                fit: i.isOdd,
              ).copyWith(id: 'b$i', x: 15, y: 15.0 + i * 30, w: 90, h: 24),
          ],
        );
        File('$out/barcodes.pdf').writeAsBytesSync(
          await const ReportPdfRenderer().render(all, fonts: fonts),
        );
      }
    });
  });
}

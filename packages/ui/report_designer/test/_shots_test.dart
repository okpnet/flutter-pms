// 画面の画像を出す確認用(通常の `flutter test` では実行しない)。
// 実行: 環境変数 PMS_SHOT_DIR に出力先を入れて `flutter test test/_shots_test.dart`。
// 日本語の文字・記号は、Windows の NotoSansJP・Flutter の MaterialIcons を読み込んで描く(テストの既定の字形は四角になるため)。
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:report_designer/src/app/designer_labels.dart';
import 'package:report_designer/report_designer.dart';
import 'package:report_designer/src/view_model/designer_view_model.dart';
import 'package:report_template/report_template.dart';

import 'support/fakes.dart';

final _out = Platform.environment['PMS_SHOT_DIR'] ?? '';

Future<void> _loadFont(String family, String path) async {
  final bytes = await File(path).readAsBytes();
  final loader = FontLoader(family)
    ..addFont(Future.value(ByteData.view(bytes.buffer)));
  await loader.load();
}

Future<void> _shot(WidgetTester tester, String name) async {
  await tester.runAsync(() async {
    final view = tester.binding.renderViews.first;
    final layer = view.debugLayer! as OffsetLayer;
    final image = await layer.toImage(Offset.zero & view.size, pixelRatio: 1);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    await File('$_out/designer_$name.png').writeAsBytes(data!.buffer.asUint8List());
  });
}

void main() {
  testWidgets('帳票作成の画面を画像にする', skip: _out.isEmpty, (tester) async {
    await tester.runAsync(() async {
      for (final f in ['Meiryo', 'Yu Gothic UI', 'Hiragino Sans', 'Roboto']) {
        await _loadFont(f, r'C:\Windows\Fonts\NotoSansJP-VF.ttf');
      }
      final flutterRoot = Platform.environment['FLUTTER_ROOT'] ?? '';
      final icons = File('$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
      if (icons.existsSync()) await _loadFont('MaterialIcons', icons.path);
    });
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1700, 1000);
    addTearDown(tester.view.reset);
    late DesignerViewModel vm;
    await tester.pumpWidget(
      ReportDesignerApp(
        labels: designerLabels(),
        viewModel: () => vm = makeViewModel(FakeFiles()),
      ),
    );
    await tester.pump();
    vm.setZoom(2.6);
    vm.select('e6');
    await tester.pump();
    await _shot(tester, '1_ja_table');
    vm.select('e3');
    vm.setPreviewLanguage('en');
    vm.setUiLanguage('en');
    await tester.pump();
    await _shot(tester, '2_en_field');
    vm.select(null);
    await tester.pump();
    await tester.tap(find.text('Labels').last);
    await tester.pumpAndSettle();
    await _shot(tester, '3_en_labels');

    // バーコードと複数選択
    vm.setUiLanguage('ja');
    vm.setPreviewLanguage('ja');
    vm.setSampleDataText('{"code":"ABC-12345","ean":"4901234567894","url":"https://example.com/p/1001"}');
    vm.newBlank();
    vm.setSampleDataText('{"code":"ABC-12345","ean":"4901234567894","url":"https://example.com/p/1001"}');
    vm.addElement(ElementKind.barcode);
    vm.updateSelected((e) => e.copyWith(x: 15, y: 20, h: 18, maxLength: 12));
    vm.addElement(ElementKind.barcode);
    vm.updateSelected((e) => e.copyWith(barcodeType: 'ean13', text: '{ean}', x: 70, y: 22, h: 18));
    vm.addElement(ElementKind.barcode);
    vm.updateSelected((e) => e.copyWith(barcodeType: 'qrCode', text: '{url}', x: 15, y: 60, maxLength: 30));
    vm.addElement(ElementKind.barcode);
    vm.updateSelected((e) => e.copyWith(barcodeType: 'qrCode', text: '{url}', barcodeFit: true, x: 90, y: 60, w: 50, h: 30));
    vm.select('e1');
    vm.select('e2', additive: true);
    vm.select('e3', additive: true);
    await tester.pump();
    await tester.tap(find.text('要素').last);
    await tester.pumpAndSettle();
    await _shot(tester, '4_barcodes_multi');
  });
}

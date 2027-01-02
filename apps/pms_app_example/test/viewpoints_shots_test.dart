// 目視で確かめたい画面(バーコード・作業実績・購買の台帳)を、3 つの大きさで PNG にする。
// サーバーの要らない見本のデータで描く。画像は目安(テストの描画。実機と書体・アイコンが違う)。
//
// 通常の `flutter test` では実行しない。実行: PMS_VIEWPOINTS=1 と PMS_VIEWPOINTS_SHOT_DIR=<出力先>。
// CI(`viewpoints.yml`)は成果物 `viewpoint-screens` として保存する。
@Tags(['viewpoints'])
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter/widgets.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:theme_lib/theme_lib.dart' show themeManagerProvider;

import 'support/example_harness.dart';

final _out = Platform.environment['PMS_VIEWPOINTS_SHOT_DIR'] ?? '';
final _enabled =
    Platform.environment['PMS_VIEWPOINTS'] == '1' && _out.isNotEmpty;

const _sizes = {
  'mobile': Size(390, 800),
  'tablet': Size(820, 1180),
  'pc': Size(1280, 800),
};

/// 名前 → 画面のパス。
const _targets = {
  'barcode': '/barcode',
  'work_record': '/e/workrec',
  'work_record_pick': '/e/workrecpick',
  'purchase': '/e/purchase',
  'purchase_receipt': '/e/purchaserec',
};

Future<void> _loadFonts() async {
  final jp = File(
    '../../packages/foundation/markdown_pdf/assets/fonts/BIZUDPMincho-Regular.ttf',
  );
  if (jp.existsSync()) {
    final bytes = ByteData.sublistView(jp.readAsBytesSync());
    // 画面の書体の候補(どれが選ばれても同梱の書体になる)
    for (final f in ['Meiryo', 'Yu Gothic UI', 'Hiragino Sans', 'Roboto']) {
      final loader = FontLoader(f)..addFont(Future.value(bytes));
      await loader.load();
    }
  }
  final root = Platform.environment['FLUTTER_ROOT'] ?? r'C:\flutterSDK\flutter';
  final icons = File(
    '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  if (icons.existsSync()) {
    final loader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync())));
    await loader.load();
  }
}

Future<void> _shot(WidgetTester tester, String name) async {
  await tester.runAsync(() async {
    final view = tester.binding.renderViews.first;
    final layer = view.debugLayer! as OffsetLayer;
    // レイヤーは物理の画素(論理 × 倍率)。論理の大きさの画像にするため、倍率の逆数で縮める
    final ratio = view.flutterView.devicePixelRatio;
    final image = await layer.toImage(
      Offset.zero & (view.size * ratio),
      pixelRatio: 1 / ratio,
    );
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    Directory(_out).createSync(recursive: true);
    File('$_out/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
  });
}

/// 横にスクロールできるものを、すべて右端へ送る。送れたものがあれば true。
Future<bool> _scrollRight(WidgetTester tester) async {
  var moved = false;
  for (final e in find.byType(Scrollable).evaluate()) {
    final st = (e as StatefulElement).state as ScrollableState;
    if (st.axisDirection != AxisDirection.right) continue;
    final pos = st.position;
    if (pos.maxScrollExtent > 0 && pos.pixels < pos.maxScrollExtent) {
      pos.jumpTo(pos.maxScrollExtent);
      moved = true;
    }
  }
  if (moved) await tester.pump(const Duration(milliseconds: 100));
  return moved;
}

/// ダークテーマで見る画面(台帳・編集・ダッシュボード・設定・バーコードほか)。
const _darkTargets = {
  ..._targets,
  'dashboard': '/dashboard',
  'settings': '/settings',
  'item': '/e/item',
  'item_new': '/e/item/new',
};

void main() {
  // ダークテーマ(色の直書きで、ダークで見えなくなる部分が無いかを、目で確かめる)。PC とモバイルだけ
  for (final s in _sizes.entries.where((e) => e.key != 'tablet')) {
    testWidgets('ダークテーマの画像(${s.key})', skip: !_enabled, (tester) async {
      await tester.runAsync(_loadFonts);
      final h = await ExampleHarness.start(tester, size: s.value);
      await h.login('admin', 'admin-pass');
      h.container.read(themeManagerProvider.notifier).setMode(ThemeMode.dark);
      await h.settle();
      for (final t in _darkTargets.entries) {
        await h.go(t.value);
        await h.settle();
        tester.takeException();
        await _shot(tester, 'dark_${t.key}_${s.key}');
      }
    });
  }

  for (final s in _sizes.entries) {
    testWidgets('画面の画像(${s.key})', skip: !_enabled, (tester) async {
      await tester.runAsync(_loadFonts);
      final h = await ExampleHarness.start(tester, size: s.value);
      await h.login('admin', 'admin-pass');
      for (final t in _targets.entries) {
        await h.go(t.value);
        await h.settle();
        tester.takeException(); // 画面の例外(カメラのプラグインなど)は、画像に残る表示で確かめる
        await _shot(tester, '${t.key}_${s.key}');
        // 表が横に長いときは、右端へ送った画像も残す(右の列が見える)
        if (await _scrollRight(tester)) {
          await _shot(tester, '${t.key}_${s.key}_right');
        }
      }
    });
  }
}

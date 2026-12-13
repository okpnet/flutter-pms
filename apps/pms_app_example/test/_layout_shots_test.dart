// 表の画面の構成(台帳の定型)を、画像で確認するためのテスト(通常の `flutter test` では実行しない)。
// 実行: 環境変数 PMS_SHOT_DIR に出力先を入れて `flutter test test/_layout_shots_test.dart`。
// 字形・アイコンは `_shots_test.dart` と同じ(Windows の NotoSansJP・Flutter の MaterialIcons)。
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/example_harness.dart';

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
    final image = await layer.toImage(
      Offset.zero & view.size,
      pixelRatio: 1,
    );
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    await File('$_out/$name.png').writeAsBytes(data!.buffer.asUint8List());
  });
}

void main() {
  testWidgets(
    '表の画面を画像にする',
    skip: Platform.environment['PMS_SHOT_DIR'] == null,
    (tester) async {
      await tester.runAsync(() async {
        for (final f in ['Meiryo', 'Yu Gothic UI', 'Hiragino Sans', 'Roboto']) {
          await _loadFont(f, r'C:\Windows\Fonts\NotoSansJP-VF.ttf');
        }
        await _loadFont(
          'MaterialIcons',
          r'C:\flutterSDK\flutter\bin\cache\artifacts\material_fonts\materialicons-regular.otf',
        );
      });
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(1400, 900);
      addTearDown(tester.view.reset);
      final h = await ExampleHarness.start(
        tester,
        size: const Size(1400, 900),
      );
      await h.login('admin', 'admin-pass');
      // 先頭の「ref_」は、基準にする台帳(実体の画面)。それ以外は、専用の画面
      const targets = {
        'ref_ledger_item': '/e/item',
        'ref_tree_department': '/e/department',
        'ref_nested_customer': '/e/stakeholder?f.is_customer=はい',
        'ref_nested_purchase': '/e/purdetail',
        'c01_approval_list': '/approval/sales',
        'c02_shared_files': '/auth/files',
        'c03_admin_signups': '/auth/admin/signups',
        'c04_admin_resets': '/auth/admin/resets',
        'c05_announcements': '/announcements',
        'c06_my_audits': '/quality/my-audits',
        'c07_audit_plan': '/quality/audit-plan',
        'c08_audit_run': '/quality/audit-run',
        'c09_access_bulk': '/access-control/bulk',
        'c10_manual': '/manual',
        'c11_approval_steps': '/organization/approval-steps',
        'c12_approval_defaults': '/organization/approval-defaults',
        'c13_workcalendar': '/e/workcalendar',
        'c14_mrp': '/mrp',
        'c15_work_register': '/wr',
        'c16_company': '/e/company',
        'c17_mrppending': '/e/mrppending',
      };
      for (final e in targets.entries) {
        try {
          await h.go(e.value);
          await h.settle();
          await _shot(tester, e.key);
          // ignore: avoid_print
          print('shot ${e.key} ${h.location}');
        } catch (err) {
          // ignore: avoid_print
          print('FAILED ${e.key}: $err');
        }
      }
    },
  );

  testWidgets(
    '操作したあとの表の画面を画像にする',
    skip: Platform.environment['PMS_SHOT_DIR'] == null,
    (tester) async {
      await tester.runAsync(() async {
        for (final f in ['Meiryo', 'Yu Gothic UI', 'Hiragino Sans', 'Roboto']) {
          await _loadFont(f, r'C:\Windows\Fonts\NotoSansJP-VF.ttf');
        }
        await _loadFont(
          'MaterialIcons',
          r'C:\flutterSDK\flutter\bin\cache\artifacts\material_fonts\materialicons-regular.otf',
        );
      });
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(1400, 900);
      addTearDown(tester.view.reset);
      final h = await ExampleHarness.start(
        tester,
        size: const Size(1400, 900),
      );
      await h.login('admin', 'admin-pass');
      Future<void> step(String name, Future<void> Function() body) async {
        try {
          await body();
          await h.settle();
          await _shot(tester, name);
          // ignore: avoid_print
          print('shot $name');
        } catch (err) {
          // ignore: avoid_print
          print('FAILED $name: $err');
        }
      }

      await step('d01_pattern_edit', () => h.go('/e/approvalpattern/c1404734-0000-4000-8000-000000000001'));
      await step('d02_resplan_edit', () => h.go('/e/resplan/5518c986-0000-4000-8000-000000000001'));
      await step('d03_mrp_result', () async {
        await h.go('/mrp');
        await tester.tap(find.text('MRPを実行'));
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      });
      await step('d04_access_bulk_dept', () async {
        await h.go('/access-control/bulk');
        await tester.tap(find.text('部署を選ぶ'));
        await h.settle();
        await tester.tap(find.byType(DropdownMenuItem<String>).first, warnIfMissed: false);
      });
      await step('d05_files_history', () async {
        await h.go('/auth/files');
        await tester.enterText(find.byType(TextField).first, 'manual-pdf');
        await tester.tap(find.text('履歴を表示'));
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      });
    },
  );
}

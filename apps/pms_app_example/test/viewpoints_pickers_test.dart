// 評価の観点 ③(日付・ファイルの選択)を、検査にする。
// 実体の新規の登録画面で、日付の項目(カレンダーのボタン)とファイルの項目(ファイルの選択のボタン)を操作し、3 つの大きさで、
//   日付: (a) ダイアログが画面に収まる (b) 例外が出ない (c) 取り消しで値が変わらない (d) 決定で「yyyy-MM-dd」が入る
//         (e) 範囲外・不正な値が入っていても開ける
//   ファイル: (a) 選ぶと名前が出る (b) 取り消し(null)で何も起きない (c) 選択の失敗で画面が壊れず、項目にエラーが出る
//         (d) 長い名前で溢れない
// を確かめる。OS のダイアログは仮想のもの(`VirtualFilePicker`)に差し替えてある。
//
// 通常の `flutter test` では実行しない。実行: PMS_VIEWPOINTS=1。
@Tags(['viewpoints'])
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:auth_files/auth_files.dart' show PickedFile;
import 'package:entity_screens/entity_screens.dart';
import 'package:feature_shared/feature_shared.dart' show entityCatalogProvider;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/example_harness.dart';

final _enabled = Platform.environment['PMS_VIEWPOINTS'] == '1';

const _sizes = {
  'mobile': Size(390, 800),
  'tablet': Size(820, 1180),
  'pc': Size(1280, 800),
};

bool _inside(Rect r, Size s) =>
    r.left >= -0.5 &&
    r.top >= -0.5 &&
    r.right <= s.width + 0.5 &&
    r.bottom <= s.height + 0.5;

void main() {
  for (final e in _sizes.entries) {
    testWidgets(
      '日付の選択(${e.key})',
      skip: !_enabled,
      timeout: const Timeout(Duration(minutes: 30)),
      (tester) async {
        final h = await ExampleHarness.start(tester, size: e.value);
        await h.login('admin', 'admin-pass');
        final catalog = h.container.read(entityCatalogProvider);
        final problems = <String>[];
        var checked = 0;
        for (final key in catalog.entityKeys) {
          final def = catalog.repository(key)?.definition;
          if (def == null) continue;
          final f = def.fields
              .where((f) => f.kind == FieldKind.date && f.inEdit && !f.hidden)
              .firstOrNull;
          if (f == null) continue;
          await h.go('/e/$key/new');
          tester.takeException();
          final field = find.byWidgetPredicate(
            (w) =>
                w is TextField && w.decoration?.hintText == 'yyyy-MM-dd',
          );
          if (field.evaluate().isEmpty) continue;
          final icon = find.descendant(
            of: field.first,
            matching: find.byIcon(Icons.calendar_today),
          );
          if (icon.evaluate().isEmpty) continue;
          checked++;
          final tag = '$key.${f.key}';
          String text() =>
              tester.widget<TextField>(field.first).controller!.text;

          await Scrollable.ensureVisible(tester.element(icon.first), alignment: 0.5);
          await tester.pump();
          Future<bool> open() async {
            await tester.tap(icon.first, warnIfMissed: false);
            await tester.pump(const Duration(milliseconds: 100));
            await tester.pump(const Duration(milliseconds: 400));
            return find.byType(DatePickerDialog).evaluate().isNotEmpty;
          }

          Future<void> press(bool ok) async {
            final buttons = find.descendant(
              of: find.byType(DatePickerDialog),
              matching: find.byType(TextButton),
            );
            await tester.tap(ok ? buttons.last : buttons.first);
            await tester.pump(const Duration(milliseconds: 100));
            await tester.pump(const Duration(milliseconds: 400));
          }

          // (1) 空で開く → 取り消し → 値は空のまま
          if (!await open()) {
            problems.add('$tag: カレンダーを押しても開かない');
            continue;
          }
          final box = tester.getRect(find.byType(DatePickerDialog));
          if (!_inside(box, e.value)) problems.add('$tag: ダイアログが画面に収まらない $box');
          if (tester.takeException() != null) problems.add('$tag: 開くときに例外');
          await press(false);
          if (find.byType(DatePickerDialog).evaluate().isNotEmpty) {
            problems.add('$tag: 取り消しで閉じない');
          }
          if (text().isNotEmpty) problems.add('$tag: 取り消しで値が変わった "${text()}"');

          // (2) 開く → 決定 → yyyy-MM-dd が入る
          await open();
          await press(true);
          if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(text())) {
            problems.add('$tag: 決定した値が yyyy-MM-dd でない "${text()}"');
          }

          // (3) 範囲外・不正な値が入っていても開ける
          for (final bad in ['1800-01-01', '2300-12-31', 'abc', '2026-13-45']) {
            await tester.enterText(field.first, bad);
            await tester.pump();
            final opened = await open();
            final ex = tester.takeException();
            if (ex != null) {
              problems.add('$tag: "$bad" で開くと例外 ${ex.runtimeType}');
              // 例外のあとは画面を作り直す
              await h.go('/e/$key/new');
              tester.takeException();
              break;
            }
            if (!opened) {
              problems.add('$tag: "$bad" で開かない');
              continue;
            }
            await press(false);
          }
        }
        // ignore: avoid_print
        print('日付(${e.key}): $checked 画面 / 指摘 ${problems.length}');
        for (final p in problems) {
          // ignore: avoid_print
          print('  $p');
        }
        expect(checked, greaterThan(0));
        expect(problems, isEmpty);
      },
    );

    testWidgets(
      'ファイルの選択(${e.key})',
      skip: !_enabled,
      timeout: const Timeout(Duration(minutes: 30)),
      (tester) async {
        final h = await ExampleHarness.start(tester, size: e.value);
        await h.login('admin', 'admin-pass');
        final catalog = h.container.read(entityCatalogProvider);
        final problems = <String>[];
        var checked = 0;
        final longName = '${'とても長いファイルの名前' * 8}.pdf';
        for (final key in catalog.entityKeys) {
          final def = catalog.repository(key)?.definition;
          if (def == null) continue;
          final f = def.fields
              .where((f) => f.kind == FieldKind.file && f.inEdit && !f.hidden)
              .firstOrNull;
          if (f == null) continue;
          await h.go('/e/$key/new');
          tester.takeException();
          final upload = find.byKey(ValueKey('fileUpload:${f.key}'));
          if (upload.evaluate().isEmpty) continue;
          checked++;
          final tag = '$key.${f.key}';
          final name = find.byKey(ValueKey('fileName:${f.key}'));

          Future<void> tapUpload() async {
            await Scrollable.ensureVisible(tester.element(upload), alignment: 0.5);
            await tester.pump();
            await tester.tap(upload, warnIfMissed: false);
            await tester.pump(const Duration(milliseconds: 100));
            await tester.pump(const Duration(milliseconds: 100));
          }

          // (1) 取り消し(null)
          h.picker.error = null;
          h.picker.next = null;
          await tapUpload();
          if (tester.takeException() != null) problems.add('$tag: 取り消しで例外');
          if (name.evaluate().isNotEmpty) problems.add('$tag: 取り消しで名前が出た');

          // (2) 失敗
          h.picker.error = StateError('検査のための失敗');
          await tapUpload();
          if (tester.takeException() != null) problems.add('$tag: 失敗で例外');
          if (name.evaluate().isNotEmpty) problems.add('$tag: 失敗で名前が出た');
          h.picker.error = null;

          // (3) 長い名前
          h.picker.next = PickedFile(
            name: longName,
            bytes: Uint8List.fromList([1, 2, 3]),
            mimeType: 'application/pdf',
          );
          await tapUpload();
          if (name.evaluate().isEmpty) {
            problems.add('$tag: 選んでも名前が出ない');
          } else {
            final r = tester.getRect(name.first);
            if (!_inside(r, e.value)) problems.add('$tag: 長い名前が画面に収まらない $r');
          }
          final ex = tester.takeException();
          if (ex != null) problems.add('$tag: 長い名前で例外 ${ex.runtimeType}');

          // (4) 別のファイルに差し替え
          h.picker.next = PickedFile(
            name: 'b.txt',
            bytes: Uint8List.fromList([4]),
            mimeType: 'text/plain',
          );
          await tapUpload();
          if (name.evaluate().isEmpty ||
              find.descendant(of: name, matching: find.text('b.txt')).evaluate().isEmpty) {
            problems.add('$tag: 差し替えた名前にならない');
          }
        }
        // ignore: avoid_print
        print('ファイル(${e.key}): $checked 画面 / 指摘 ${problems.length}');
        for (final p in problems) {
          // ignore: avoid_print
          print('  $p');
        }
        expect(problems, isEmpty);
      },
    );
  }
}

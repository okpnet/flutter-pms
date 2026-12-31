// 評価の観点 ②(表示項目に過不足がないか)を、検査にする(段階 2)。
// 実体の画面(台帳・新規の編集)を PC の大きさで開き、実体の定義の「隠していない項目」の名称(EntityLabels)が、
// 描かれた文字(Text・入力欄のラベル)に出ているかを突き合わせる(モレ)。

//
// 通常の `flutter test` では実行しない。実行: PMS_VIEWPOINTS=1(結果を書くのは PMS_VIEWPOINTS_WRITE=1)。
//   $env:PMS_VIEWPOINTS='1'; flutter test test/viewpoints_fields_test.dart --tags viewpoints
// 機械の結果は参考で、C / NC の判断(評価の記録)は利用者が決める。結果は evaluation/auto/<id>.json の fields。
@Tags(['viewpoints'])
library;

import 'dart:convert';
import 'dart:io';

import 'package:entity_screens/entity_screens.dart';
import 'package:flgtable_lib/flgtable_lib.dart' show FlgTable;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/example_harness.dart';

final _enabled = Platform.environment['PMS_VIEWPOINTS'] == '1';
final _write = Platform.environment['PMS_VIEWPOINTS_WRITE'] == '1';

/// 画面に描かれた文字(Text・入力欄のラベル・チップ・ツールチップの文字)をすべて集める。
Set<String> _rendered(WidgetTester tester) {
  final out = <String>{};
  for (final w in tester.widgetList<Text>(find.byType(Text))) {
    final s = w.data ?? w.textSpan?.toPlainText();
    if (s != null && s.isNotEmpty) {
      out.add(s.trim());
    }
  }
  for (final w in tester.widgetList<InputDecorator>(
    find.byType(InputDecorator),
  )) {
    final l = w.decoration.labelText;
    if (l != null && l.isNotEmpty)
      out.add(l.replaceAll(RegExp(r'\s*\*$'), '').trim());
  }
  return out;
}

/// 入力欄のラベル(必須の * は除く)。
List<String> _decoratorLabels(WidgetTester tester) => [
  for (final w in tester.widgetList<InputDecorator>(
    find.byType(InputDecorator),
  ))
    if (w.decoration.labelText != null && w.decoration.labelText!.isNotEmpty)
      w.decoration.labelText!.replaceAll(RegExp(r'\s*\*$'), '').trim(),
];

/// 台帳に出る共通の列(更新日時・更新者。定義の項目ではなく、台帳が足す)。
const commonColumns = <String>{entityUpdateAtKey, entityUpdaterKey};

bool _shown(Set<String> rendered, String label) =>
    rendered.contains(label) ||
    rendered.any((s) => s.contains(label)); // 「名称 *」・「名称(単位)」のような飾り

void main() {
  final screens = [
    for (final s
        in (jsonDecode(File('evaluation/manifest.json').readAsStringSync())
                as Map<String, Object?>)['screens']!
            as List)
      if ((s as Map<String, Object?>)['entity'] != null) s,
  ];

  testWidgets(
    '項目の過不足(台帳の列・編集の項目と、実体の定義)',
    skip: !_enabled,
    timeout: const Timeout(Duration(minutes: 30)),
    (tester) async {
      final h = await ExampleHarness.start(tester, size: const Size(1280, 800));
      await h.login('admin', 'admin-pass');
      final results = <String, Map<String, Object?>>{};
      for (final s in screens) {
        final id = s['id']! as String;
        final key = s['entity']! as String;
        final found = <String, Object?>{};

        await h.go(s['path']! as String);
        tester.takeException();
        final listPage = find.byType(EntityListPage);
        if (listPage.evaluate().isNotEmpty) {
          final scope = tester.widget<EntityListPage>(listPage.first).scope;
          final def = scope.catalog.definition(key);
          // 木の台帳は、列ではなく「題名の木」で描く(列の見出しが無い)ため、台帳の突き合わせから外す
          if (def != null && !def.isTree) {
            final rendered = _rendered(tester);
            final missing = [
              for (final f in def.fields)
                if (f.inList &&
                    !f.hidden &&
                    !_shown(rendered, scope.labels.field(key, f.key)))
                  f.key,
            ];
            // 不要: 描かれた列のうち、定義に無い項目(更新日時・更新者・ID などの共通の列は除く)
            final known = {for (final f in def.fields) f.key, ...commonColumns};
            final tables = find.byType(FlgTable<EntityRecord>);
            final extra = [
              if (tables.evaluate().isNotEmpty)
                for (final c
                    in tester
                        .widget<FlgTable<EntityRecord>>(tables.first)
                        .columns)
                  if (c.visible && !known.contains(c.key)) c.key,
            ];
            found['list'] = {
              'extra': extra,
              'checked': def.fields.where((f) => f.inList && !f.hidden).length,
              'missing': missing,
            };
          }
        }

        await h.go('/e/$key/new');
        tester.takeException();
        final editPage = find.byType(EntityEditPage);
        if (editPage.evaluate().isNotEmpty) {
          final scope = tester.widget<EntityEditPage>(editPage.first).scope;
          final def = scope.catalog.definition(key);
          if (def != null) {
            final rendered = _rendered(tester);
            final missing = [
              for (final f in def.fields)
                if (f.inEdit &&
                    !f.hidden &&
                    !_shown(rendered, scope.labels.field(key, f.key)))
                  f.key,
            ];
            // 不要: 入力欄のラベルのうち、定義のどの項目の名称にも当たらないもの
            final names = [
              for (final f in def.fields) scope.labels.field(key, f.key),
            ];
            final extra = [
              for (final l in _decoratorLabels(tester))
                if (!names.any((n) => l.contains(n) || n.contains(l))) l,
            ];
            found['edit'] = {
              'extra': extra,
              'checked': def.fields.where((f) => f.inEdit && !f.hidden).length,
              'missing': missing,
            };
          }
        }
        while (tester.takeException() != null) {}
        results[id] = {'path': s['path'], 'fields': found};
      }
      if (_write) {
        for (final r in results.entries) {
          final f = File('evaluation/auto/${r.key}.json');
          final data =
              jsonDecode(f.existsSync() ? f.readAsStringSync() : '{}')
                  as Map<String, Object?>;
          data['id'] = r.key;
          data['path'] = r.value['path'];
          data['fields'] = r.value['fields'];
          f.writeAsStringSync(const JsonEncoder.withIndent('  ').convert(data));
        }
      }
      final bad = {
        for (final r in results.entries)
          if ((r.value['fields']! as Map).values.any(
            (v) =>
                ((v! as Map)['missing']! as List).isNotEmpty ||
                ((v)['extra']! as List).isNotEmpty,
          ))
            r.key: r.value['fields'],
      };
      // ignore: avoid_print
      var checked = 0;
      for (final r in results.values) {
        for (final v in (r['fields']! as Map).values) {
          checked += (v! as Map)['checked']! as int;
        }
      }
      // ignore: avoid_print
      print('項目のモレ: ${bad.length} / ${results.length} 画面(突き合わせた項目 $checked 件)');
      expect(
        bad,
        isEmpty,
        reason: const JsonEncoder.withIndent('  ').convert(bad),
      );
    },
  );
}

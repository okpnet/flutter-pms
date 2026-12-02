import 'package:app_shell/app_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

List<String> _labels(List<BreadcrumbItem> l) => [for (final i in l) i.label];

void main() {
  group('composeBreadcrumbs', () {
    test('枠のグループと項目が先頭になり、見出しと同じ名前は出さない', () {
      expect(
        _labels(composeBreadcrumbs(title: '配送区分台帳', explicit: const [], scopeGroup: '営業', scopeItem: '配送区分台帳')),
        ['営業'],
      );
      expect(
        _labels(composeBreadcrumbs(title: '標準原価照会', explicit: const [], scopeGroup: '品目', scopeItem: '品目の照会')),
        ['品目', '品目の照会'],
      );
    });

    test('画面の指定は、枠のグループの続きになる。機能のグループ名は、枠があれば使わない', () {
      expect(
        _labels(
          composeBreadcrumbs(
            title: '受注の編集',
            explicit: const [BreadcrumbItem('受注'), BreadcrumbItem('編集')],
            group: '作業実績',
            scopeGroup: '営業',
            scopeItem: '受注',
          ),
        ),
        ['営業', '受注', '編集'],
      );
      expect(
        _labels(composeBreadcrumbs(title: '受注', explicit: const [], group: '営業')),
        ['営業'],
        reason: '枠が無いとき(example)は、機能のグループ名',
      );
    });

    test('同じ名前が続くときは 1 つにする(グループと項目が同じ会社情報)', () {
      expect(
        _labels(composeBreadcrumbs(title: '会社情報の編集', explicit: const [], scopeGroup: '会社情報', scopeItem: '会社情報')),
        ['会社情報'],
      );
    });
  });

  testWidgets('パンくずを指定しない画面にも、枠のグループが出る', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: ScreenTrail(
          group: '営業',
          item: '配送区分台帳',
          child: ScreenScaffold(title: '配送区分台帳', body: SizedBox()),
        ),
      ),
    );
    expect(find.text('営業'), findsOneWidget);
    expect(find.text('配送区分台帳'), findsOneWidget);
  });
}

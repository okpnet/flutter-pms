import 'package:flgtable_lib/flgtable_lib.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('行の書式の規則: 当てはまる行だけグレーアウトする', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: SizedBox(
              height: 300,
              child: FlgTable<Map<String, String>>(
                columns: [
                  ColumnDefinition<Map<String, String>>(
                    key: 'a',
                    label: 'A',
                    getter: (m) => m['a'] ?? '',
                  ),
                ],
                items: const [
                  {'a': '通常', 'off': ''},
                  {'a': '取消', 'off': '1'},
                ],
                rowStyles: [
                  RowStyleRule<Map<String, String>>(
                    when: (m) => m['off'] == '1',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('row.styled.0')), findsNothing);
    final o = tester.widget<Opacity>(find.byKey(const Key('row.styled.1')));
    expect(o.opacity, 0.45);
  });
}

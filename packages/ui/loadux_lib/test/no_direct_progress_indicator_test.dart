import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// 読み込み中の表示は、このライブラリ(`LoadingIndicator`・`LoadingBar`)を使う。
/// `CircularProgressIndicator`・`LinearProgressIndicator` を直接使うと、見た目(`LoadingTheme`)がそろわない。
/// 検査の対象は、`packages`・`apps` の `lib`(このライブラリと `theme_lib`、生成物、`example` は除く)。
void main() {
  test('読み込みの円・バーを、直接使わない', () {
    final root = Directory('../../..');
    expect(Directory('${root.path}/packages').existsSync(), isTrue);
    final pattern = RegExp(r'\b(Circular|Linear)ProgressIndicator\b');
    final violations = <String>[];
    for (final top in ['packages', 'apps']) {
      for (final f in Directory('${root.path}/$top').listSync(recursive: true).whereType<File>()) {
        final p = f.path.replaceAll('\\', '/');
        if (!p.endsWith('.dart') || p.endsWith('.g.dart')) continue;
        if (!p.contains('/lib/')) continue;
        if (p.contains('/example/') || p.contains('/ephemeral/') || p.contains('/.dart_tool/') || p.contains('/build/')) continue;
        if (p.contains('/packages/ui/loadux_lib/') || p.contains('/packages/ui/theme_lib/')) continue;
        final lines = f.readAsLinesSync();
        for (var i = 0; i < lines.length; i++) {
          if (lines[i].trimLeft().startsWith('//')) continue;
          if (pattern.hasMatch(lines[i])) violations.add('${p.split('/flutter-pms/').last}:${i + 1}');
        }
      }
    }
    expect(violations, isEmpty, reason: '読み込みは LoadingIndicator・LoadingBar を使う\n${violations.join('\n')}');
  });
}

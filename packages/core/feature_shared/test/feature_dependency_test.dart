import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// 機能(`packages/features/*`)同士は、契約(`xxx_api.dart`)だけを読み込む。
/// 他の機能の実装の入口(`xxx.dart`)や `lib/src` を読み込むと、機能同士がコンパイル時に結びつく。
/// 検査の対象は、各機能の `lib` と `test`(`example` は、参照先の機能も載せるため対象外)。
void main() {
  final features = Directory('../../features');

  test('機能同士の読み込み・書き出しは、契約(xxx_api.dart)だけ', () {
    expect(features.existsSync(), isTrue, reason: '${features.absolute.path} が無い');
    final names = {
      for (final d in features.listSync().whereType<Directory>())
        if (File('${d.path}/pubspec.yaml').existsSync())
          d.path.split(RegExp(r'[\\/]')).last,
    };
    expect(names, contains('sales'));

    final directive = RegExp(r"^\s*(?:import|export)\s+'package:([a-z0-9_]+)/([^']+)'");
    final violations = <String>[];
    for (final name in names) {
      for (final sub in ['lib', 'test']) {
        final dir = Directory('${features.path}/$name/$sub');
        if (!dir.existsSync()) continue;
        for (final f in dir.listSync(recursive: true).whereType<File>()) {
          if (!f.path.endsWith('.dart') || f.path.endsWith('.g.dart')) continue;
          final lines = f.readAsLinesSync();
          for (var i = 0; i < lines.length; i++) {
            final m = directive.firstMatch(lines[i]);
            if (m == null) continue;
            final pkg = m.group(1)!;
            if (pkg == name || !names.contains(pkg)) continue;
            if (m.group(2) != '${pkg}_api.dart') {
              violations.add('$name: ${f.path.replaceAll('\\', '/').split('/features/').last}:${i + 1} → package:$pkg/${m.group(2)}');
            }
          }
        }
      }
    }
    expect(violations, isEmpty, reason: '機能同士は xxx_api.dart だけを読み込む\n${violations.join('\n')}');
  });
}

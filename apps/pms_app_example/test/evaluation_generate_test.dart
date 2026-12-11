import 'dart:io';

import 'package:feature_shared/feature_shared.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pms_app/services/features/feature_modules.dart';
import 'package:pms_app_example/evaluation/generate.dart';
import 'package:pms_app_example/evaluation/screen_eval.dart';

/// 実体の定義から、画面に定義されている項目のキー(隠していないもの)を引く。
Set<String> displayedKeysOf(String entityKey) {
  for (final m in featureModules.whereType<EntityDefinitionSource>()) {
    for (final d in m.definitions) {
      if (d.key == entityKey) {
        return {for (final f in d.fields) if (!f.hidden) f.key};
      }
    }
  }
  throw StateError('実体の定義がありません: $entityKey');
}

Directory repoRoot() {
  var d = Directory.current.absolute;
  while (!File('${d.path}/packages/features/doc/page_code_list.yml').existsSync()) {
    if (d.parent.path == d.path) throw StateError('リポジトリの根が見つかりません');
    d = d.parent;
  }
  return d;
}

/// 画面のファイルの生成。`--dart-define=EVAL_GEN=true` のときだけ書く(ふだんは何もしない)。
/// 実行: `flutter test test/evaluation_generate_test.dart --dart-define=EVAL_GEN=true`
void main() {
  test('画面のファイルを生成する(EVAL_GEN=true のときだけ)', () {
    final root = repoRoot();
    final evalDir = Directory('${root.path}/apps/pms_app_example/evaluation');
    final docs = generateScreenDocs(repoRoot: root, evalDir: evalDir, displayedOf: displayedKeysOf);
    final store = ScreensStore(Directory('${evalDir.path}/screens'));
    for (final d in docs.values) {
      expect(validateScreenDoc(Map<String, dynamic>.from(d)), isEmpty, reason: '${d['id']}');
      store.write(Map<String, dynamic>.from(d));
    }
  }, skip: !const bool.fromEnvironment('EVAL_GEN'));
}

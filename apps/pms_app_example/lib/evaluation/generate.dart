import 'dart:convert';
import 'dart:io';

import 'model_tree.dart';
import 'screen_eval.dart';

/// 評価の対象(`evaluation/manifest.json`)から、画面ごとのファイルの内容を作る。
///
/// 画面に定義されている項目([displayedOf] = 実体のキー → 項目のキー)は、アプリの実体の定義から渡す
/// (このライブラリは Flutter を読まない)。既存のファイルがあれば、「画面に必要」と履歴を引き継ぐ。
Map<String, Map<String, Object?>> generateScreenDocs({
  required Directory repoRoot,
  required Directory evalDir,
  required Set<String> Function(String entityKey) displayedOf,
  bool useFullSchema = true,
}) {
  final manifest =
      jsonDecode(File('${evalDir.path}/manifest.json').readAsStringSync())
          as Map<String, dynamic>;
  final codes = File(
    '${repoRoot.path}/packages/features/doc/page_code_list.yml',
  ).readAsStringSync();
  // 論理名(ja。DB の列コメント)は、本家のスキーマにだけある(画面用に抜き出したものには説明文が無い)。
  // 本家のスキーマ(`.schema/schema.graphql`。Git に入れない)があれば、それを使う。
  final full = File('${repoRoot.path}/.schema/schema.graphql');
  SchemaIndex? fullIndex;
  final schemas = <String, SchemaIndex>{};
  final out = <String, Map<String, Object?>>{};
  for (final e in (manifest['screens'] as List).cast<Map<String, dynamic>>()) {
    final id = e['id'] as String;
    final existingFile = File('${evalDir.path}/screens/$id.json');
    final existing = existingFile.existsSync()
        ? jsonDecode(existingFile.readAsStringSync()) as Map<String, dynamic>
        : null;
    final q = e['query'] as String?;
    final s = e['schema'] as String?;
    out[id] = buildScreenDoc(
      entry: _hasAuditColumns(e)
          ? {
              ...e,
              // 台帳の「更新者」の列(名前・読み)。取得元が更新者の名前と読みを渡している画面
              'bind': {
                ...((e['bind'] as Map?) ?? const {}),
                'update_user.name.sharedDictionaryBySharedDictionaryNameId': [
                  'update_user_name',
                ],
                'update_user.name.sharedDictionaryBySharedDictionaryPronunciationId':
                    ['update_user_pronunciation'],
              },
            }
          : e,
      queryText: q == null
          ? null
          : File('${repoRoot.path}/$q').readAsStringSync(),
      schema: s == null
          ? null
          : (full.existsSync() && useFullSchema
                ? (fullIndex ??= SchemaIndex(full.readAsStringSync()))
                : schemas.putIfAbsent(
                    s,
                    () => SchemaIndex(
                      File('${repoRoot.path}/$s').readAsStringSync(),
                    ),
                  )),
      extra: [
        for (final x
            in ((e['extra'] as List?) ?? const []).cast<Map<String, dynamic>>())
          ExtraQuery(
            file: x['query'] as String,
            prefix: x['prefix'] as String,
            queryText: File(
              '${repoRoot.path}/${x['query']}',
            ).readAsStringSync(),
            schema: full.existsSync() && useFullSchema
                ? (fullIndex ??= SchemaIndex(full.readAsStringSync()))
                : schemas.putIfAbsent(
                    x['schema'] as String,
                    () => SchemaIndex(
                      File(
                        '${repoRoot.path}/${x['schema']}',
                      ).readAsStringSync(),
                    ),
                  ),
          ),
      ],
      displayed: {
        if (e['entity'] != null) ...displayedOf(e['entity'] as String),
        if (_hasAuditColumns(e)) ...[
          'update_at',
          'update_user_name',
          'update_user_pronunciation',
        ],
      },
      screenCode: screenCodeOf(codes, e['screen'] as String? ?? ''),
      existing: existing,
    );
  }
  return out;
}

/// 台帳の表に、更新日時・更新者(名前・読み)の列がある画面(実体の台帳。`entity_screens` の `columnsOf`)。
bool _hasAuditColumns(Map<String, dynamic> e) =>
    e['entity'] != null || e['updater'] == true;

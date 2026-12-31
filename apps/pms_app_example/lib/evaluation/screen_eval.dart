import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'model_tree.dart';

/// 評価の区分。C = 問題がなく、このまま使用。NC = 問題があり、使用できない。
const gradeC = 'C';
const gradeNc = 'NC';

/// NC 区分(1 つまたは複数の組み合わせ)。
const ncKinds = ['モレ', '相違', '不要', '不足', '改善', 'その他'];

/// 画面に関係なく、どの画面にもある機能・動作のテスト項目(名前の階層は `/` で区切る)。
const commonTestNames = [
  '機能/テーブル・行・セル',
  '機能/インプット(テキスト・チェックボックス・セレクトなど)',
  '機能/ダイアログ',
  '機能/ローディング',
  '動作/クリック・タップ',
  '動作/スクロール・スライド',
  '動作/フォーカス',
  'その他',
];

String snakeOf(String camel) => camel.replaceAllMapped(
  RegExp(r'[A-Z]'),
  (m) => '_${m.group(0)!.toLowerCase()}',
);

/// 画面のパスから、ファイル名(識別子)を作る(`/e/currency` → `e_currency`)。
String screenIdOf(String path) {
  final s = path
      .split('?')
      .first
      .replaceAll(RegExp(r'^/+|/+$'), '')
      .replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_');
  return s.isEmpty ? 'root' : s;
}

/// 画面のコード(機能コード + 画面コード)を、`page_code_list.yml` から引く。無ければ空。
String screenCodeOf(String pageCodeListText, String screen) {
  final lines = pageCodeListText.replaceAll('\r\n', '\n').split('\n');
  for (var i = 0; i < lines.length; i++) {
    if (lines[i].trim() == '- screen: $screen') {
      for (var j = i + 1; j < lines.length && j < i + 4; j++) {
        final m = RegExp(r'^\s+page:\s*(\w+)').firstMatch(lines[j]);
        if (m != null) return m.group(1)!;
      }
    }
  }
  return '';
}

/// 更新者の名前・読みの値。どの画面にも出す(「画面に必要」の初期値を有にする)。
final _updaterNameValue = RegExp(
  r'(^|\.)update_user\.name\.sharedDictionaryBySharedDictionary(Name|Pronunciation)Id\.value$',
);
bool _isUpdaterNameValue(String path) => _updaterNameValue.hasMatch(path);

Map<String, Object?> _nodeJson(
  ModelNode n,
  String parentPath,
  Set<String> displayed,
  Map<String, List<String>> bind,
  Map<String, bool> neededBefore,
  Set<String> boundKeys,
  List<String> boundTwice, {
  bool inherited = false,
}) {
  final path = parentPath.isEmpty ? n.property : '$parentPath.${n.property}';
  final explicit = bind[path];
  // 既定の結び付けは、最上位のプロパティだけ(同じ名前が入れ子にもあるため)。入れ子は manifest の bind で指定する
  final keys =
      explicit ??
      (n.isLeaf && parentPath.isEmpty
          ? [snakeOf(n.property)]
          : const <String>[]);
  var bound = false; // この節が、画面の項目に結び付いて出ている
  if (n.property != 'symbol') {
    for (final k in keys) {
      if (displayed.contains(k)) {
        bound = true;
        if (!boundKeys.add(k)) boundTwice.add(k);
      }
    }
  }
  // 結び付いた節の下(呼称の辞書の値・文章の値など)は、一緒に出ている。ID の列は出ていない
  final below = inherited || (bound && explicit != null);
  final children = [
    for (final c in n.children)
      _nodeJson(
        c,
        path,
        displayed,
        bind,
        neededBefore,
        boundKeys,
        boundTwice,
        inherited: below,
      ),
  ];
  var on = false;
  if (n.property == 'symbol') {
    on = false; // symbol は画面のコードと組み合わせるデータ。表示はしない
  } else if (bound) {
    on = true;
  } else if (inherited) {
    on = n.isLeaf && !n.property.endsWith('Id');
  } else if (keys.isEmpty) {
    on = children.any((c) => c['onScreen'] == true);
  }
  return {
    'property': n.property,
    'field': n.field,
    'type': n.type,
    'logical': n.logical,
    'common': n.common,
    'onScreen': on,
    'needed':
        neededBefore[path] ??
        (on || n.property == 'symbol' || _isUpdaterNameValue(path)),
    if (children.isNotEmpty) 'children': children,
  };
}

void _collectNeeded(List<dynamic> nodes, String parent, Map<String, bool> out) {
  for (final n in nodes.cast<Map<String, dynamic>>()) {
    final p = parent.isEmpty
        ? n['property'] as String
        : '$parent.${n['property']}';
    if (n['needed'] is bool) out[p] = n['needed'] as bool;
    _collectNeeded((n['children'] as List?) ?? const [], p, out);
  }
}

/// 1 画面が使う、2 つ目以降のモデルの読み込み([prefix] はパス・テスト項目の先頭に付ける名前)。
class ExtraQuery {
  const ExtraQuery({
    required this.file,
    required this.prefix,
    required this.queryText,
    required this.schema,
  });

  final String file;
  final String prefix;
  final String queryText;
  final SchemaIndex schema;
}

/// 画面のファイルの内容(JSON の元)を作る。[existing] があれば、「画面に必要」(`needed`)と
/// テスト項目の履歴を引き継ぐ(ツリーは作り直す)。
Map<String, Object?> buildScreenDoc({
  required Map<String, dynamic> entry,
  required String? queryText,
  required SchemaIndex? schema,
  required Set<String> displayed,
  required String screenCode,
  Map<String, dynamic>? existing,
  List<ExtraQuery> extra = const [],
}) {
  final bind = {
    for (final e in ((entry['bind'] as Map?) ?? const {}).entries)
      e.key as String: [for (final k in e.value as List) k as String],
  };
  final neededBefore = <String, bool>{};
  for (final q in (existing?['model']?['queries'] as List?) ?? const []) {
    _collectNeeded(
      (q as Map)['tree'] as List,
      (q['prefix'] as String?) ?? '',
      neededBefore,
    );
  }
  final boundKeys = <String>{};
  final boundTwice = <String>[];
  Map<String, Object?>? model;
  final propertyPaths = <String>[];
  // 1 画面が複数のモデルの読み込みを使うとき、2 つ目以降は [extra](パスの先頭に [ExtraQuery.prefix] を付ける)
  final specs =
      <({String file, String prefix, String queryText, SchemaIndex schema})>[
        if (queryText != null && schema != null)
          (
            file: entry['query'] as String,
            prefix: '',
            queryText: queryText,
            schema: schema,
          ),
        if (queryText != null && schema != null)
          for (final x in extra)
            (
              file: x.file,
              prefix: x.prefix,
              queryText: x.queryText,
              schema: x.schema,
            ),
      ];
  if (specs.isNotEmpty) {
    final queries = <Map<String, Object?>>[];
    String? firstRowType;
    Map<String, Object?>? firstCommon;
    for (final spec in specs) {
      final r = buildModelTree(query: spec.queryText, schema: spec.schema);
      final tree = [
        for (final n in r.tree)
          _nodeJson(
            n,
            spec.prefix,
            displayed,
            bind,
            neededBefore,
            boundKeys,
            boundTwice,
          ),
      ];
      void walk(List<dynamic> ns, String parent) {
        for (final n in ns.cast<Map<String, dynamic>>()) {
          final p = parent.isEmpty
              ? n['property'] as String
              : '$parent.${n['property']}';
          if ((n['children'] as List?) == null &&
              (n['onScreen'] == true || n['needed'] == true)) {
            propertyPaths.add(p);
          }
          walk((n['children'] as List?) ?? const [], p);
        }
      }

      walk(tree, spec.prefix);
      final required = spec.schema.commonFieldsOf(r.rowType)..sort();
      final top = [for (final n in r.tree) n.field];
      bool has(String f) => f == updateUserFieldPrefix
          ? top.any((t) => t.startsWith(updateUserFieldPrefix))
          : top.contains(f);
      final dup = <String>{};
      final seen = <String>{};
      for (final f in top) {
        if (!seen.add(f)) dup.add(f);
      }
      final common = <String, Object?>{
        'required': required,
        'present': [
          for (final f in required)
            if (has(f)) f,
        ],
        'missing': [
          for (final f in required)
            if (!has(f)) f,
        ],
        'duplicated': dup.toList()..sort(),
      };
      firstRowType ??= r.rowType;
      firstCommon ??= common;
      queries.add({
        'file': spec.file,
        if (spec.prefix.isNotEmpty) 'prefix': spec.prefix,
        'rowType': r.rowType,
        'common': common,
        'tree': tree,
      });
    }
    model = {
      'rowType': firstRowType,
      'queries': queries,
      'common': firstCommon,
    };
  }
  final unbound = [
    for (final k in displayed.toList()..sort())
      if (!boundKeys.contains(k)) k,
  ];
  final tests = <Map<String, Object?>>[
    for (final p in propertyPaths) {'name': 'プロパティ/$p', 'history': <Object?>[]},
    if (model != null) ...[
      {'name': 'モデル/共通列(モレ・ダブリ)', 'history': <Object?>[]},
      {'name': 'モデル/画面の項目との一致(モレ・ダブリ)', 'history': <Object?>[]},
    ] else
      {'name': 'モデル/対応するクラス', 'history': <Object?>[]},
    for (final n in commonTestNames) {'name': n, 'history': <Object?>[]},
  ];
  // 既存の履歴を引き継ぐ。ツリーに無くなった項目も、履歴があれば残す(消さない)
  final byName = {for (final t in tests) t['name'] as String: t};
  for (final old in (existing?['tests'] as List?) ?? const []) {
    final o = old as Map<String, dynamic>;
    final name = o['name'] as String;
    final hist = (o['history'] as List?) ?? const [];
    if (byName.containsKey(name)) {
      byName[name]!['history'] = hist;
    } else if (hist.isNotEmpty) {
      tests.add({'name': name, 'obsolete': true, 'history': hist});
    }
  }
  return {
    'version': 1,
    'id': entry['id'],
    'path': entry['path'],
    'name': entry['name'],
    'feature': entry['feature'],
    'screenCode': screenCode,
    'model': model,
    'classes': entry['classes'] ?? const <String>[],
    'screenFields': {
      'displayed': displayed.toList()..sort(),
      'unbound': unbound,
      'boundTwice': boundTwice..sort(),
    },
    'tests': tests,
  };
}

/// 画面のファイルの内容の検査(形式・評価の記録の規則)。問題の文の一覧(空なら正しい)。
List<String> validateScreenDoc(Map<String, dynamic> d) {
  final e = <String>[];
  for (final k in [
    'version',
    'id',
    'path',
    'name',
    'feature',
    'screenCode',
    'tests',
  ]) {
    if (!d.containsKey(k)) e.add('$k がありません');
  }
  if (d['model'] == null && ((d['classes'] as List?) ?? const []).isEmpty) {
    e.add('モデルがないときは、対応するクラス(classes)が要ります');
  }
  final names = <String>{};
  for (final t in (d['tests'] as List?) ?? const []) {
    final m = t as Map<String, dynamic>;
    final name = m['name'] as String? ?? '';
    if (name.isEmpty) e.add('テスト項目の名前が空です');
    if (!names.add(name)) e.add('テスト項目の名前が重複しています: $name');
    final at = <String>[];
    for (final r in (m['history'] as List?) ?? const []) {
      e.addAll(
        validateRecord(r as Map<String, dynamic>).map((x) => '$name: $x'),
      );
      final a = r['at'] as String? ?? '';
      if (at.isNotEmpty && a.compareTo(at.last) < 0)
        e.add('$name: 履歴の日時が前後しています');
      at.add(a);
    }
  }
  void walk(List<dynamic> ns, String p) {
    final seen = <String>{};
    for (final n in ns.cast<Map<String, dynamic>>()) {
      final prop = n['property'] as String? ?? '';
      if (prop.isEmpty) e.add('$p: プロパティ名が空です');
      if (!seen.add(prop)) e.add('$p.$prop: プロパティが重複しています');
      for (final k in [
        'field',
        'type',
        'logical',
        'common',
        'onScreen',
        'needed',
      ]) {
        if (!n.containsKey(k)) e.add('$p.$prop: $k がありません');
      }
      walk((n['children'] as List?) ?? const [], '$p.$prop');
    }
  }

  for (final q in (d['model']?['queries'] as List?) ?? const []) {
    walk((q as Map)['tree'] as List, '');
  }
  return e;
}

/// 評価の記録 1 件の検査。C はコメントも NC 区分もなし、NC は区分 1 つ以上とコメントが要る。
List<String> validateRecord(Map<String, dynamic> r) {
  final e = <String>[];
  final grade = r['grade'];
  final nc = ((r['nc'] as List?) ?? const []).cast<String>();
  final comment = (r['comment'] as String? ?? '').trim();
  if (grade != gradeC && grade != gradeNc)
    e.add('区分は C か NC です(${r['grade']})');
  if (grade == gradeC && (nc.isNotEmpty || comment.isNotEmpty))
    e.add('C には NC 区分・コメントを記録しません');
  if (grade == gradeNc) {
    if (nc.isEmpty) e.add('NC には NC 区分が 1 つ以上要ります');
    if (comment.isEmpty) e.add('NC にはコメントが要ります');
  }
  for (final k in nc) {
    if (!ncKinds.contains(k)) e.add('NC 区分が正しくありません: $k');
  }
  if (DateTime.tryParse(r['at'] as String? ?? '') == null) e.add('日時が正しくありません');
  return e;
}

/// MD(箇条書き + TAB のツリー)。JSON から作る(読むため。正は JSON)。
String screenToMarkdown(Map<String, dynamic> d) {
  final b = StringBuffer()
    ..writeln('# ${d['name']}(${d['path']})')
    ..writeln()
    ..writeln('- 機能: ${d['feature']}')
    ..writeln('- 画面のコード: ${d['screenCode']}');
  final classes = ((d['classes'] as List?) ?? const []).cast<String>();
  if (classes.isNotEmpty) b.writeln('- 対応するクラス: ${classes.join(' / ')}');
  final model = d['model'] as Map<String, dynamic>?;
  if (model != null) {
    b
      ..writeln()
      ..writeln('## モデルのプロパティ(物理名 / 論理名 / 画面に定義 / 画面に必要)');
    void walk(List<dynamic> ns, int depth) {
      for (final n in ns.cast<Map<String, dynamic>>()) {
        final tabs = '\t' * depth;
        final logical = (n['logical'] as String).isEmpty
            ? ''
            : ' / ${n['logical']}';
        b.writeln(
          '$tabs- ${n['property']}$logical [定義:${n['onScreen'] == true ? '有' : '無'}'
          ' 必要:${n['needed'] == true ? '有' : '無'}]${n['common'] == true ? ' (共通列)' : ''}',
        );
        walk((n['children'] as List?) ?? const [], depth + 1);
      }
    }

    for (final q in model['queries'] as List) {
      b.writeln(
        '- ${(q as Map)['file']}${q['prefix'] == null ? '' : '(パスの先頭: ${q['prefix']})'}',
      );
      walk(q['tree'] as List, 1);
    }
    final c = model['common'] as Map<String, dynamic>;
    b
      ..writeln()
      ..writeln('## 共通列')
      ..writeln('- 必要: ${(c['required'] as List).join(', ')}')
      ..writeln('- 含む: ${(c['present'] as List).join(', ')}')
      ..writeln('- モレ: ${(c['missing'] as List).join(', ')}')
      ..writeln('- ダブリ: ${(c['duplicated'] as List).join(', ')}');
  }
  final sf = d['screenFields'] as Map<String, dynamic>;
  b
    ..writeln()
    ..writeln('## 画面の項目')
    ..writeln('- 表示: ${(sf['displayed'] as List).join(', ')}')
    ..writeln('- モデルに無い(モレ): ${(sf['unbound'] as List).join(', ')}')
    ..writeln('- 重複して結び付く(ダブリ): ${(sf['boundTwice'] as List).join(', ')}');
  b
    ..writeln()
    ..writeln('## テストの実行(履歴)');
  for (final t in d['tests'] as List) {
    final m = t as Map<String, dynamic>;
    final hist = (m['history'] as List).cast<Map<String, dynamic>>();
    final last = hist.isEmpty ? '未実施' : (hist.last['grade'] as String);
    b.writeln('- ${m['name']}: $last');
    for (final r in hist) {
      final nc = ((r['nc'] as List?) ?? const []).join('・');
      final c = (r['comment'] as String? ?? '').replaceAll('\n', ' ');
      b.writeln(
        '\t- ${r['at']} ${r['grade']}${nc.isEmpty ? '' : ' [$nc]'}${c.isEmpty ? '' : ' $c'}',
      );
    }
  }
  return b.toString();
}

/// 画面のファイル(`evaluation/screens/<id>.json`)の読み書き。履歴は追記だけ。
/// パターン: Repository(ファイルを取得元にする)。
class ScreensStore {
  ScreensStore(this.dir);

  final Directory dir;

  /// `--dart-define=EVAL_DIR=…` を優先し、無ければ実行場所から上へたどって `evaluation/screens` を探す。
  static Directory? locate({String? defined, Directory? from}) {
    final d = defined ?? const String.fromEnvironment('EVAL_DIR');
    if (d.isNotEmpty) {
      final dir = Directory(d);
      return dir.existsSync() ? dir : null;
    }
    var cur = (from ?? Directory.current).absolute;
    for (var i = 0; i < 6; i++) {
      for (final rel in ['evaluation', 'apps/pms_app_example/evaluation']) {
        final c = Directory('${cur.path}/$rel/screens');
        if (c.existsSync()) return c;
      }
      if (cur.parent.path == cur.path) break;
      cur = cur.parent;
    }
    return null;
  }

  File fileOf(String id) => File('${dir.path}/$id.json');

  /// 機械の検査の結果(`evaluation/auto/<id>.json`。`viewpoints` のテストが書く)。無ければ null。
  /// 参考であり、評価の記録(C / NC)には混ぜない。
  Map<String, dynamic>? loadAuto(String id) {
    final f = File('${dir.parent.path}/auto/$id.json');
    if (!f.existsSync()) return null;
    return jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
  }

  Map<String, dynamic>? load(String id) {
    final f = fileOf(id);
    if (!f.existsSync()) return null;
    return jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
  }

  List<Map<String, dynamic>> list() => [
    for (final f in dir.listSync().whereType<File>().where(
      (f) => f.path.endsWith('.json'),
    ))
      jsonDecode(f.readAsStringSync()) as Map<String, dynamic>,
  ]..sort((a, b) => (a['path'] as String).compareTo(b['path'] as String));

  /// いまの画面のパスに合うファイル(パスの一致、または、その下)。いちばん長く合うものを先頭にする。
  List<Map<String, dynamic>> forLocation(String location) {
    final path = location.split('?').first;
    final hit =
        [
          for (final d in list())
            if (path == d['path'] || path.startsWith('${d['path']}/')) d,
        ]..sort(
          (a, b) => (b['path'] as String).length.compareTo(
            (a['path'] as String).length,
          ),
        );
    return hit;
  }

  /// ファイル(JSON と MD)を書く。
  void write(Map<String, dynamic> doc) {
    final id = doc['id'] as String;
    fileOf(
      id,
    ).writeAsStringSync('${const JsonEncoder.withIndent('  ').convert(doc)}\n');
    File('${dir.path}/$id.md').writeAsStringSync(screenToMarkdown(doc));
  }

  /// 「画面に必要」の値を変える。ツリーの [nodePath](`a.b`)のプロパティ。
  void setNeeded(String id, String nodePath, bool needed) {
    final doc = load(id)!;
    var found = false;
    for (final q in (doc['model']?['queries'] as List?) ?? const []) {
      var level = (q as Map)['tree'] as List;
      Map<String, dynamic>? cur;
      final prefix = (q['prefix'] as String?) ?? '';
      if (prefix.isNotEmpty && !nodePath.startsWith('$prefix.')) continue;
      final inner = prefix.isEmpty
          ? nodePath
          : nodePath.substring(prefix.length + 1);
      for (final p in inner.split('.')) {
        cur = level
            .cast<Map<String, dynamic>>()
            .where((n) => n['property'] == p)
            .firstOrNull;
        if (cur == null) break;
        level = (cur['children'] as List?) ?? const [];
      }
      if (cur != null) {
        cur['needed'] = needed;
        found = true;
      }
    }
    if (!found) throw ArgumentError('プロパティが見つかりません: $nodePath');
    write(doc);
  }

  /// 評価の記録を、テスト項目の履歴へ追記する(既存の記録は変えない)。画像があれば保存してパスを付ける。
  Map<String, dynamic> append(
    String id,
    String testName, {
    required String grade,
    List<String> nc = const [],
    String comment = '',
    String location = '',
    Uint8List? screenshot,
    DateTime? now,
  }) {
    final doc = load(id) ?? (throw ArgumentError('画面のファイルがありません: $id'));
    final test =
        (doc['tests'] as List)
            .cast<Map<String, dynamic>>()
            .where((t) => t['name'] == testName)
            .firstOrNull ??
        (throw ArgumentError('テスト項目がありません: $testName'));
    final record = <String, dynamic>{
      'at': (now ?? DateTime.now()).toIso8601String(),
      'grade': grade,
      'nc': grade == gradeNc ? List<String>.from(nc) : <String>[],
      'comment': grade == gradeNc ? comment.trim() : '',
      'location': location,
    };
    final problems = validateRecord(record);
    if (problems.isNotEmpty) throw ArgumentError(problems.join(' / '));
    if (screenshot != null) {
      final img = Directory('${dir.parent.path}/img')
        ..createSync(recursive: true);
      final n =
          img
              .listSync()
              .where((e) => e.uri.pathSegments.last.startsWith('${id}_'))
              .length +
          1;
      final name = '${id}_$n.png';
      File('${img.path}/$name').writeAsBytesSync(screenshot);
      record['image'] = 'img/$name';
    }
    (test['history'] as List).add(record);
    write(doc);
    return record;
  }
}

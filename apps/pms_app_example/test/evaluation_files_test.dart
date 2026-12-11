import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:feature_shared/feature_shared.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pms_app/services/features/feature_modules.dart';
import 'package:pms_app_example/evaluation/generate.dart';
import 'package:pms_app_example/evaluation/model_tree.dart';
import 'package:pms_app_example/evaluation/screen_eval.dart';

/// 画面の評価の方式のテスト(テスト自体のテスト)。
/// 部品(モデルのツリー・評価の記録・ファイルの読み書き)と、実際の画面のファイル(`evaluation/screens`)の整合を調べる。

const _schema = '''
type Query { allThings(first: Int): ThingsConnection, allVThings(first: Int): VThingsConnection }
type ThingsConnection { totalCount: Int, nodes: [Thing]! }
type VThingsConnection { nodes: [VThing]! }
type Thing {
  """
  物のID
  """
  thingId: UUID!
  """
  名称
  """
  title: String
  """
  Reads a single `Other` that is related to this `Thing`.
  """
  otherByOtherId: Other
  revision: Int
  symbol: String
  remarks: String
  updateAt: Datetime
  remove: Boolean
  historyInfoStaffByUpdateUserHistoryIdAndUpdateUserId: Staff
}
type VThing { thingId: UUID, qty: Int }
type Other { otherId: UUID!, """
  コード
  """ code: String }
type Staff { code: String }
''';

const _query = '''
query ThingPageRead(\$first: Int!) {
  allThings(first: \$first) {
    totalCount
    nodes {
      thingId
      title
      other: otherByOtherId { otherId code }
      symbol
      remarks
      updateAt
      remove
      update_user: historyInfoStaffByUpdateUserHistoryIdAndUpdateUserId { code }
    }
  }
}
''';

const _viewQuery = 'query V { allVThings(first: 1) { nodes { thingId qty } } }';

Map<String, dynamic> _entry({Map<String, List<String>> bind = const {}}) => {
  'id': 'e_thing',
  'path': '/e/thing',
  'name': '物',
  'feature': 'x',
  'query': 'q.graphql',
  'bind': bind,
};

Map<String, dynamic> _doc({
  Set<String> displayed = const {'thing_id', 'title', 'code'},
  Map<String, dynamic>? existing,
  Map<String, List<String>> bind = const {'other.code': ['code']},
}) => Map<String, dynamic>.from(
  buildScreenDoc(
    entry: _entry(bind: bind),
    queryText: _query,
    schema: SchemaIndex(_schema),
    displayed: displayed,
    screenCode: 'XT',
    existing: existing,
  ),
);

Map<String, dynamic> _node(Map<String, dynamic> doc, String path) {
  var level = (doc['model']['queries'][0]['tree'] as List).cast<Map<String, dynamic>>();
  Map<String, dynamic>? cur;
  for (final p in path.split('.')) {
    cur = level.firstWhere((n) => n['property'] == p);
    level = ((cur['children'] as List?) ?? const []).cast<Map<String, dynamic>>();
  }
  return cur!;
}

void main() {
  group('モデルのツリー', () {
    test('物理名は別名を優先し、論理名は日本語の説明文だけ。一覧の枠(totalCount)は含めない', () {
      final r = buildModelTree(query: _query, schema: SchemaIndex(_schema));
      expect(r.rowType, 'Thing');
      final names = r.tree.map((n) => n.property).toList();
      expect(names, ['thingId', 'title', 'other', 'symbol', 'remarks', 'updateAt', 'remove', 'update_user']);
      expect(r.tree.first.logical, '物のID');
      final other = r.tree.firstWhere((n) => n.property == 'other');
      expect(other.field, 'otherByOtherId');
      expect(other.logical, '', reason: '自動の英語の説明は論理名にしない');
      expect(other.children.map((c) => c.property), ['otherId', 'code']);
      expect(other.children.last.logical, 'コード');
    });

    test('共通列: 更新者(ネストしたクラス)も共通列。型が持たない共通列は必要にしない(ビュー)', () {
      final r = buildModelTree(query: _query, schema: SchemaIndex(_schema));
      expect(
        r.tree.where((n) => n.common).map((n) => n.property),
        ['symbol', 'remarks', 'updateAt', 'remove', 'update_user'],
      );
      final s = SchemaIndex(_schema);
      expect(s.commonFieldsOf('Thing'), unorderedEquals(['revision', 'symbol', 'remarks', 'updateAt', 'remove', updateUserFieldPrefix]));
      expect(s.commonFieldsOf('VThing'), isEmpty);
      expect(buildModelTree(query: _viewQuery, schema: s).rowType, 'VThing');
    });
  });

  group('画面のファイルの内容', () {
    test('画面に定義 = 最上位は同名の項目、入れ子は bind。親は子のどれかで決まる。symbol は定義無・必要有', () {
      final d = _doc();
      expect(_node(d, 'thingId')['onScreen'], true);
      expect(_node(d, 'title')['onScreen'], true);
      expect(_node(d, 'other.code')['onScreen'], true);
      expect(_node(d, 'other')['onScreen'], true, reason: '子が有');
      expect(_node(d, 'other.otherId')['onScreen'], false);
      expect(_node(d, 'update_user.code')['onScreen'], false, reason: '入れ子は既定では結び付けない');
      final sym = _node(d, 'symbol');
      expect([sym['onScreen'], sym['needed']], [false, true]);
      expect(_node(d, 'remarks')['needed'], false);
      expect(d['screenCode'], 'XT');
    });

    test('共通列のモレ(型にあって、読み込みに無い)と、画面の項目がモデルに無い(モレ)・重複して結び付く(ダブリ)', () {
      final d = _doc(displayed: {'thing_id', 'ghost', 'code'}, bind: {'other.code': ['code']});
      final c = d['model']['common'] as Map<String, dynamic>;
      expect(c['missing'], ['revision'], reason: 'この読み込みは revision を読まない');
      expect(c['duplicated'], isEmpty);
      expect(d['screenFields']['unbound'], ['ghost']);
      final twice = _doc(displayed: {'code', 'title'}, bind: {'other.code': ['code'], 'title': ['code']});
      expect(twice['screenFields']['boundTwice'], ['code']);
    });

    test('作り直しても、「画面に必要」と履歴を引き継ぐ。ツリーに無くなった項目の履歴は残す', () {
      final first = _doc();
      _node(first, 'remarks')['needed'] = true;
      final tests = (first['tests'] as List).cast<Map<String, dynamic>>();
      tests.firstWhere((t) => t['name'] == 'プロパティ/title')['history'] = [
        {'at': '2026-12-10T10:00:00', 'grade': 'C', 'nc': <String>[], 'comment': '', 'location': '/e/thing'},
      ];
      tests.add({
        'name': 'プロパティ/gone',
        'history': [
          {'at': '2026-12-10T10:00:00', 'grade': 'C', 'nc': <String>[], 'comment': '', 'location': ''},
        ],
      });
      final again = _doc(existing: jsonDecode(jsonEncode(first)) as Map<String, dynamic>);
      expect(_node(again, 'remarks')['needed'], true);
      final t2 = (again['tests'] as List).cast<Map<String, dynamic>>();
      expect(t2.firstWhere((t) => t['name'] == 'プロパティ/title')['history'], hasLength(1));
      final gone = t2.firstWhere((t) => t['name'] == 'プロパティ/gone');
      expect(gone['obsolete'], true);
      expect(gone['history'], hasLength(1));
    });

    test('モデルがない画面は、対応するクラスが要る。テスト項目に機能・動作が入る', () {
      final d = Map<String, dynamic>.from(
        buildScreenDoc(
          entry: {'id': 's', 'path': '/s', 'name': '設定', 'feature': 'app_core', 'classes': ['SettingsPage']},
          queryText: null,
          schema: null,
          displayed: {},
          screenCode: 'AS',
        ),
      );
      expect(d['model'], isNull);
      expect(validateScreenDoc(d), isEmpty);
      final names = (d['tests'] as List).map((t) => (t as Map)['name']).toList();
      expect(names, containsAll(commonTestNames));
      expect(names, contains('モデル/対応するクラス'));
      d['classes'] = <String>[];
      expect(validateScreenDoc(d), contains('モデルがないときは、対応するクラス(classes)が要ります'));
    });

    test('検査: 重複・欠落・履歴の前後を見つける', () {
      final d = _doc();
      expect(validateScreenDoc(d), isEmpty);
      final bad = jsonDecode(jsonEncode(d)) as Map<String, dynamic>;
      (bad['tests'] as List).add({'name': 'その他', 'history': <Object?>[]});
      ((bad['model']['queries'][0]['tree'] as List).first as Map).remove('logical');
      (((bad['tests'] as List).first as Map)['history'] as List)
        ..add({'at': '2026-12-10T10:00:00', 'grade': 'C', 'nc': <String>[], 'comment': ''})
        ..add({'at': '2026-12-09T10:00:00', 'grade': 'C', 'nc': <String>[], 'comment': ''});
      final e = validateScreenDoc(bad);
      expect(e.any((x) => x.contains('重複しています: その他')), true);
      expect(e.any((x) => x.contains('logical がありません')), true);
      expect(e.any((x) => x.contains('履歴の日時が前後')), true);
    });

    test('画面のコード: page_code_list.yml の画面名から引く', () {
      const yml = '''
  - feature: system
    screens:
      - screen: currency
        code: C
        page: YC
        label: 通貨
''';
      expect(screenCodeOf(yml, 'currency'), 'YC');
      expect(screenCodeOf(yml, 'none'), '');
    });
  });

  group('入れ子の結び付け(呼称の辞書)', () {
    test('結び付いた節の下の値は「画面に定義」と「画面に必要」が有になり、ID の列と結び付かない辞書は無のまま', () {
      const schema = '''
type Query { allUnits(first: Int): UnitsConnection }
type UnitsConnection { nodes: [Unit]! }
type Unit { labels: Labels }
type Labels { sharedAppellationsId: UUID, nameDict: Dict, nickDict: Dict }
type Dict { sharedDictionaryId: UUID, value: Val }
type Val { nodes: [Entry] }
type Entry { dictionaryValue: String }
scalar UUID
''';
      const query =
          'query Q { allUnits(first: 1) { nodes { labels { sharedAppellationsId '
          'nameDict { sharedDictionaryId value { nodes { dictionaryValue } } } '
          'nickDict { sharedDictionaryId value { nodes { dictionaryValue } } } } } } }';
      final d = buildScreenDoc(
        entry: {
          'id': 'x',
          'path': '/x',
          'name': 'x',
          'feature': 'f',
          'query': 'q',
          'bind': {
            'labels.nameDict': ['name'],
            'labels.nickDict': ['nickname'],
          },
        },
        queryText: query,
        schema: SchemaIndex(schema),
        displayed: {'name'},
        screenCode: '',
      );
      Map<String, dynamic> find(List<dynamic> ns, String path) {
        final head = path.split('.').first;
        final n = ns.cast<Map<String, dynamic>>().firstWhere((n) => n['property'] == head);
        final rest = path.split('.').skip(1).join('.');
        return rest.isEmpty ? n : find(n['children'] as List, rest);
      }

      final tree = ((d['model'] as Map)['queries'] as List).first['tree'] as List;
      final name = find(tree, 'labels.nameDict');
      expect([name['onScreen'], name['needed']], [true, true]);
      final leaf = find(tree, 'labels.nameDict.value.nodes.dictionaryValue');
      expect([leaf['onScreen'], leaf['needed']], [true, true]);
      expect(find(tree, 'labels.nameDict.sharedDictionaryId')['onScreen'], false, reason: 'ID の列は画面に出ない');
      expect(find(tree, 'labels.nickDict.value.nodes.dictionaryValue')['onScreen'], false, reason: '画面に無い項目の辞書');
      expect(find(tree, 'labels')['onScreen'], true, reason: '下に出ているものがあれば、親も有');
    });
  });

  group('複数のモデルの読み込み(2 つ目以降はパスの先頭に名前を付ける)', () {
    test('ツリー・テスト項目・「画面に必要」の変更が、先頭の名前つきで分かれる', () {
      final tmp = Directory.systemTemp.createTempSync('eval_multi_');
      addTearDown(() => tmp.deleteSync(recursive: true));
      const q = 'query Q { allThings(first: 1) { nodes { title symbol } } }';
      final doc = buildScreenDoc(
        entry: {'id': 'm', 'path': '/m', 'name': 'm', 'feature': 'f', 'query': 'a.graphql'},
        queryText: q,
        schema: SchemaIndex(_schema),
        displayed: {},
        screenCode: '',
        extra: [ExtraQuery(file: 'b.graphql', prefix: 'other', queryText: q, schema: SchemaIndex(_schema))],
      );
      final queries = (doc['model'] as Map)['queries'] as List;
      expect(queries, hasLength(2));
      expect((queries[1] as Map)['prefix'], 'other');
      expect((queries[1] as Map)['rowType'], 'Thing');
      final names = (doc['tests'] as List).map((t) => (t as Map)['name']).toSet();
      expect(names, containsAll(['プロパティ/symbol', 'プロパティ/other.symbol']));
      final store = ScreensStore(Directory('${tmp.path}/screens')..createSync());
      store.write(Map<String, dynamic>.from(doc));
      store.setNeeded('m', 'other.title', true);
      final after = store.load('m')!['model']['queries'] as List;
      Object? needed(Map q, String prop) =>
          ((q['tree'] as List).cast<Map>().firstWhere((n) => n['property'] == prop))['needed'];
      expect(needed(after[1] as Map, 'title'), true);
      expect(needed(after[0] as Map, 'title'), false, reason: '先頭の名前が無い方は変わらない');
    });
  });

  group('評価の記録の規則', () {
    Map<String, dynamic> rec(String grade, {List<String> nc = const [], String comment = ''}) => {
      'at': '2026-12-10T10:00:00',
      'grade': grade,
      'nc': nc,
      'comment': comment,
    };

    test('C は NC 区分もコメントも記録しない', () {
      expect(validateRecord(rec('C')), isEmpty);
      expect(validateRecord(rec('C', comment: 'x')), isNotEmpty);
      expect(validateRecord(rec('C', nc: ['モレ'])), isNotEmpty);
    });

    test('NC は区分 1 つ以上とコメントが要る。区分は 6 つのどれか', () {
      expect(validateRecord(rec('NC', nc: ['モレ', '相違'], comment: 'ラベルが違う')), isEmpty);
      expect(validateRecord(rec('NC', comment: 'x')), isNotEmpty);
      expect(validateRecord(rec('NC', nc: ['モレ'])), isNotEmpty);
      expect(validateRecord(rec('NC', nc: ['ひみつ'], comment: 'x')), isNotEmpty);
      expect(validateRecord(rec('OK')), isNotEmpty);
      expect(ncKinds, ['モレ', '相違', '不要', '不足', '改善', 'その他']);
    });
  });

  group('ファイルの読み書き(追記だけ)', () {
    late Directory tmp;
    late ScreensStore store;
    setUp(() {
      tmp = Directory.systemTemp.createTempSync('screen_eval_');
      final screens = Directory('${tmp.path}/screens')..createSync();
      store = ScreensStore(screens)..write(_doc());
    });
    tearDown(() => tmp.deleteSync(recursive: true));

    test('追記しても、既存の記録は変わらない。履歴は残り、C になっても消えない', () {
      store.append('e_thing', 'プロパティ/title', grade: 'NC', nc: ['相違'], comment: 'ラベルが違う', location: '/e/thing', now: DateTime(2026, 12, 10, 9));
      final before = jsonEncode(store.load('e_thing')!['tests']);
      store.append('e_thing', 'プロパティ/title', grade: 'C', now: DateTime(2026, 12, 10, 10));
      final t = (store.load('e_thing')!['tests'] as List).cast<Map<String, dynamic>>().firstWhere((t) => t['name'] == 'プロパティ/title');
      final h = (t['history'] as List).cast<Map<String, dynamic>>();
      expect(h.map((r) => r['grade']), ['NC', 'C']);
      expect(h.first['comment'], 'ラベルが違う');
      expect(h.first['nc'], ['相違']);
      expect(h.last['comment'], isEmpty);
      // 最初の追記後の内容(before)が、2 回目の追記の後も先頭に残っている
      final firstBefore = (jsonDecode(before) as List).cast<Map<String, dynamic>>().firstWhere((x) => x['name'] == 'プロパティ/title')['history'][0];
      expect(h.first, firstBefore);
    });

    test('規則に反する記録は、書かない(ファイルは変わらない)', () {
      final text = store.fileOf('e_thing').readAsStringSync();
      expect(() => store.append('e_thing', 'プロパティ/title', grade: 'NC', comment: 'x'), throwsArgumentError);
      expect(() => store.append('e_thing', 'ない項目', grade: 'C'), throwsArgumentError);
      expect(() => store.append('nothing', 'その他', grade: 'C'), throwsArgumentError);
      expect(store.fileOf('e_thing').readAsStringSync(), text);
    });

    test('C にコメントや NC 区分を添えても、記録しない(C は記録しない規則)', () {
      final r = store.append('e_thing', 'その他', grade: 'C', nc: ['モレ'], comment: 'x');
      expect(r['comment'], '');
      expect(r['nc'], isEmpty);
    });

    test('画像は evaluation/img に保存し、記録からたどれる。MD も同時に書く', () {
      final r = store.append('e_thing', 'その他', grade: 'C', screenshot: Uint8List.fromList([1, 2, 3]));
      expect(r['image'], 'img/e_thing_1.png');
      expect(File('${tmp.path}/img/e_thing_1.png').readAsBytesSync(), [1, 2, 3]);
      final md = File('${store.dir.path}/e_thing.md').readAsStringSync();
      expect(md, contains('- その他: C'));
      expect(md, contains('\t- thingId'.trim()));
    });

    test('「画面に必要」を変える(入れ子のパスも)。無いプロパティはエラー', () {
      store.setNeeded('e_thing', 'other.code', false);
      expect(_node(store.load('e_thing')!, 'other.code')['needed'], false);
      store.setNeeded('e_thing', 'remarks', true);
      expect(_node(store.load('e_thing')!, 'remarks')['needed'], true);
      expect(() => store.setNeeded('e_thing', 'nothing', true), throwsArgumentError);
    });

    test('画面のパスに合うファイル: 一致か、その下(編集・新規)。長く合うものが先', () {
      store.write({..._doc(), 'id': 'e_thing_sub', 'path': '/e/thing/sub'});
      expect(store.forLocation('/e/thing').map((d) => d['id']), ['e_thing']);
      expect(store.forLocation('/e/thing/new?x=1').map((d) => d['id']), ['e_thing']);
      expect(store.forLocation('/e/thing/sub/9').map((d) => d['id']), ['e_thing_sub', 'e_thing']);
      expect(store.forLocation('/e/thingy'), isEmpty);
    });

    test('パスからファイル名: 規則的', () {
      expect(screenIdOf('/e/currency'), 'e_currency');
      expect(screenIdOf('/settings?a=1'), 'settings');
      expect(screenIdOf('/'), 'root');
    });
  });

  group('実際の画面のファイル(evaluation/screens)', () {
    final root = () {
      var d = Directory.current.absolute;
      while (!File('${d.path}/packages/features/doc/page_code_list.yml').existsSync()) {
        d = d.parent;
      }
      return d;
    }();
    final evalDir = Directory('${root.path}/apps/pms_app_example/evaluation');
    final manifest = jsonDecode(File('${evalDir.path}/manifest.json').readAsStringSync()) as Map<String, dynamic>;
    final entries = (manifest['screens'] as List).cast<Map<String, dynamic>>();

    Set<String> displayedOf(String key) {
      for (final m in featureModules.whereType<EntityDefinitionSource>()) {
        for (final d in m.definitions) {
          if (d.key == key) return {for (final f in d.fields) if (!f.hidden) f.key};
        }
      }
      throw StateError('実体の定義がありません: $key');
    }

    test('評価の対象: id・パスが重複しない。ファイルが 1 画面に 1 つずつ、過不足なくある', () {
      expect(entries.map((e) => e['id']).toSet(), hasLength(entries.length));
      expect(entries.map((e) => e['path']).toSet(), hasLength(entries.length));
      final files = Directory('${evalDir.path}/screens')
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.json'))
          .map((f) => f.uri.pathSegments.last.replaceAll('.json', ''))
          .toSet();
      expect(files, entries.map((e) => e['id']).toSet());
    });

    final regenerated = generateScreenDocs(repoRoot: root, evalDir: evalDir, displayedOf: displayedOf);
    // 本家のスキーマ(.schema/schema.graphql。Git に入れない)が無いと、画面用に抜き出したスキーマには、
    // 読んでいない列(例: revision)が無いため、共通列の「必要・モレ」は比べられない(CI ではそこを除く)
    final hasFull = File('${root.path}/.schema/schema.graphql').existsSync();
    for (final e in entries) {
      final id = e['id'] as String;
      final store = ScreensStore(Directory('${evalDir.path}/screens'));

      test('$id: 形式と評価の記録の規則に合う。画面のコードがある', () {
        final d = store.load(id)!;
        expect(validateScreenDoc(d), isEmpty);
        expect(d['id'], id);
        expect(d['path'], e['path']);
        // 画面のコードの一覧(page_code_list.yml)に無い画面は、空(コード未定義の指摘として残す)
        final code = d['screenCode'] as String;
        if (code.isEmpty) {
          expect(
            File('${root.path}/packages/features/doc/page_code_list.yml').readAsStringSync(),
            isNot(contains('- screen: ${e['screen']}\n')),
          );
        } else {
          expect(code, matches(RegExp(r'^[A-Z0-9]{2}$')));
        }
      });

      test('$id: モデルのツリー・共通列・画面の項目が、いまのモデルと実体の定義から作り直したものと一致する(論理名と評価は除く)', () {
        final stored = store.load(id)!;
        final fresh = Map<String, dynamic>.from(jsonDecode(jsonEncode(regenerated[id])) as Map);
        Object? strip(Object? v) {
          if (v is Map) {
            return {for (final k in v.keys) if (k != 'logical' && k != 'needed' && (hasFull || (k != 'required' && k != 'missing'))) k: strip(v[k])};
          }
          if (v is List) return [for (final x in v) strip(x)];
          return v;
        }

        expect(strip(stored['model']), strip(fresh['model']), reason: 'モデルが変わった。再生成: flutter test test/evaluation_generate_test.dart --dart-define=EVAL_GEN=true');
        expect(stored['screenFields'], fresh['screenFields']);
        expect(stored['classes'], fresh['classes']);
        final names = (stored['tests'] as List).where((t) => (t as Map)['obsolete'] != true).map((t) => (t as Map)['name']);
        expect(names, containsAll((fresh['tests'] as List).map((t) => (t as Map)['name']).where((n) => !(n as String).startsWith('プロパティ/'))));
      });

      test('$id: 画面に必要なプロパティには、テスト項目がある。MD は JSON と同じ内容', () {
        final d = store.load(id)!;
        final names = (d['tests'] as List).map((t) => (t as Map)['name']).toSet();
        void walk(List<dynamic> ns, String p) {
          for (final n in ns.cast<Map<String, dynamic>>()) {
            final path = p.isEmpty ? n['property'] as String : '$p.${n['property']}';
            final kids = (n['children'] as List?) ?? const [];
            if (kids.isEmpty && (n['needed'] == true || n['onScreen'] == true)) {
              expect(names, contains('プロパティ/$path'));
            }
            walk(kids, path);
          }
        }

        for (final q in (d['model']?['queries'] as List?) ?? const []) {
          walk((q as Map)['tree'] as List, (q['prefix'] as String?) ?? '');
        }
        expect(File('${evalDir.path}/screens/$id.md').readAsStringSync(), screenToMarkdown(d));
      });
    }
  });
}

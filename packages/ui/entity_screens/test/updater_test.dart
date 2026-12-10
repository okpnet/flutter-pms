import 'package:entity_screens/entity_screens.dart';
import 'package:flutter_test/flutter_test.dart';

class _Node {
  _Node(this.text);
  final String? text;
  String? get dictionaryValue => text;
}

class _Value {
  _Value(this.nodes);
  final List<_Node?> nodes;
}

class _Dictionary {
  _Dictionary(this.value);
  final _Value value;
}

class _Name {
  _Name(
    this.sharedDictionaryBySharedDictionaryNameId,
    this.sharedDictionaryBySharedDictionaryPronunciationId,
  );
  final _Dictionary? sharedDictionaryBySharedDictionaryNameId;
  final _Dictionary? sharedDictionaryBySharedDictionaryPronunciationId;
}

class _User {
  _User(this.name);
  final _Name? name;
}

class _Row {
  _Row(this.update_user);
  // ignore: non_constant_identifier_names
  final _User? update_user;
}

_Dictionary _d(String? v) => _Dictionary(_Value([_Node(v)]));

void main() {
  test('名前と読みから「名前(読み)」を作る(生成された型・Map の両方)', () {
    final row = _Row(_User(_Name(_d('田中'), _d('たなか'))));
    expect(entityUpdaterValue(row), {entityUpdaterKey: '田中(たなか)'});
    final map = {
      'update_user': {
        'name': {
          'sharedDictionaryBySharedDictionaryNameId': {
            'value': {
              'nodes': [
                {'dictionaryValue': '田中'},
              ],
            },
          },
        },
      },
    };
    expect(entityUpdaterValue(map), {entityUpdaterKey: '田中'});
  });

  test('更新者を読み込んでいない行・値が無い行は空', () {
    expect(entityUpdaterValue(Object()), isEmpty);
    expect(entityUpdaterValue(_Row(null)), isEmpty);
    expect(entityUpdaterValue(_Row(_User(_Name(_d(null), _d(null))))), isEmpty);
  });
}

import 'package:entity_screens/entity_screens.dart';
import 'package:flutter_test/flutter_test.dart';

/// 行の操作を出す条件: whenAny(どれかがオン)と whenNone(どれもオンでない)。
void main() {
  EntityRecord row(Map<String, String> v) => EntityRecord(id: 'x', values: v);

  test('whenNone: 指定した真偽の項目がどれもオンでない行にだけ出す', () {
    const a = RowAction(key: 'k', target: 't', whenNone: ['stop', 'closed']);
    expect(a.visibleFor(row({})), isTrue);
    expect(a.visibleFor(row({'stop': flagOn})), isFalse);
    expect(a.visibleFor(row({'closed': flagOn})), isFalse);
    expect(a.visibleFor(row({'stop': '', 'closed': ''})), isTrue);
  });

  test('whenAny と whenNone を併用すると、両方を満たす行にだけ出す', () {
    const a = RowAction(key: 'k', target: 't', whenAny: ['a'], whenNone: ['b']);
    expect(a.visibleFor(row({'a': flagOn})), isTrue);
    expect(a.visibleFor(row({'a': flagOn, 'b': flagOn})), isFalse);
    expect(a.visibleFor(row({})), isFalse);
  });

  test('条件が無ければ全行に出す。JSON に whenNone が出る', () {
    const a = RowAction(key: 'k', target: 't');
    expect(a.visibleFor(row({'stop': flagOn})), isTrue);
    expect(a.toJson().containsKey('whenNone'), isFalse);
    expect(
      const RowAction(key: 'k', target: 't', whenNone: ['s']).toJson()['whenNone'],
      ['s'],
    );
  });
}

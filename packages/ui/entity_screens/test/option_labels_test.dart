import 'package:entity_screens/entity_screens.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const f = FieldDefinition(
    key: 'scene',
    kind: FieldKind.choice,
    options: ['値A', '値B', '値C'],
    optionLabels: {
      '値A': {'ja': 'えー', 'en': 'A'},
      '値B': {'ja': 'びー'},
    },
  );

  test('選択肢の表示の文は、言語に合わせる。値(保存する文字)は変えない', () {
    expect(f.optionLabel('値A', 'en'), 'A');
    expect(f.optionLabel('値A', 'ja'), 'えー');
  });

  test('その言語の文が無ければ日本語、日本語も無ければ値そのまま', () {
    expect(f.optionLabel('値B', 'en'), 'びー');
    expect(f.optionLabel('値C', 'en'), '値C');
    expect(f.optionLabel('未定義', 'ja'), '未定義');
  });

  test('JSON に出る(エラー追跡用)', () {
    expect((f.toJson()['optionLabels'] as Map).keys, ['値A', '値B']);
    expect(const FieldDefinition(key: 'k').toJson().containsKey('optionLabels'), isFalse);
  });
}

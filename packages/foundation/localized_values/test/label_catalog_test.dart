import 'package:localized_values/localized_values.dart';
import 'package:test/test.dart';

void main() {
  final catalog = LabelCatalog.fromJson({
    'base': 'ja',
    'labels': {
      'title': {'ja': '請求書', 'en': 'Invoice'},
      'only_ja': {'ja': '日本語だけ'},
      'greet': {'ja': 'こんにちは、{name}さん', 'en': 'Hello, {name}'},
    },
  });

  test('言語 → 地域なし → 基準の言語の順で引く。キーが無いときはキー', () {
    expect(catalog.resolve('title', 'en'), 'Invoice');
    expect(catalog.resolve('title', 'en-US'), 'Invoice');
    expect(catalog.resolve('title', 'fr'), '請求書');
    expect(catalog.resolve('only_ja', 'en'), '日本語だけ');
    expect(catalog.resolve('nothing', 'en'), 'nothing');
  });

  test('{名前} は args で置き換える。{{ は {', () {
    expect(
      catalog.resolve('greet', 'en', args: {'name': 'Sato'}),
      'Hello, Sato',
    );
    expect(catalog.resolve('greet', 'ja'), 'こんにちは、{name}さん');
    expect(
      LabelCatalog({'k': LocalizedValues({'ja': '{{x}'})}).resolve('k', 'ja'),
      '{x}',
    );
  });

  test('翻訳の漏れ・追加・消去・名前の変更・注入(merge)', () {
    expect(catalog.missingFor('en'), ['only_ja']);
    final added = catalog.withValue('only_ja', 'en', 'Only Japanese');
    expect(added.missingFor('en'), isEmpty);
    expect(catalog.missingFor('en'), ['only_ja'], reason: '元は変わらない');
    expect(added.without('only_ja').contains('only_ja'), isFalse);
    expect(catalog.renamed('title', 'heading').resolve('heading', 'en'), 'Invoice');
    expect(
      catalog.renamed('title', 'greet').contains('title'),
      isTrue,
      reason: '既にあるキーには変えない',
    );
    final merged = catalog.merge(
      LabelCatalog.fromJson({
        'labels': {
          'title': {'en': 'Bill', 'ja': ''},
          'extra': {'ja': '追加'},
        },
      }),
    );
    expect(merged.resolve('title', 'en'), 'Bill');
    expect(merged.resolve('title', 'ja'), '請求書', reason: '空の値では上書きしない');
    expect(merged.resolve('extra', 'ja'), '追加');
  });

  test('JSON の往復。形の違う項目は読み飛ばす', () {
    expect(LabelCatalog.fromJson(catalog.toJson()).toJson(), catalog.toJson());
    final bad = LabelCatalog.fromJson({
      'labels': {
        'a': 'x',
        'b': {'ja': 'ok'},
      },
      'base': 3,
    });
    expect(bad.keys, ['b']);
    expect(bad.baseLanguage, 'ja');
  });
}

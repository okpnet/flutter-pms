import 'package:entity_screens/entity_screens.dart';
import 'package:flutter_test/flutter_test.dart';

/// 小数の桁数の上限(scale)。保存すると丸められる入力は拒否する(部品表の所要量 0.006 が 0.01 になった問題)。
const _def = EntityDefinition(
  key: 'scaletest',
  fields: [
    FieldDefinition(key: 'qty', kind: FieldKind.number, scale: 6),
    FieldDefinition(key: 'free', kind: FieldKind.number, required: false),
  ],
);

Future<Map<String, EntityFieldError>> _errors(Map<String, String> v) async {
  try {
    await InMemoryEntityRepository(_def).save(EntityRecord(id: '', values: v));
    return {};
  } on EntityValidationException catch (e) {
    return e.errors;
  }
}

void main() {
  group('scale(小数の桁の上限)', () {
    test('上限の桁までは受け付ける(0.006・0.000001)', () async {
      expect(await _errors({'qty': '0.006'}), isEmpty);
      expect(await _errors({'qty': '0.000001'}), isEmpty);
      expect(await _errors({'qty': '12'}), isEmpty);
    });

    test('上限を超える桁は拒否する(0.0000001)', () async {
      expect(await _errors({'qty': '0.0000001'}), {'qty': EntityFieldError.tooManyDecimals});
    });

    test('末尾の 0 は数えない(1.5000000)・指数表記は展開して数える', () async {
      expect(await _errors({'qty': '1.5000000'}), isEmpty);
      expect(await _errors({'qty': '1e-7'}), {'qty': EntityFieldError.tooManyDecimals});
      expect(await _errors({'qty': '1e-6'}), isEmpty);
    });

    test('scale が無い項目は検査しない', () async {
      expect(await _errors({'qty': '1', 'free': '0.123456789'}), isEmpty);
    });

    test('toJson に含まれる', () {
      expect(_def.fields[0].toJson()['scale'], 6);
      expect(_def.fields[1].toJson().containsKey('scale'), isFalse);
    });
  });
}

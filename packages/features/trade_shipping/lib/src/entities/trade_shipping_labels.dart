import 'package:entity_screens/entity_screens.dart';

import '../i18n/strings_provider.dart';

/// 返品の実体と項目の表示名。言語ファイル(`lib/src/i18n`)の値を返す。
class TradeShippingLabels implements EntityLabels {
  const TradeShippingLabels(this._t);

  final TradeShippingStrings _t;

  /// トップメニューのグループの表示名。
  String get menuGroup => (_t['menu.group'] as String?) ?? '';

  @override
  String entity(String entityKey) =>
      (_t['entity.$entityKey.title'] as String?) ?? entityKey;

  @override
  String field(String entityKey, String fieldKey) =>
      (_t['entity.$entityKey.fields.f_$fieldKey'] as String?) ?? fieldKey;

  @override
  String reverse(String entityKey, String reverseEntityKey) => reverseEntityKey;
}

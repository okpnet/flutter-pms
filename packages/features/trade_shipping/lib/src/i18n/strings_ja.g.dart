///
/// Generated file. Do not edit.
///
// coverage:ignore-file
// ignore_for_file: type=lint, unused_import
// dart format off

part of 'strings.g.dart';

// Path: <root>
typedef TradeShippingStringsJa = TradeShippingStrings; // ignore: unused_element
class TradeShippingStrings with BaseTranslations<TradeShippingLocale, TradeShippingStrings> {
	/// You can call this constructor and build your own translation instance of this locale.
	/// Constructing via the enum [TradeShippingLocale.build] is preferred.
	TradeShippingStrings({Map<String, Node>? overrides, PluralResolver? cardinalResolver, PluralResolver? ordinalResolver, TranslationMetadata<TradeShippingLocale, TradeShippingStrings>? meta})
		: assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
		  _meta = meta ?? TranslationMetadata(
		    locale: TradeShippingLocale.ja,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  ) {
		_meta.setFlatMapFunction(_flatMapFunction);
	}

	/// Metadata for the translations of <ja>.
	final TranslationMetadata<TradeShippingLocale, TradeShippingStrings> _meta;
	@override TranslationMetadata<TradeShippingLocale, TradeShippingStrings> get $meta => _meta;

	/// Access flat map
	dynamic operator[](String key) => _meta.getTranslation(key);

	late final TradeShippingStrings _root = this; // ignore: unused_field

	TradeShippingStrings $copyWith({TranslationMetadata<TradeShippingLocale, TradeShippingStrings>? meta}) => TradeShippingStrings(meta: meta ?? this.$meta);

	// Translations
	late final TradeShippingStrings$entity$ja entity = TradeShippingStrings$entity$ja.internal(_root);
}

// Path: entity
class TradeShippingStrings$entity$ja {
	TradeShippingStrings$entity$ja.internal(this._root);

	final TradeShippingStrings _root; // ignore: unused_field

	// Translations
	late final TradeShippingStrings$entity$actshiprecord$ja actshiprecord = TradeShippingStrings$entity$actshiprecord$ja.internal(_root);
}

// Path: entity.actshiprecord
class TradeShippingStrings$entity$actshiprecord$ja {
	TradeShippingStrings$entity$actshiprecord$ja.internal(this._root);

	final TradeShippingStrings _root; // ignore: unused_field

	// Translations

	/// ja: '出荷実績の登録'
	String get title => '出荷実績の登録';

	late final TradeShippingStrings$entity$actshiprecord$fields$ja fields = TradeShippingStrings$entity$actshiprecord$fields$ja.internal(_root);
}

// Path: entity.actshiprecord.fields
class TradeShippingStrings$entity$actshiprecord$fields$ja {
	TradeShippingStrings$entity$actshiprecord$fields$ja.internal(this._root);

	final TradeShippingStrings _root; // ignore: unused_field

	// Translations

	/// ja: '出荷オーダー明細'
	String get f_target => '出荷オーダー明細';

	/// ja: '出荷数量'
	String get f_quantity => '出荷数量';

	/// ja: '出荷日'
	String get f_date => '出荷日';

	/// ja: '備考'
	String get f_remarks => '備考';
}

/// The flat map containing all translations for locale <ja>.
/// Only for edge cases! For simple maps, use the map function of this library.
///
/// The Dart AOT compiler has issues with very large switch statements,
/// so the map is split into smaller functions (512 entries each).
extension on TradeShippingStrings {
	dynamic _flatMapFunction(String path) {
		return switch (path) {
			'entity.actshiprecord.title' => '出荷実績の登録',
			'entity.actshiprecord.fields.f_target' => '出荷オーダー明細',
			'entity.actshiprecord.fields.f_quantity' => '出荷数量',
			'entity.actshiprecord.fields.f_date' => '出荷日',
			'entity.actshiprecord.fields.f_remarks' => '備考',
			_ => null,
		};
	}
}

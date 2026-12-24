///
/// Generated file. Do not edit.
///
// coverage:ignore-file
// ignore_for_file: type=lint, unused_import
// dart format off

part of 'strings.g.dart';

// Path: <root>
typedef LotPickerStringsJa = LotPickerStrings; // ignore: unused_element
class LotPickerStrings with BaseTranslations<LotPickerLocale, LotPickerStrings> {
	/// You can call this constructor and build your own translation instance of this locale.
	/// Constructing via the enum [LotPickerLocale.build] is preferred.
	LotPickerStrings({Map<String, Node>? overrides, PluralResolver? cardinalResolver, PluralResolver? ordinalResolver, TranslationMetadata<LotPickerLocale, LotPickerStrings>? meta})
		: assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
		  _meta = meta ?? TranslationMetadata(
		    locale: LotPickerLocale.ja,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  ) {
		_meta.setFlatMapFunction(_flatMapFunction);
	}

	/// Metadata for the translations of <ja>.
	final TranslationMetadata<LotPickerLocale, LotPickerStrings> _meta;
	@override TranslationMetadata<LotPickerLocale, LotPickerStrings> get $meta => _meta;

	/// Access flat map
	dynamic operator[](String key) => _meta.getTranslation(key);

	late final LotPickerStrings _root = this; // ignore: unused_field

	LotPickerStrings $copyWith({TranslationMetadata<LotPickerLocale, LotPickerStrings>? meta}) => LotPickerStrings(meta: meta ?? this.$meta);

	// Translations
	late final LotPickerStrings$entity$ja entity = LotPickerStrings$entity$ja.internal(_root);
}

// Path: entity
class LotPickerStrings$entity$ja {
	LotPickerStrings$entity$ja.internal(this._root);

	final LotPickerStrings _root; // ignore: unused_field

	// Translations
	late final LotPickerStrings$entity$lotvalpick$ja lotvalpick = LotPickerStrings$entity$lotvalpick$ja.internal(_root);
}

// Path: entity.lotvalpick
class LotPickerStrings$entity$lotvalpick$ja {
	LotPickerStrings$entity$lotvalpick$ja.internal(this._root);

	final LotPickerStrings _root; // ignore: unused_field

	// Translations

	/// ja: 'ロット'
	String get title => 'ロット';

	late final LotPickerStrings$entity$lotvalpick$fields$ja fields = LotPickerStrings$entity$lotvalpick$fields$ja.internal(_root);
}

// Path: entity.lotvalpick.fields
class LotPickerStrings$entity$lotvalpick$fields$ja {
	LotPickerStrings$entity$lotvalpick$fields$ja.internal(this._root);

	final LotPickerStrings _root; // ignore: unused_field

	// Translations

	/// ja: 'シンボル'
	String get f_symbol => 'シンボル';

	/// ja: '品目'
	String get f_item => '品目';

	/// ja: '数量'
	String get f_quantity => '数量';

	/// ja: '仮止め中'
	String get f_held => '仮止め中';

	/// ja: '社外の所有物'
	String get f_external_owned => '社外の所有物';

	/// ja: '譲渡で自社の物'
	String get f_transferred => '譲渡で自社の物';
}

/// The flat map containing all translations for locale <ja>.
/// Only for edge cases! For simple maps, use the map function of this library.
///
/// The Dart AOT compiler has issues with very large switch statements,
/// so the map is split into smaller functions (512 entries each).
extension on LotPickerStrings {
	dynamic _flatMapFunction(String path) {
		return switch (path) {
			'entity.lotvalpick.title' => 'ロット',
			'entity.lotvalpick.fields.f_symbol' => 'シンボル',
			'entity.lotvalpick.fields.f_item' => '品目',
			'entity.lotvalpick.fields.f_quantity' => '数量',
			'entity.lotvalpick.fields.f_held' => '仮止め中',
			'entity.lotvalpick.fields.f_external_owned' => '社外の所有物',
			'entity.lotvalpick.fields.f_transferred' => '譲渡で自社の物',
			_ => null,
		};
	}
}

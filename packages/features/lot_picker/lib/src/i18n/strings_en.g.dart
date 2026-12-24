///
/// Generated file. Do not edit.
///
// coverage:ignore-file
// ignore_for_file: type=lint, unused_import
// dart format off

import 'package:intl/intl.dart';
import 'package:slang/generated.dart';
import 'strings.g.dart';

// Path: <root>
class LotPickerStringsEn extends LotPickerStrings with BaseTranslations<LotPickerLocale, LotPickerStrings> {
	/// You can call this constructor and build your own translation instance of this locale.
	/// Constructing via the enum [LotPickerLocale.build] is preferred.
	LotPickerStringsEn({Map<String, Node>? overrides, PluralResolver? cardinalResolver, PluralResolver? ordinalResolver, TranslationMetadata<LotPickerLocale, LotPickerStrings>? meta})
		: assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
		  _meta = meta ?? TranslationMetadata(
		    locale: LotPickerLocale.en,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  ),
		  super(cardinalResolver: cardinalResolver, ordinalResolver: ordinalResolver) {
		_meta.setFlatMapFunction(_flatMapFunction);
	}

	/// Metadata for the translations of <en>.
	final TranslationMetadata<LotPickerLocale, LotPickerStrings> _meta;
	@override TranslationMetadata<LotPickerLocale, LotPickerStrings> get $meta => _meta;

	/// Access flat map
	@override dynamic operator[](String key) => _meta.getTranslation(key) ?? super[key];

	late final LotPickerStringsEn _root = this; // ignore: unused_field

	@override 
	LotPickerStringsEn $copyWith({TranslationMetadata<LotPickerLocale, LotPickerStrings>? meta}) => LotPickerStringsEn(meta: meta ?? this.$meta);

	// Translations
	@override late final _LotPickerStrings$entity$en entity = _LotPickerStrings$entity$en._(_root);
}

// Path: entity
class _LotPickerStrings$entity$en extends LotPickerStrings$entity$ja {
	_LotPickerStrings$entity$en._(LotPickerStringsEn root) : this._root = root, super.internal(root);

	final LotPickerStringsEn _root; // ignore: unused_field

	// Translations
	@override late final _LotPickerStrings$entity$lotvalpick$en lotvalpick = _LotPickerStrings$entity$lotvalpick$en._(_root);
}

// Path: entity.lotvalpick
class _LotPickerStrings$entity$lotvalpick$en extends LotPickerStrings$entity$lotvalpick$ja {
	_LotPickerStrings$entity$lotvalpick$en._(LotPickerStringsEn root) : this._root = root, super.internal(root);

	final LotPickerStringsEn _root; // ignore: unused_field

	// Translations
	@override String get title => 'Lot';
	@override late final _LotPickerStrings$entity$lotvalpick$fields$en fields = _LotPickerStrings$entity$lotvalpick$fields$en._(_root);
}

// Path: entity.lotvalpick.fields
class _LotPickerStrings$entity$lotvalpick$fields$en extends LotPickerStrings$entity$lotvalpick$fields$ja {
	_LotPickerStrings$entity$lotvalpick$fields$en._(LotPickerStringsEn root) : this._root = root, super.internal(root);

	final LotPickerStringsEn _root; // ignore: unused_field

	// Translations
	@override String get f_symbol => 'Symbol';
	@override String get f_item => 'Item';
	@override String get f_quantity => 'Quantity';
	@override String get f_held => 'Held';
	@override String get f_external_owned => 'Externally owned';
	@override String get f_transferred => 'Transferred';
}

/// The flat map containing all translations for locale <en>.
/// Only for edge cases! For simple maps, use the map function of this library.
///
/// The Dart AOT compiler has issues with very large switch statements,
/// so the map is split into smaller functions (512 entries each).
extension on LotPickerStringsEn {
	dynamic _flatMapFunction(String path) {
		return switch (path) {
			'entity.lotvalpick.title' => 'Lot',
			'entity.lotvalpick.fields.f_symbol' => 'Symbol',
			'entity.lotvalpick.fields.f_item' => 'Item',
			'entity.lotvalpick.fields.f_quantity' => 'Quantity',
			'entity.lotvalpick.fields.f_held' => 'Held',
			'entity.lotvalpick.fields.f_external_owned' => 'Externally owned',
			'entity.lotvalpick.fields.f_transferred' => 'Transferred',
			_ => null,
		};
	}
}

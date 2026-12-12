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
class SharedMasterStringsEn extends SharedMasterStrings with BaseTranslations<SharedMasterLocale, SharedMasterStrings> {
	/// You can call this constructor and build your own translation instance of this locale.
	/// Constructing via the enum [SharedMasterLocale.build] is preferred.
	SharedMasterStringsEn({Map<String, Node>? overrides, PluralResolver? cardinalResolver, PluralResolver? ordinalResolver, TranslationMetadata<SharedMasterLocale, SharedMasterStrings>? meta})
		: assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
		  _meta = meta ?? TranslationMetadata(
		    locale: SharedMasterLocale.en,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  ),
		  super(cardinalResolver: cardinalResolver, ordinalResolver: ordinalResolver) {
		_meta.setFlatMapFunction(_flatMapFunction);
	}

	/// Metadata for the translations of <en>.
	final TranslationMetadata<SharedMasterLocale, SharedMasterStrings> _meta;
	@override TranslationMetadata<SharedMasterLocale, SharedMasterStrings> get $meta => _meta;

	/// Access flat map
	@override dynamic operator[](String key) => _meta.getTranslation(key) ?? super[key];

	late final SharedMasterStringsEn _root = this; // ignore: unused_field

	@override 
	SharedMasterStringsEn $copyWith({TranslationMetadata<SharedMasterLocale, SharedMasterStrings>? meta}) => SharedMasterStringsEn(meta: meta ?? this.$meta);

	// Translations
	@override late final _SharedMasterStrings$complaintAction$en complaintAction = _SharedMasterStrings$complaintAction$en._(_root);
	@override late final _SharedMasterStrings$common$en common = _SharedMasterStrings$common$en._(_root);
	@override late final _SharedMasterStrings$menu$en menu = _SharedMasterStrings$menu$en._(_root);
	@override late final _SharedMasterStrings$stakeholder$en stakeholder = _SharedMasterStrings$stakeholder$en._(_root);
}

// Path: complaintAction
class _SharedMasterStrings$complaintAction$en extends SharedMasterStrings$complaintAction$ja {
	_SharedMasterStrings$complaintAction$en._(SharedMasterStringsEn root) : this._root = root, super.internal(root);

	final SharedMasterStringsEn _root; // ignore: unused_field

	// Translations
	@override String get stakeholder => 'Register complaint';
}

// Path: common
class _SharedMasterStrings$common$en extends SharedMasterStrings$common$ja {
	_SharedMasterStrings$common$en._(SharedMasterStringsEn root) : this._root = root, super.internal(root);

	final SharedMasterStringsEn _root; // ignore: unused_field

	// Translations
	@override String get save => 'Save';
	@override String get delete => 'Delete';
	@override String get cancel => 'Cancel';
}

// Path: menu
class _SharedMasterStrings$menu$en extends SharedMasterStrings$menu$ja {
	_SharedMasterStrings$menu$en._(SharedMasterStringsEn root) : this._root = root, super.internal(root);

	final SharedMasterStringsEn _root; // ignore: unused_field

	// Translations
	@override String get sales => 'Sales';
	@override String get purchasing => 'Purchasing';
}

// Path: stakeholder
class _SharedMasterStrings$stakeholder$en extends SharedMasterStrings$stakeholder$ja {
	_SharedMasterStrings$stakeholder$en._(SharedMasterStringsEn root) : this._root = root, super.internal(root);

	final SharedMasterStringsEn _root; // ignore: unused_field

	// Translations
	@override String get customerLedger => 'Customers';
	@override String get supplierLedger => 'Suppliers';
	@override String get provisionLedger => 'Provisions';
	@override String get customerPick => 'Select a customer';
	@override String get supplierPick => 'Select a supplier';
	@override String get carrierPick => 'Select a carrier';
}

/// The flat map containing all translations for locale <en>.
/// Only for edge cases! For simple maps, use the map function of this library.
///
/// The Dart AOT compiler has issues with very large switch statements,
/// so the map is split into smaller functions (512 entries each).
extension on SharedMasterStringsEn {
	dynamic _flatMapFunction(String path) {
		return switch (path) {
			'complaintAction.stakeholder' => 'Register complaint',
			'common.save' => 'Save',
			'common.delete' => 'Delete',
			'common.cancel' => 'Cancel',
			'menu.sales' => 'Sales',
			'menu.purchasing' => 'Purchasing',
			'stakeholder.customerLedger' => 'Customers',
			'stakeholder.supplierLedger' => 'Suppliers',
			'stakeholder.provisionLedger' => 'Provisions',
			'stakeholder.customerPick' => 'Select a customer',
			'stakeholder.supplierPick' => 'Select a supplier',
			'stakeholder.carrierPick' => 'Select a carrier',
			_ => null,
		};
	}
}

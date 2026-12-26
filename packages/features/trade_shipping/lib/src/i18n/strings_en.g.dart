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
class TradeShippingStringsEn extends TradeShippingStrings with BaseTranslations<TradeShippingLocale, TradeShippingStrings> {
	/// You can call this constructor and build your own translation instance of this locale.
	/// Constructing via the enum [TradeShippingLocale.build] is preferred.
	TradeShippingStringsEn({Map<String, Node>? overrides, PluralResolver? cardinalResolver, PluralResolver? ordinalResolver, TranslationMetadata<TradeShippingLocale, TradeShippingStrings>? meta})
		: assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
		  _meta = meta ?? TranslationMetadata(
		    locale: TradeShippingLocale.en,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  ),
		  super(cardinalResolver: cardinalResolver, ordinalResolver: ordinalResolver) {
		_meta.setFlatMapFunction(_flatMapFunction);
	}

	/// Metadata for the translations of <en>.
	final TranslationMetadata<TradeShippingLocale, TradeShippingStrings> _meta;
	@override TranslationMetadata<TradeShippingLocale, TradeShippingStrings> get $meta => _meta;

	/// Access flat map
	@override dynamic operator[](String key) => _meta.getTranslation(key) ?? super[key];

	late final TradeShippingStringsEn _root = this; // ignore: unused_field

	@override 
	TradeShippingStringsEn $copyWith({TranslationMetadata<TradeShippingLocale, TradeShippingStrings>? meta}) => TradeShippingStringsEn(meta: meta ?? this.$meta);

	// Translations
	@override late final _TradeShippingStrings$menu$en menu = _TradeShippingStrings$menu$en._(_root);
	@override late final _TradeShippingStrings$entity$en entity = _TradeShippingStrings$entity$en._(_root);
}

// Path: menu
class _TradeShippingStrings$menu$en extends TradeShippingStrings$menu$ja {
	_TradeShippingStrings$menu$en._(TradeShippingStringsEn root) : this._root = root, super.internal(root);

	final TradeShippingStringsEn _root; // ignore: unused_field

	// Translations
	@override String get group => 'Shipments';
}

// Path: entity
class _TradeShippingStrings$entity$en extends TradeShippingStrings$entity$ja {
	_TradeShippingStrings$entity$en._(TradeShippingStringsEn root) : this._root = root, super.internal(root);

	final TradeShippingStringsEn _root; // ignore: unused_field

	// Translations
	@override late final _TradeShippingStrings$entity$shiphistory$en shiphistory = _TradeShippingStrings$entity$shiphistory$en._(_root);
	@override late final _TradeShippingStrings$entity$actshiprecord$en actshiprecord = _TradeShippingStrings$entity$actshiprecord$en._(_root);
}

// Path: entity.shiphistory
class _TradeShippingStrings$entity$shiphistory$en extends TradeShippingStrings$entity$shiphistory$ja {
	_TradeShippingStrings$entity$shiphistory$en._(TradeShippingStringsEn root) : this._root = root, super.internal(root);

	final TradeShippingStringsEn _root; // ignore: unused_field

	// Translations
	@override String get title => 'Shipment history';
	@override late final _TradeShippingStrings$entity$shiphistory$fields$en fields = _TradeShippingStrings$entity$shiphistory$fields$en._(_root);
}

// Path: entity.actshiprecord
class _TradeShippingStrings$entity$actshiprecord$en extends TradeShippingStrings$entity$actshiprecord$ja {
	_TradeShippingStrings$entity$actshiprecord$en._(TradeShippingStringsEn root) : this._root = root, super.internal(root);

	final TradeShippingStringsEn _root; // ignore: unused_field

	// Translations
	@override String get title => 'Register shipment';
	@override late final _TradeShippingStrings$entity$actshiprecord$fields$en fields = _TradeShippingStrings$entity$actshiprecord$fields$en._(_root);
}

// Path: entity.shiphistory.fields
class _TradeShippingStrings$entity$shiphistory$fields$en extends TradeShippingStrings$entity$shiphistory$fields$ja {
	_TradeShippingStrings$entity$shiphistory$fields$en._(TradeShippingStringsEn root) : this._root = root, super.internal(root);

	final TradeShippingStringsEn _root; // ignore: unused_field

	// Translations
	@override String get f_shipping_date => 'Shipped on';
	@override String get f_symbol => 'Symbol';
	@override String get f_customer => 'Customer';
	@override String get f_item => 'Item';
	@override String get f_quantity => 'Quantity';
	@override String get f_amount => 'Amount';
	@override String get f_amount_base => 'Amount (base currency)';
	@override String get f_rate_provisional => 'Provisional rate';
}

// Path: entity.actshiprecord.fields
class _TradeShippingStrings$entity$actshiprecord$fields$en extends TradeShippingStrings$entity$actshiprecord$fields$ja {
	_TradeShippingStrings$entity$actshiprecord$fields$en._(TradeShippingStringsEn root) : this._root = root, super.internal(root);

	final TradeShippingStringsEn _root; // ignore: unused_field

	// Translations
	@override String get f_target => 'Shipping order line';
	@override String get f_quantity => 'Shipped quantity';
	@override String get f_date => 'Shipping date';
	@override String get f_remarks => 'Remarks';
	@override String get f_skipwarn => '⚠ Skipped processes (no record in previous process)';
}

/// The flat map containing all translations for locale <en>.
/// Only for edge cases! For simple maps, use the map function of this library.
///
/// The Dart AOT compiler has issues with very large switch statements,
/// so the map is split into smaller functions (512 entries each).
extension on TradeShippingStringsEn {
	dynamic _flatMapFunction(String path) {
		return switch (path) {
			'menu.group' => 'Shipments',
			'entity.shiphistory.title' => 'Shipment history',
			'entity.shiphistory.fields.f_shipping_date' => 'Shipped on',
			'entity.shiphistory.fields.f_symbol' => 'Symbol',
			'entity.shiphistory.fields.f_customer' => 'Customer',
			'entity.shiphistory.fields.f_item' => 'Item',
			'entity.shiphistory.fields.f_quantity' => 'Quantity',
			'entity.shiphistory.fields.f_amount' => 'Amount',
			'entity.shiphistory.fields.f_amount_base' => 'Amount (base currency)',
			'entity.shiphistory.fields.f_rate_provisional' => 'Provisional rate',
			'entity.actshiprecord.title' => 'Register shipment',
			'entity.actshiprecord.fields.f_target' => 'Shipping order line',
			'entity.actshiprecord.fields.f_quantity' => 'Shipped quantity',
			'entity.actshiprecord.fields.f_date' => 'Shipping date',
			'entity.actshiprecord.fields.f_remarks' => 'Remarks',
			'entity.actshiprecord.fields.f_skipwarn' => '⚠ Skipped processes (no record in previous process)',
			_ => null,
		};
	}
}

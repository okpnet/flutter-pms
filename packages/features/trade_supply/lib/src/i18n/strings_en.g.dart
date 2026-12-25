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
class TradeSupplyStringsEn extends TradeSupplyStrings with BaseTranslations<TradeSupplyLocale, TradeSupplyStrings> {
	/// You can call this constructor and build your own translation instance of this locale.
	/// Constructing via the enum [TradeSupplyLocale.build] is preferred.
	TradeSupplyStringsEn({Map<String, Node>? overrides, PluralResolver? cardinalResolver, PluralResolver? ordinalResolver, TranslationMetadata<TradeSupplyLocale, TradeSupplyStrings>? meta})
		: assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
		  _meta = meta ?? TranslationMetadata(
		    locale: TradeSupplyLocale.en,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  ),
		  super(cardinalResolver: cardinalResolver, ordinalResolver: ordinalResolver) {
		_meta.setFlatMapFunction(_flatMapFunction);
	}

	/// Metadata for the translations of <en>.
	final TranslationMetadata<TradeSupplyLocale, TradeSupplyStrings> _meta;
	@override TranslationMetadata<TradeSupplyLocale, TradeSupplyStrings> get $meta => _meta;

	/// Access flat map
	@override dynamic operator[](String key) => _meta.getTranslation(key) ?? super[key];

	late final TradeSupplyStringsEn _root = this; // ignore: unused_field

	@override 
	TradeSupplyStringsEn $copyWith({TranslationMetadata<TradeSupplyLocale, TradeSupplyStrings>? meta}) => TradeSupplyStringsEn(meta: meta ?? this.$meta);

	// Translations
	@override late final _TradeSupplyStrings$menu$en menu = _TradeSupplyStrings$menu$en._(_root);
	@override late final _TradeSupplyStrings$entity$en entity = _TradeSupplyStrings$entity$en._(_root);
}

// Path: menu
class _TradeSupplyStrings$menu$en extends TradeSupplyStrings$menu$ja {
	_TradeSupplyStrings$menu$en._(TradeSupplyStringsEn root) : this._root = root, super.internal(root);

	final TradeSupplyStringsEn _root; // ignore: unused_field

	// Translations
	@override String get group => 'Supply';
}

// Path: entity
class _TradeSupplyStrings$entity$en extends TradeSupplyStrings$entity$ja {
	_TradeSupplyStrings$entity$en._(TradeSupplyStringsEn root) : this._root = root, super.internal(root);

	final TradeSupplyStringsEn _root; // ignore: unused_field

	// Translations
	@override late final _TradeSupplyStrings$entity$supplyhistory$en supplyhistory = _TradeSupplyStrings$entity$supplyhistory$en._(_root);
	@override late final _TradeSupplyStrings$entity$actordersupply$en actordersupply = _TradeSupplyStrings$entity$actordersupply$en._(_root);
	@override late final _TradeSupplyStrings$entity$actpursupply$en actpursupply = _TradeSupplyStrings$entity$actpursupply$en._(_root);
	@override late final _TradeSupplyStrings$entity$actordersupplyreceive$en actordersupplyreceive = _TradeSupplyStrings$entity$actordersupplyreceive$en._(_root);
	@override late final _TradeSupplyStrings$entity$actordersupplyhold$en actordersupplyhold = _TradeSupplyStrings$entity$actordersupplyhold$en._(_root);
	@override late final _TradeSupplyStrings$entity$actordersupplyinspect$en actordersupplyinspect = _TradeSupplyStrings$entity$actordersupplyinspect$en._(_root);
	@override late final _TradeSupplyStrings$entity$supplyinspectable$en supplyinspectable = _TradeSupplyStrings$entity$supplyinspectable$en._(_root);
	@override late final _TradeSupplyStrings$entity$supplyreceivable$en supplyreceivable = _TradeSupplyStrings$entity$supplyreceivable$en._(_root);
}

// Path: entity.supplyhistory
class _TradeSupplyStrings$entity$supplyhistory$en extends TradeSupplyStrings$entity$supplyhistory$ja {
	_TradeSupplyStrings$entity$supplyhistory$en._(TradeSupplyStringsEn root) : this._root = root, super.internal(root);

	final TradeSupplyStringsEn _root; // ignore: unused_field

	// Translations
	@override String get title => 'Supply history';
	@override late final _TradeSupplyStrings$entity$supplyhistory$fields$en fields = _TradeSupplyStrings$entity$supplyhistory$fields$en._(_root);
}

// Path: entity.actordersupply
class _TradeSupplyStrings$entity$actordersupply$en extends TradeSupplyStrings$entity$actordersupply$ja {
	_TradeSupplyStrings$entity$actordersupply$en._(TradeSupplyStringsEn root) : this._root = root, super.internal(root);

	final TradeSupplyStringsEn _root; // ignore: unused_field

	// Translations
	@override String get title => 'Supply plan of order line (from customer)';
	@override late final _TradeSupplyStrings$entity$actordersupply$fields$en fields = _TradeSupplyStrings$entity$actordersupply$fields$en._(_root);
}

// Path: entity.actpursupply
class _TradeSupplyStrings$entity$actpursupply$en extends TradeSupplyStrings$entity$actpursupply$ja {
	_TradeSupplyStrings$entity$actpursupply$en._(TradeSupplyStringsEn root) : this._root = root, super.internal(root);

	final TradeSupplyStringsEn _root; // ignore: unused_field

	// Translations
	@override String get title => 'Supply of purchase line (to supplier)';
	@override late final _TradeSupplyStrings$entity$actpursupply$fields$en fields = _TradeSupplyStrings$entity$actpursupply$fields$en._(_root);
}

// Path: entity.actordersupplyreceive
class _TradeSupplyStrings$entity$actordersupplyreceive$en extends TradeSupplyStrings$entity$actordersupplyreceive$ja {
	_TradeSupplyStrings$entity$actordersupplyreceive$en._(TradeSupplyStringsEn root) : this._root = root, super.internal(root);

	final TradeSupplyStringsEn _root; // ignore: unused_field

	// Translations
	@override String get title => 'Receive and inspect supplied material (from customer)';
	@override late final _TradeSupplyStrings$entity$actordersupplyreceive$fields$en fields = _TradeSupplyStrings$entity$actordersupplyreceive$fields$en._(_root);
}

// Path: entity.actordersupplyhold
class _TradeSupplyStrings$entity$actordersupplyhold$en extends TradeSupplyStrings$entity$actordersupplyhold$ja {
	_TradeSupplyStrings$entity$actordersupplyhold$en._(TradeSupplyStringsEn root) : this._root = root, super.internal(root);

	final TradeSupplyStringsEn _root; // ignore: unused_field

	// Translations
	@override String get title => 'Receive supplied material (before inspection)';
	@override late final _TradeSupplyStrings$entity$actordersupplyhold$fields$en fields = _TradeSupplyStrings$entity$actordersupplyhold$fields$en._(_root);
}

// Path: entity.actordersupplyinspect
class _TradeSupplyStrings$entity$actordersupplyinspect$en extends TradeSupplyStrings$entity$actordersupplyinspect$ja {
	_TradeSupplyStrings$entity$actordersupplyinspect$en._(TradeSupplyStringsEn root) : this._root = root, super.internal(root);

	final TradeSupplyStringsEn _root; // ignore: unused_field

	// Translations
	@override String get title => 'Inspect supplied material';
	@override late final _TradeSupplyStrings$entity$actordersupplyinspect$fields$en fields = _TradeSupplyStrings$entity$actordersupplyinspect$fields$en._(_root);
}

// Path: entity.supplyinspectable
class _TradeSupplyStrings$entity$supplyinspectable$en extends TradeSupplyStrings$entity$supplyinspectable$ja {
	_TradeSupplyStrings$entity$supplyinspectable$en._(TradeSupplyStringsEn root) : this._root = root, super.internal(root);

	final TradeSupplyStringsEn _root; // ignore: unused_field

	// Translations
	@override String get title => 'Lots awaiting inspection';
	@override late final _TradeSupplyStrings$entity$supplyinspectable$fields$en fields = _TradeSupplyStrings$entity$supplyinspectable$fields$en._(_root);
}

// Path: entity.supplyreceivable
class _TradeSupplyStrings$entity$supplyreceivable$en extends TradeSupplyStrings$entity$supplyreceivable$ja {
	_TradeSupplyStrings$entity$supplyreceivable$en._(TradeSupplyStringsEn root) : this._root = root, super.internal(root);

	final TradeSupplyStringsEn _root; // ignore: unused_field

	// Translations
	@override String get title => 'Supply line to receive';
	@override late final _TradeSupplyStrings$entity$supplyreceivable$fields$en fields = _TradeSupplyStrings$entity$supplyreceivable$fields$en._(_root);
}

// Path: entity.supplyhistory.fields
class _TradeSupplyStrings$entity$supplyhistory$fields$en extends TradeSupplyStrings$entity$supplyhistory$fields$ja {
	_TradeSupplyStrings$entity$supplyhistory$fields$en._(TradeSupplyStringsEn root) : this._root = root, super.internal(root);

	final TradeSupplyStringsEn _root; // ignore: unused_field

	// Translations
	@override String get f_scheduled_at => 'Scheduled on';
	@override String get f_symbol => 'Symbol';
	@override String get f_stakeholder => 'Counterpart';
	@override String get f_item => 'Item';
	@override String get f_receive => 'Receive';
	@override String get f_counterpart_owns => 'Owned by counterpart';
	@override String get f_company_owns => 'Owned by us';
	@override String get f_quantity => 'Planned quantity';
	@override String get f_linked_lot_quantity => 'Linked quantity';
	@override String get f_remaining_quantity => 'Remaining';
	@override String get f_current_quantity => 'Current quantity';
	@override String get f_paid_supply => 'Paid';
	@override String get f_paid_by_switch => 'Switched';
	@override String get f_unit_price => 'Unit price';
	@override String get f_paid_amount => 'Billed amount';
}

// Path: entity.actordersupply.fields
class _TradeSupplyStrings$entity$actordersupply$fields$en extends TradeSupplyStrings$entity$actordersupply$fields$ja {
	_TradeSupplyStrings$entity$actordersupply$fields$en._(TradeSupplyStringsEn root) : this._root = root, super.internal(root);

	final TradeSupplyStringsEn _root; // ignore: unused_field

	// Translations
	@override String get f_target => 'Target';
	@override String get f_item => 'Item';
	@override String get f_scene => 'Scene';
	@override String get f_lot => 'Lot';
	@override String get f_complaint => 'Cause (complaint)';
	@override String get f_resource_plan => 'Material plan to cover';
	@override String get f_container => 'Container to hand over to';
	@override String get f_quantity => 'Quantity';
	@override String get f_unit_price => 'Unit price';
	@override String get f_scheduled_at => 'Scheduled date';
	@override String get f_reason => 'Reason';
}

// Path: entity.actpursupply.fields
class _TradeSupplyStrings$entity$actpursupply$fields$en extends TradeSupplyStrings$entity$actpursupply$fields$ja {
	_TradeSupplyStrings$entity$actpursupply$fields$en._(TradeSupplyStringsEn root) : this._root = root, super.internal(root);

	final TradeSupplyStringsEn _root; // ignore: unused_field

	// Translations
	@override String get f_target => 'Target';
	@override String get f_item => 'Item';
	@override String get f_scene => 'Scene';
	@override String get f_lot => 'Lot';
	@override String get f_complaint => 'Cause (complaint)';
	@override String get f_resource_plan => 'Material plan to cover';
	@override String get f_container => 'Container to hand over to';
	@override String get f_quantity => 'Quantity';
	@override String get f_unit_price => 'Unit price';
	@override String get f_scheduled_at => 'Scheduled date';
	@override String get f_reason => 'Reason';
}

// Path: entity.actordersupplyreceive.fields
class _TradeSupplyStrings$entity$actordersupplyreceive$fields$en extends TradeSupplyStrings$entity$actordersupplyreceive$fields$ja {
	_TradeSupplyStrings$entity$actordersupplyreceive$fields$en._(TradeSupplyStringsEn root) : this._root = root, super.internal(root);

	final TradeSupplyStringsEn _root; // ignore: unused_field

	// Translations
	@override String get f_target => 'Target';
	@override String get f_item => 'Item';
	@override String get f_supply_detail => 'Supply line';
	@override String get f_pass_quantity => 'Passed quantity';
	@override String get f_container => 'Container for passed';
	@override String get f_fail_quantity => 'Failed quantity';
	@override String get f_fail_container => 'Container for failed (held)';
	@override String get f_reason => 'Reason for failure';
}

// Path: entity.actordersupplyhold.fields
class _TradeSupplyStrings$entity$actordersupplyhold$fields$en extends TradeSupplyStrings$entity$actordersupplyhold$fields$ja {
	_TradeSupplyStrings$entity$actordersupplyhold$fields$en._(TradeSupplyStringsEn root) : this._root = root, super.internal(root);

	final TradeSupplyStringsEn _root; // ignore: unused_field

	// Translations
	@override String get f_target => 'Target';
	@override String get f_item => 'Item';
	@override String get f_supply_detail => 'Supply line';
	@override String get f_quantity => 'Quantity to receive';
	@override String get f_container => 'Container to store (on hold)';
	@override String get f_remarks => 'Remarks';
}

// Path: entity.actordersupplyinspect.fields
class _TradeSupplyStrings$entity$actordersupplyinspect$fields$en extends TradeSupplyStrings$entity$actordersupplyinspect$fields$ja {
	_TradeSupplyStrings$entity$actordersupplyinspect$fields$en._(TradeSupplyStringsEn root) : this._root = root, super.internal(root);

	final TradeSupplyStringsEn _root; // ignore: unused_field

	// Translations
	@override String get f_target => 'Target';
	@override String get f_item => 'Item';
	@override String get f_lot => 'Lot to inspect';
	@override String get f_pass_quantity => 'Passed quantity';
	@override String get f_reason => 'Reason for rejection';
}

// Path: entity.supplyinspectable.fields
class _TradeSupplyStrings$entity$supplyinspectable$fields$en extends TradeSupplyStrings$entity$supplyinspectable$fields$ja {
	_TradeSupplyStrings$entity$supplyinspectable$fields$en._(TradeSupplyStringsEn root) : this._root = root, super.internal(root);

	final TradeSupplyStringsEn _root; // ignore: unused_field

	// Translations
	@override String get f_symbol => 'Symbol';
	@override String get f_item => 'Item';
	@override String get f_quantity => 'Quantity';
	@override String get f_order_detail => 'Sales order line';
}

// Path: entity.supplyreceivable.fields
class _TradeSupplyStrings$entity$supplyreceivable$fields$en extends TradeSupplyStrings$entity$supplyreceivable$fields$ja {
	_TradeSupplyStrings$entity$supplyreceivable$fields$en._(TradeSupplyStringsEn root) : this._root = root, super.internal(root);

	final TradeSupplyStringsEn _root; // ignore: unused_field

	// Translations
	@override String get f_symbol => 'Symbol';
	@override String get f_item => 'Item';
	@override String get f_order_detail => 'Order line';
	@override String get f_scheduled_at => 'Scheduled date';
	@override String get f_quantity => 'Supplied quantity';
	@override String get f_linked_lot_quantity => 'Linked quantity';
	@override String get f_remaining_quantity => 'Not yet received';
}

/// The flat map containing all translations for locale <en>.
/// Only for edge cases! For simple maps, use the map function of this library.
///
/// The Dart AOT compiler has issues with very large switch statements,
/// so the map is split into smaller functions (512 entries each).
extension on TradeSupplyStringsEn {
	dynamic _flatMapFunction(String path) {
		return switch (path) {
			'menu.group' => 'Supply',
			'entity.supplyhistory.title' => 'Supply history',
			'entity.supplyhistory.fields.f_scheduled_at' => 'Scheduled on',
			'entity.supplyhistory.fields.f_symbol' => 'Symbol',
			'entity.supplyhistory.fields.f_stakeholder' => 'Counterpart',
			'entity.supplyhistory.fields.f_item' => 'Item',
			'entity.supplyhistory.fields.f_receive' => 'Receive',
			'entity.supplyhistory.fields.f_counterpart_owns' => 'Owned by counterpart',
			'entity.supplyhistory.fields.f_company_owns' => 'Owned by us',
			'entity.supplyhistory.fields.f_quantity' => 'Planned quantity',
			'entity.supplyhistory.fields.f_linked_lot_quantity' => 'Linked quantity',
			'entity.supplyhistory.fields.f_remaining_quantity' => 'Remaining',
			'entity.supplyhistory.fields.f_current_quantity' => 'Current quantity',
			'entity.supplyhistory.fields.f_paid_supply' => 'Paid',
			'entity.supplyhistory.fields.f_paid_by_switch' => 'Switched',
			'entity.supplyhistory.fields.f_unit_price' => 'Unit price',
			'entity.supplyhistory.fields.f_paid_amount' => 'Billed amount',
			'entity.actordersupply.title' => 'Supply plan of order line (from customer)',
			'entity.actordersupply.fields.f_target' => 'Target',
			'entity.actordersupply.fields.f_item' => 'Item',
			'entity.actordersupply.fields.f_scene' => 'Scene',
			'entity.actordersupply.fields.f_lot' => 'Lot',
			'entity.actordersupply.fields.f_complaint' => 'Cause (complaint)',
			'entity.actordersupply.fields.f_resource_plan' => 'Material plan to cover',
			'entity.actordersupply.fields.f_container' => 'Container to hand over to',
			'entity.actordersupply.fields.f_quantity' => 'Quantity',
			'entity.actordersupply.fields.f_unit_price' => 'Unit price',
			'entity.actordersupply.fields.f_scheduled_at' => 'Scheduled date',
			'entity.actordersupply.fields.f_reason' => 'Reason',
			'entity.actpursupply.title' => 'Supply of purchase line (to supplier)',
			'entity.actpursupply.fields.f_target' => 'Target',
			'entity.actpursupply.fields.f_item' => 'Item',
			'entity.actpursupply.fields.f_scene' => 'Scene',
			'entity.actpursupply.fields.f_lot' => 'Lot',
			'entity.actpursupply.fields.f_complaint' => 'Cause (complaint)',
			'entity.actpursupply.fields.f_resource_plan' => 'Material plan to cover',
			'entity.actpursupply.fields.f_container' => 'Container to hand over to',
			'entity.actpursupply.fields.f_quantity' => 'Quantity',
			'entity.actpursupply.fields.f_unit_price' => 'Unit price',
			'entity.actpursupply.fields.f_scheduled_at' => 'Scheduled date',
			'entity.actpursupply.fields.f_reason' => 'Reason',
			'entity.actordersupplyreceive.title' => 'Receive and inspect supplied material (from customer)',
			'entity.actordersupplyreceive.fields.f_target' => 'Target',
			'entity.actordersupplyreceive.fields.f_item' => 'Item',
			'entity.actordersupplyreceive.fields.f_supply_detail' => 'Supply line',
			'entity.actordersupplyreceive.fields.f_pass_quantity' => 'Passed quantity',
			'entity.actordersupplyreceive.fields.f_container' => 'Container for passed',
			'entity.actordersupplyreceive.fields.f_fail_quantity' => 'Failed quantity',
			'entity.actordersupplyreceive.fields.f_fail_container' => 'Container for failed (held)',
			'entity.actordersupplyreceive.fields.f_reason' => 'Reason for failure',
			'entity.actordersupplyhold.title' => 'Receive supplied material (before inspection)',
			'entity.actordersupplyhold.fields.f_target' => 'Target',
			'entity.actordersupplyhold.fields.f_item' => 'Item',
			'entity.actordersupplyhold.fields.f_supply_detail' => 'Supply line',
			'entity.actordersupplyhold.fields.f_quantity' => 'Quantity to receive',
			'entity.actordersupplyhold.fields.f_container' => 'Container to store (on hold)',
			'entity.actordersupplyhold.fields.f_remarks' => 'Remarks',
			'entity.actordersupplyinspect.title' => 'Inspect supplied material',
			'entity.actordersupplyinspect.fields.f_target' => 'Target',
			'entity.actordersupplyinspect.fields.f_item' => 'Item',
			'entity.actordersupplyinspect.fields.f_lot' => 'Lot to inspect',
			'entity.actordersupplyinspect.fields.f_pass_quantity' => 'Passed quantity',
			'entity.actordersupplyinspect.fields.f_reason' => 'Reason for rejection',
			'entity.supplyinspectable.title' => 'Lots awaiting inspection',
			'entity.supplyinspectable.fields.f_symbol' => 'Symbol',
			'entity.supplyinspectable.fields.f_item' => 'Item',
			'entity.supplyinspectable.fields.f_quantity' => 'Quantity',
			'entity.supplyinspectable.fields.f_order_detail' => 'Sales order line',
			'entity.supplyreceivable.title' => 'Supply line to receive',
			'entity.supplyreceivable.fields.f_symbol' => 'Symbol',
			'entity.supplyreceivable.fields.f_item' => 'Item',
			'entity.supplyreceivable.fields.f_order_detail' => 'Order line',
			'entity.supplyreceivable.fields.f_scheduled_at' => 'Scheduled date',
			'entity.supplyreceivable.fields.f_quantity' => 'Supplied quantity',
			'entity.supplyreceivable.fields.f_linked_lot_quantity' => 'Linked quantity',
			'entity.supplyreceivable.fields.f_remaining_quantity' => 'Not yet received',
			_ => null,
		};
	}
}

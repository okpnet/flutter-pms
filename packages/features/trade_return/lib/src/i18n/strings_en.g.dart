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
class TradeReturnStringsEn extends TradeReturnStrings with BaseTranslations<TradeReturnLocale, TradeReturnStrings> {
	/// You can call this constructor and build your own translation instance of this locale.
	/// Constructing via the enum [TradeReturnLocale.build] is preferred.
	TradeReturnStringsEn({Map<String, Node>? overrides, PluralResolver? cardinalResolver, PluralResolver? ordinalResolver, TranslationMetadata<TradeReturnLocale, TradeReturnStrings>? meta})
		: assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
		  _meta = meta ?? TranslationMetadata(
		    locale: TradeReturnLocale.en,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  ),
		  super(cardinalResolver: cardinalResolver, ordinalResolver: ordinalResolver) {
		_meta.setFlatMapFunction(_flatMapFunction);
	}

	/// Metadata for the translations of <en>.
	final TranslationMetadata<TradeReturnLocale, TradeReturnStrings> _meta;
	@override TranslationMetadata<TradeReturnLocale, TradeReturnStrings> get $meta => _meta;

	/// Access flat map
	@override dynamic operator[](String key) => _meta.getTranslation(key) ?? super[key];

	late final TradeReturnStringsEn _root = this; // ignore: unused_field

	@override 
	TradeReturnStringsEn $copyWith({TranslationMetadata<TradeReturnLocale, TradeReturnStrings>? meta}) => TradeReturnStringsEn(meta: meta ?? this.$meta);

	// Translations
	@override late final _TradeReturnStrings$menu$en menu = _TradeReturnStrings$menu$en._(_root);
	@override late final _TradeReturnStrings$entity$en entity = _TradeReturnStrings$entity$en._(_root);
}

// Path: menu
class _TradeReturnStrings$menu$en extends TradeReturnStrings$menu$ja {
	_TradeReturnStrings$menu$en._(TradeReturnStringsEn root) : this._root = root, super.internal(root);

	final TradeReturnStringsEn _root; // ignore: unused_field

	// Translations
	@override String get group => 'Returns';
}

// Path: entity
class _TradeReturnStrings$entity$en extends TradeReturnStrings$entity$ja {
	_TradeReturnStrings$entity$en._(TradeReturnStringsEn root) : this._root = root, super.internal(root);

	final TradeReturnStringsEn _root; // ignore: unused_field

	// Translations
	@override late final _TradeReturnStrings$entity$returnhistory$en returnhistory = _TradeReturnStrings$entity$returnhistory$en._(_root);
	@override late final _TradeReturnStrings$entity$actorderreturn$en actorderreturn = _TradeReturnStrings$entity$actorderreturn$en._(_root);
	@override late final _TradeReturnStrings$entity$actpurreturn$en actpurreturn = _TradeReturnStrings$entity$actpurreturn$en._(_root);
	@override late final _TradeReturnStrings$entity$returnkindreceive$en returnkindreceive = _TradeReturnStrings$entity$returnkindreceive$en._(_root);
	@override late final _TradeReturnStrings$entity$returnkindsend$en returnkindsend = _TradeReturnStrings$entity$returnkindsend$en._(_root);
}

// Path: entity.returnhistory
class _TradeReturnStrings$entity$returnhistory$en extends TradeReturnStrings$entity$returnhistory$ja {
	_TradeReturnStrings$entity$returnhistory$en._(TradeReturnStringsEn root) : this._root = root, super.internal(root);

	final TradeReturnStringsEn _root; // ignore: unused_field

	// Translations
	@override String get title => 'Return history';
	@override late final _TradeReturnStrings$entity$returnhistory$fields$en fields = _TradeReturnStrings$entity$returnhistory$fields$en._(_root);
}

// Path: entity.actorderreturn
class _TradeReturnStrings$entity$actorderreturn$en extends TradeReturnStrings$entity$actorderreturn$ja {
	_TradeReturnStrings$entity$actorderreturn$en._(TradeReturnStringsEn root) : this._root = root, super.internal(root);

	final TradeReturnStringsEn _root; // ignore: unused_field

	// Translations
	@override String get title => 'Return of order line (from customer)';
	@override late final _TradeReturnStrings$entity$actorderreturn$fields$en fields = _TradeReturnStrings$entity$actorderreturn$fields$en._(_root);
}

// Path: entity.actpurreturn
class _TradeReturnStrings$entity$actpurreturn$en extends TradeReturnStrings$entity$actpurreturn$ja {
	_TradeReturnStrings$entity$actpurreturn$en._(TradeReturnStringsEn root) : this._root = root, super.internal(root);

	final TradeReturnStringsEn _root; // ignore: unused_field

	// Translations
	@override String get title => 'Return of purchase line (to supplier)';
	@override late final _TradeReturnStrings$entity$actpurreturn$fields$en fields = _TradeReturnStrings$entity$actpurreturn$fields$en._(_root);
}

// Path: entity.returnkindreceive
class _TradeReturnStrings$entity$returnkindreceive$en extends TradeReturnStrings$entity$returnkindreceive$ja {
	_TradeReturnStrings$entity$returnkindreceive$en._(TradeReturnStringsEn root) : this._root = root, super.internal(root);

	final TradeReturnStringsEn _root; // ignore: unused_field

	// Translations
	@override String get title => 'Return kind (from customer)';
	@override late final _TradeReturnStrings$entity$returnkindreceive$fields$en fields = _TradeReturnStrings$entity$returnkindreceive$fields$en._(_root);
}

// Path: entity.returnkindsend
class _TradeReturnStrings$entity$returnkindsend$en extends TradeReturnStrings$entity$returnkindsend$ja {
	_TradeReturnStrings$entity$returnkindsend$en._(TradeReturnStringsEn root) : this._root = root, super.internal(root);

	final TradeReturnStringsEn _root; // ignore: unused_field

	// Translations
	@override String get title => 'Return kind (to supplier)';
	@override late final _TradeReturnStrings$entity$returnkindsend$fields$en fields = _TradeReturnStrings$entity$returnkindsend$fields$en._(_root);
}

// Path: entity.returnhistory.fields
class _TradeReturnStrings$entity$returnhistory$fields$en extends TradeReturnStrings$entity$returnhistory$fields$ja {
	_TradeReturnStrings$entity$returnhistory$fields$en._(TradeReturnStringsEn root) : this._root = root, super.internal(root);

	final TradeReturnStringsEn _root; // ignore: unused_field

	// Translations
	@override String get f_return_at => 'Returned on';
	@override String get f_code => 'Code';
	@override String get f_receive => 'From customer';
	@override String get f_return_kind => 'Return kind';
	@override String get f_stakeholder => 'Counterpart';
	@override String get f_item => 'Item';
	@override String get f_quantity => 'Quantity';
	@override String get f_replacement => 'Replacement';
	@override String get f_reason => 'Reason';
}

// Path: entity.actorderreturn.fields
class _TradeReturnStrings$entity$actorderreturn$fields$en extends TradeReturnStrings$entity$actorderreturn$fields$ja {
	_TradeReturnStrings$entity$actorderreturn$fields$en._(TradeReturnStringsEn root) : this._root = root, super.internal(root);

	final TradeReturnStringsEn _root; // ignore: unused_field

	// Translations
	@override String get f_target => 'Target';
	@override String get f_item => 'Item';
	@override String get f_return_kind => 'Return kind';
	@override String get f_quantity => 'Quantity';
	@override String get f_replacement => 'With replacement';
	@override String get f_reason => 'Reason';
}

// Path: entity.actpurreturn.fields
class _TradeReturnStrings$entity$actpurreturn$fields$en extends TradeReturnStrings$entity$actpurreturn$fields$ja {
	_TradeReturnStrings$entity$actpurreturn$fields$en._(TradeReturnStringsEn root) : this._root = root, super.internal(root);

	final TradeReturnStringsEn _root; // ignore: unused_field

	// Translations
	@override String get f_target => 'Target';
	@override String get f_item => 'Item';
	@override String get f_return_kind => 'Return kind';
	@override String get f_lot => 'Lot to issue';
	@override String get f_quantity => 'Quantity';
	@override String get f_replacement => 'With replacement';
	@override String get f_reason => 'Reason';
}

// Path: entity.returnkindreceive.fields
class _TradeReturnStrings$entity$returnkindreceive$fields$en extends TradeReturnStrings$entity$returnkindreceive$fields$ja {
	_TradeReturnStrings$entity$returnkindreceive$fields$en._(TradeReturnStringsEn root) : this._root = root, super.internal(root);

	final TradeReturnStringsEn _root; // ignore: unused_field

	// Translations
	@override String get f_code => 'Code';
	@override String get f_name => 'Name';
}

// Path: entity.returnkindsend.fields
class _TradeReturnStrings$entity$returnkindsend$fields$en extends TradeReturnStrings$entity$returnkindsend$fields$ja {
	_TradeReturnStrings$entity$returnkindsend$fields$en._(TradeReturnStringsEn root) : this._root = root, super.internal(root);

	final TradeReturnStringsEn _root; // ignore: unused_field

	// Translations
	@override String get f_code => 'Code';
	@override String get f_name => 'Name';
}

/// The flat map containing all translations for locale <en>.
/// Only for edge cases! For simple maps, use the map function of this library.
///
/// The Dart AOT compiler has issues with very large switch statements,
/// so the map is split into smaller functions (512 entries each).
extension on TradeReturnStringsEn {
	dynamic _flatMapFunction(String path) {
		return switch (path) {
			'menu.group' => 'Returns',
			'entity.returnhistory.title' => 'Return history',
			'entity.returnhistory.fields.f_return_at' => 'Returned on',
			'entity.returnhistory.fields.f_code' => 'Code',
			'entity.returnhistory.fields.f_receive' => 'From customer',
			'entity.returnhistory.fields.f_return_kind' => 'Return kind',
			'entity.returnhistory.fields.f_stakeholder' => 'Counterpart',
			'entity.returnhistory.fields.f_item' => 'Item',
			'entity.returnhistory.fields.f_quantity' => 'Quantity',
			'entity.returnhistory.fields.f_replacement' => 'Replacement',
			'entity.returnhistory.fields.f_reason' => 'Reason',
			'entity.actorderreturn.title' => 'Return of order line (from customer)',
			'entity.actorderreturn.fields.f_target' => 'Target',
			'entity.actorderreturn.fields.f_item' => 'Item',
			'entity.actorderreturn.fields.f_return_kind' => 'Return kind',
			'entity.actorderreturn.fields.f_quantity' => 'Quantity',
			'entity.actorderreturn.fields.f_replacement' => 'With replacement',
			'entity.actorderreturn.fields.f_reason' => 'Reason',
			'entity.actpurreturn.title' => 'Return of purchase line (to supplier)',
			'entity.actpurreturn.fields.f_target' => 'Target',
			'entity.actpurreturn.fields.f_item' => 'Item',
			'entity.actpurreturn.fields.f_return_kind' => 'Return kind',
			'entity.actpurreturn.fields.f_lot' => 'Lot to issue',
			'entity.actpurreturn.fields.f_quantity' => 'Quantity',
			'entity.actpurreturn.fields.f_replacement' => 'With replacement',
			'entity.actpurreturn.fields.f_reason' => 'Reason',
			'entity.returnkindreceive.title' => 'Return kind (from customer)',
			'entity.returnkindreceive.fields.f_code' => 'Code',
			'entity.returnkindreceive.fields.f_name' => 'Name',
			'entity.returnkindsend.title' => 'Return kind (to supplier)',
			'entity.returnkindsend.fields.f_code' => 'Code',
			'entity.returnkindsend.fields.f_name' => 'Name',
			_ => null,
		};
	}
}

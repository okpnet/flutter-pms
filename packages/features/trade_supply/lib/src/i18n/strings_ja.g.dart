///
/// Generated file. Do not edit.
///
// coverage:ignore-file
// ignore_for_file: type=lint, unused_import
// dart format off

part of 'strings.g.dart';

// Path: <root>
typedef TradeSupplyStringsJa = TradeSupplyStrings; // ignore: unused_element
class TradeSupplyStrings with BaseTranslations<TradeSupplyLocale, TradeSupplyStrings> {
	/// You can call this constructor and build your own translation instance of this locale.
	/// Constructing via the enum [TradeSupplyLocale.build] is preferred.
	TradeSupplyStrings({Map<String, Node>? overrides, PluralResolver? cardinalResolver, PluralResolver? ordinalResolver, TranslationMetadata<TradeSupplyLocale, TradeSupplyStrings>? meta})
		: assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
		  _meta = meta ?? TranslationMetadata(
		    locale: TradeSupplyLocale.ja,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  ) {
		_meta.setFlatMapFunction(_flatMapFunction);
	}

	/// Metadata for the translations of <ja>.
	final TranslationMetadata<TradeSupplyLocale, TradeSupplyStrings> _meta;
	@override TranslationMetadata<TradeSupplyLocale, TradeSupplyStrings> get $meta => _meta;

	/// Access flat map
	dynamic operator[](String key) => _meta.getTranslation(key);

	late final TradeSupplyStrings _root = this; // ignore: unused_field

	TradeSupplyStrings $copyWith({TranslationMetadata<TradeSupplyLocale, TradeSupplyStrings>? meta}) => TradeSupplyStrings(meta: meta ?? this.$meta);

	// Translations
	late final TradeSupplyStrings$entity$ja entity = TradeSupplyStrings$entity$ja.internal(_root);
}

// Path: entity
class TradeSupplyStrings$entity$ja {
	TradeSupplyStrings$entity$ja.internal(this._root);

	final TradeSupplyStrings _root; // ignore: unused_field

	// Translations
	late final TradeSupplyStrings$entity$actordersupply$ja actordersupply = TradeSupplyStrings$entity$actordersupply$ja.internal(_root);
	late final TradeSupplyStrings$entity$actpursupply$ja actpursupply = TradeSupplyStrings$entity$actpursupply$ja.internal(_root);
	late final TradeSupplyStrings$entity$supplylot$ja supplylot = TradeSupplyStrings$entity$supplylot$ja.internal(_root);
}

// Path: entity.actordersupply
class TradeSupplyStrings$entity$actordersupply$ja {
	TradeSupplyStrings$entity$actordersupply$ja.internal(this._root);

	final TradeSupplyStrings _root; // ignore: unused_field

	// Translations

	/// ja: '受注明細の支給予定(顧客から)'
	String get title => '受注明細の支給予定(顧客から)';

	late final TradeSupplyStrings$entity$actordersupply$fields$ja fields = TradeSupplyStrings$entity$actordersupply$fields$ja.internal(_root);
}

// Path: entity.actpursupply
class TradeSupplyStrings$entity$actpursupply$ja {
	TradeSupplyStrings$entity$actpursupply$ja.internal(this._root);

	final TradeSupplyStrings _root; // ignore: unused_field

	// Translations

	/// ja: '発注明細の支給(発注先へ)'
	String get title => '発注明細の支給(発注先へ)';

	late final TradeSupplyStrings$entity$actpursupply$fields$ja fields = TradeSupplyStrings$entity$actpursupply$fields$ja.internal(_root);
}

// Path: entity.supplylot
class TradeSupplyStrings$entity$supplylot$ja {
	TradeSupplyStrings$entity$supplylot$ja.internal(this._root);

	final TradeSupplyStrings _root; // ignore: unused_field

	// Translations

	/// ja: '支給で選ぶロット'
	String get title => '支給で選ぶロット';

	late final TradeSupplyStrings$entity$supplylot$fields$ja fields = TradeSupplyStrings$entity$supplylot$fields$ja.internal(_root);
}

// Path: entity.actordersupply.fields
class TradeSupplyStrings$entity$actordersupply$fields$ja {
	TradeSupplyStrings$entity$actordersupply$fields$ja.internal(this._root);

	final TradeSupplyStrings _root; // ignore: unused_field

	// Translations

	/// ja: '対象'
	String get f_target => '対象';

	/// ja: '品目'
	String get f_item => '品目';

	/// ja: '場面'
	String get f_scene => '場面';

	/// ja: 'ロット'
	String get f_lot => 'ロット';

	/// ja: '起因の異常'
	String get f_complaint => '起因の異常';

	/// ja: '数量'
	String get f_quantity => '数量';

	/// ja: '単価'
	String get f_unit_price => '単価';

	/// ja: '予定日'
	String get f_scheduled_at => '予定日';

	/// ja: '理由'
	String get f_reason => '理由';
}

// Path: entity.actpursupply.fields
class TradeSupplyStrings$entity$actpursupply$fields$ja {
	TradeSupplyStrings$entity$actpursupply$fields$ja.internal(this._root);

	final TradeSupplyStrings _root; // ignore: unused_field

	// Translations

	/// ja: '対象'
	String get f_target => '対象';

	/// ja: '品目'
	String get f_item => '品目';

	/// ja: '場面'
	String get f_scene => '場面';

	/// ja: 'ロット'
	String get f_lot => 'ロット';

	/// ja: '起因の異常'
	String get f_complaint => '起因の異常';

	/// ja: '数量'
	String get f_quantity => '数量';

	/// ja: '単価'
	String get f_unit_price => '単価';

	/// ja: '予定日'
	String get f_scheduled_at => '予定日';

	/// ja: '理由'
	String get f_reason => '理由';
}

// Path: entity.supplylot.fields
class TradeSupplyStrings$entity$supplylot$fields$ja {
	TradeSupplyStrings$entity$supplylot$fields$ja.internal(this._root);

	final TradeSupplyStrings _root; // ignore: unused_field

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
extension on TradeSupplyStrings {
	dynamic _flatMapFunction(String path) {
		return switch (path) {
			'entity.actordersupply.title' => '受注明細の支給予定(顧客から)',
			'entity.actordersupply.fields.f_target' => '対象',
			'entity.actordersupply.fields.f_item' => '品目',
			'entity.actordersupply.fields.f_scene' => '場面',
			'entity.actordersupply.fields.f_lot' => 'ロット',
			'entity.actordersupply.fields.f_complaint' => '起因の異常',
			'entity.actordersupply.fields.f_quantity' => '数量',
			'entity.actordersupply.fields.f_unit_price' => '単価',
			'entity.actordersupply.fields.f_scheduled_at' => '予定日',
			'entity.actordersupply.fields.f_reason' => '理由',
			'entity.actpursupply.title' => '発注明細の支給(発注先へ)',
			'entity.actpursupply.fields.f_target' => '対象',
			'entity.actpursupply.fields.f_item' => '品目',
			'entity.actpursupply.fields.f_scene' => '場面',
			'entity.actpursupply.fields.f_lot' => 'ロット',
			'entity.actpursupply.fields.f_complaint' => '起因の異常',
			'entity.actpursupply.fields.f_quantity' => '数量',
			'entity.actpursupply.fields.f_unit_price' => '単価',
			'entity.actpursupply.fields.f_scheduled_at' => '予定日',
			'entity.actpursupply.fields.f_reason' => '理由',
			'entity.supplylot.title' => '支給で選ぶロット',
			'entity.supplylot.fields.f_symbol' => 'シンボル',
			'entity.supplylot.fields.f_item' => '品目',
			'entity.supplylot.fields.f_quantity' => '数量',
			'entity.supplylot.fields.f_held' => '仮止め中',
			'entity.supplylot.fields.f_external_owned' => '社外の所有物',
			'entity.supplylot.fields.f_transferred' => '譲渡で自社の物',
			_ => null,
		};
	}
}

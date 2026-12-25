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
	late final TradeSupplyStrings$menu$ja menu = TradeSupplyStrings$menu$ja.internal(_root);
	late final TradeSupplyStrings$entity$ja entity = TradeSupplyStrings$entity$ja.internal(_root);
}

// Path: menu
class TradeSupplyStrings$menu$ja {
	TradeSupplyStrings$menu$ja.internal(this._root);

	final TradeSupplyStrings _root; // ignore: unused_field

	// Translations

	/// ja: '支給'
	String get group => '支給';
}

// Path: entity
class TradeSupplyStrings$entity$ja {
	TradeSupplyStrings$entity$ja.internal(this._root);

	final TradeSupplyStrings _root; // ignore: unused_field

	// Translations
	late final TradeSupplyStrings$entity$supplyhistory$ja supplyhistory = TradeSupplyStrings$entity$supplyhistory$ja.internal(_root);
	late final TradeSupplyStrings$entity$actordersupply$ja actordersupply = TradeSupplyStrings$entity$actordersupply$ja.internal(_root);
	late final TradeSupplyStrings$entity$actpursupply$ja actpursupply = TradeSupplyStrings$entity$actpursupply$ja.internal(_root);
	late final TradeSupplyStrings$entity$actordersupplyreceive$ja actordersupplyreceive = TradeSupplyStrings$entity$actordersupplyreceive$ja.internal(_root);
	late final TradeSupplyStrings$entity$actordersupplyhold$ja actordersupplyhold = TradeSupplyStrings$entity$actordersupplyhold$ja.internal(_root);
	late final TradeSupplyStrings$entity$actordersupplyinspect$ja actordersupplyinspect = TradeSupplyStrings$entity$actordersupplyinspect$ja.internal(_root);
	late final TradeSupplyStrings$entity$supplyinspectable$ja supplyinspectable = TradeSupplyStrings$entity$supplyinspectable$ja.internal(_root);
	late final TradeSupplyStrings$entity$supplyreceivable$ja supplyreceivable = TradeSupplyStrings$entity$supplyreceivable$ja.internal(_root);
}

// Path: entity.supplyhistory
class TradeSupplyStrings$entity$supplyhistory$ja {
	TradeSupplyStrings$entity$supplyhistory$ja.internal(this._root);

	final TradeSupplyStrings _root; // ignore: unused_field

	// Translations

	/// ja: '支給の履歴'
	String get title => '支給の履歴';

	late final TradeSupplyStrings$entity$supplyhistory$fields$ja fields = TradeSupplyStrings$entity$supplyhistory$fields$ja.internal(_root);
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

// Path: entity.actordersupplyreceive
class TradeSupplyStrings$entity$actordersupplyreceive$ja {
	TradeSupplyStrings$entity$actordersupplyreceive$ja.internal(this._root);

	final TradeSupplyStrings _root; // ignore: unused_field

	// Translations

	/// ja: '支給の受入・検品(顧客から)'
	String get title => '支給の受入・検品(顧客から)';

	late final TradeSupplyStrings$entity$actordersupplyreceive$fields$ja fields = TradeSupplyStrings$entity$actordersupplyreceive$fields$ja.internal(_root);
}

// Path: entity.actordersupplyhold
class TradeSupplyStrings$entity$actordersupplyhold$ja {
	TradeSupplyStrings$entity$actordersupplyhold$ja.internal(this._root);

	final TradeSupplyStrings _root; // ignore: unused_field

	// Translations

	/// ja: '支給の受入(顧客から。検品の前)'
	String get title => '支給の受入(顧客から。検品の前)';

	late final TradeSupplyStrings$entity$actordersupplyhold$fields$ja fields = TradeSupplyStrings$entity$actordersupplyhold$fields$ja.internal(_root);
}

// Path: entity.actordersupplyinspect
class TradeSupplyStrings$entity$actordersupplyinspect$ja {
	TradeSupplyStrings$entity$actordersupplyinspect$ja.internal(this._root);

	final TradeSupplyStrings _root; // ignore: unused_field

	// Translations

	/// ja: '支給の検品(顧客から)'
	String get title => '支給の検品(顧客から)';

	late final TradeSupplyStrings$entity$actordersupplyinspect$fields$ja fields = TradeSupplyStrings$entity$actordersupplyinspect$fields$ja.internal(_root);
}

// Path: entity.supplyinspectable
class TradeSupplyStrings$entity$supplyinspectable$ja {
	TradeSupplyStrings$entity$supplyinspectable$ja.internal(this._root);

	final TradeSupplyStrings _root; // ignore: unused_field

	// Translations

	/// ja: '検品待ちのロット'
	String get title => '検品待ちのロット';

	late final TradeSupplyStrings$entity$supplyinspectable$fields$ja fields = TradeSupplyStrings$entity$supplyinspectable$fields$ja.internal(_root);
}

// Path: entity.supplyreceivable
class TradeSupplyStrings$entity$supplyreceivable$ja {
	TradeSupplyStrings$entity$supplyreceivable$ja.internal(this._root);

	final TradeSupplyStrings _root; // ignore: unused_field

	// Translations

	/// ja: '受け入れる支給明細'
	String get title => '受け入れる支給明細';

	late final TradeSupplyStrings$entity$supplyreceivable$fields$ja fields = TradeSupplyStrings$entity$supplyreceivable$fields$ja.internal(_root);
}

// Path: entity.supplyhistory.fields
class TradeSupplyStrings$entity$supplyhistory$fields$ja {
	TradeSupplyStrings$entity$supplyhistory$fields$ja.internal(this._root);

	final TradeSupplyStrings _root; // ignore: unused_field

	// Translations

	/// ja: '予定日'
	String get f_scheduled_at => '予定日';

	/// ja: 'シンボル'
	String get f_symbol => 'シンボル';

	/// ja: '相手先'
	String get f_stakeholder => '相手先';

	/// ja: '品目'
	String get f_item => '品目';

	/// ja: '受け取り'
	String get f_receive => '受け取り';

	/// ja: '相手先の所有'
	String get f_counterpart_owns => '相手先の所有';

	/// ja: '自社の所有'
	String get f_company_owns => '自社の所有';

	/// ja: '予定数量'
	String get f_quantity => '予定数量';

	/// ja: 'つないだ数量'
	String get f_linked_lot_quantity => 'つないだ数量';

	/// ja: '未受入・未払出'
	String get f_remaining_quantity => '未受入・未払出';

	/// ja: '今の数量'
	String get f_current_quantity => '今の数量';

	/// ja: '有償'
	String get f_paid_supply => '有償';

	/// ja: '切り替え'
	String get f_paid_by_switch => '切り替え';

	/// ja: '単価'
	String get f_unit_price => '単価';

	/// ja: '請求額'
	String get f_paid_amount => '請求額';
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

	/// ja: '充てる資材計画'
	String get f_resource_plan => '充てる資材計画';

	/// ja: '渡すコンテナ'
	String get f_container => '渡すコンテナ';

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

	/// ja: '充てる資材計画'
	String get f_resource_plan => '充てる資材計画';

	/// ja: '渡すコンテナ'
	String get f_container => '渡すコンテナ';

	/// ja: '数量'
	String get f_quantity => '数量';

	/// ja: '単価'
	String get f_unit_price => '単価';

	/// ja: '予定日'
	String get f_scheduled_at => '予定日';

	/// ja: '理由'
	String get f_reason => '理由';
}

// Path: entity.actordersupplyreceive.fields
class TradeSupplyStrings$entity$actordersupplyreceive$fields$ja {
	TradeSupplyStrings$entity$actordersupplyreceive$fields$ja.internal(this._root);

	final TradeSupplyStrings _root; // ignore: unused_field

	// Translations

	/// ja: '対象'
	String get f_target => '対象';

	/// ja: '品目'
	String get f_item => '品目';

	/// ja: '支給明細'
	String get f_supply_detail => '支給明細';

	/// ja: '合格の数量'
	String get f_pass_quantity => '合格の数量';

	/// ja: '合格の入庫先のコンテナ'
	String get f_container => '合格の入庫先のコンテナ';

	/// ja: '不合格の数量'
	String get f_fail_quantity => '不合格の数量';

	/// ja: '不合格の入庫先のコンテナ(仮止め)'
	String get f_fail_container => '不合格の入庫先のコンテナ(仮止め)';

	/// ja: '不合格の理由'
	String get f_reason => '不合格の理由';
}

// Path: entity.actordersupplyhold.fields
class TradeSupplyStrings$entity$actordersupplyhold$fields$ja {
	TradeSupplyStrings$entity$actordersupplyhold$fields$ja.internal(this._root);

	final TradeSupplyStrings _root; // ignore: unused_field

	// Translations

	/// ja: '対象'
	String get f_target => '対象';

	/// ja: '品目'
	String get f_item => '品目';

	/// ja: '支給明細'
	String get f_supply_detail => '支給明細';

	/// ja: '受け入れる数量'
	String get f_quantity => '受け入れる数量';

	/// ja: '入庫先のコンテナ(仮止め)'
	String get f_container => '入庫先のコンテナ(仮止め)';

	/// ja: '備考'
	String get f_remarks => '備考';
}

// Path: entity.actordersupplyinspect.fields
class TradeSupplyStrings$entity$actordersupplyinspect$fields$ja {
	TradeSupplyStrings$entity$actordersupplyinspect$fields$ja.internal(this._root);

	final TradeSupplyStrings _root; // ignore: unused_field

	// Translations

	/// ja: '対象'
	String get f_target => '対象';

	/// ja: '品目'
	String get f_item => '品目';

	/// ja: '検品するロット'
	String get f_lot => '検品するロット';

	/// ja: '合格の数量'
	String get f_pass_quantity => '合格の数量';

	/// ja: '不合格の理由'
	String get f_reason => '不合格の理由';
}

// Path: entity.supplyinspectable.fields
class TradeSupplyStrings$entity$supplyinspectable$fields$ja {
	TradeSupplyStrings$entity$supplyinspectable$fields$ja.internal(this._root);

	final TradeSupplyStrings _root; // ignore: unused_field

	// Translations

	/// ja: 'シンボル'
	String get f_symbol => 'シンボル';

	/// ja: '品目'
	String get f_item => '品目';

	/// ja: '数量'
	String get f_quantity => '数量';

	/// ja: '受注明細'
	String get f_order_detail => '受注明細';
}

// Path: entity.supplyreceivable.fields
class TradeSupplyStrings$entity$supplyreceivable$fields$ja {
	TradeSupplyStrings$entity$supplyreceivable$fields$ja.internal(this._root);

	final TradeSupplyStrings _root; // ignore: unused_field

	// Translations

	/// ja: 'シンボル'
	String get f_symbol => 'シンボル';

	/// ja: '品目'
	String get f_item => '品目';

	/// ja: '受注明細'
	String get f_order_detail => '受注明細';

	/// ja: '予定日'
	String get f_scheduled_at => '予定日';

	/// ja: '支給の数量'
	String get f_quantity => '支給の数量';

	/// ja: 'つないだ数量'
	String get f_linked_lot_quantity => 'つないだ数量';

	/// ja: '未受入'
	String get f_remaining_quantity => '未受入';
}

/// The flat map containing all translations for locale <ja>.
/// Only for edge cases! For simple maps, use the map function of this library.
///
/// The Dart AOT compiler has issues with very large switch statements,
/// so the map is split into smaller functions (512 entries each).
extension on TradeSupplyStrings {
	dynamic _flatMapFunction(String path) {
		return switch (path) {
			'menu.group' => '支給',
			'entity.supplyhistory.title' => '支給の履歴',
			'entity.supplyhistory.fields.f_scheduled_at' => '予定日',
			'entity.supplyhistory.fields.f_symbol' => 'シンボル',
			'entity.supplyhistory.fields.f_stakeholder' => '相手先',
			'entity.supplyhistory.fields.f_item' => '品目',
			'entity.supplyhistory.fields.f_receive' => '受け取り',
			'entity.supplyhistory.fields.f_counterpart_owns' => '相手先の所有',
			'entity.supplyhistory.fields.f_company_owns' => '自社の所有',
			'entity.supplyhistory.fields.f_quantity' => '予定数量',
			'entity.supplyhistory.fields.f_linked_lot_quantity' => 'つないだ数量',
			'entity.supplyhistory.fields.f_remaining_quantity' => '未受入・未払出',
			'entity.supplyhistory.fields.f_current_quantity' => '今の数量',
			'entity.supplyhistory.fields.f_paid_supply' => '有償',
			'entity.supplyhistory.fields.f_paid_by_switch' => '切り替え',
			'entity.supplyhistory.fields.f_unit_price' => '単価',
			'entity.supplyhistory.fields.f_paid_amount' => '請求額',
			'entity.actordersupply.title' => '受注明細の支給予定(顧客から)',
			'entity.actordersupply.fields.f_target' => '対象',
			'entity.actordersupply.fields.f_item' => '品目',
			'entity.actordersupply.fields.f_scene' => '場面',
			'entity.actordersupply.fields.f_lot' => 'ロット',
			'entity.actordersupply.fields.f_complaint' => '起因の異常',
			'entity.actordersupply.fields.f_resource_plan' => '充てる資材計画',
			'entity.actordersupply.fields.f_container' => '渡すコンテナ',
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
			'entity.actpursupply.fields.f_resource_plan' => '充てる資材計画',
			'entity.actpursupply.fields.f_container' => '渡すコンテナ',
			'entity.actpursupply.fields.f_quantity' => '数量',
			'entity.actpursupply.fields.f_unit_price' => '単価',
			'entity.actpursupply.fields.f_scheduled_at' => '予定日',
			'entity.actpursupply.fields.f_reason' => '理由',
			'entity.actordersupplyreceive.title' => '支給の受入・検品(顧客から)',
			'entity.actordersupplyreceive.fields.f_target' => '対象',
			'entity.actordersupplyreceive.fields.f_item' => '品目',
			'entity.actordersupplyreceive.fields.f_supply_detail' => '支給明細',
			'entity.actordersupplyreceive.fields.f_pass_quantity' => '合格の数量',
			'entity.actordersupplyreceive.fields.f_container' => '合格の入庫先のコンテナ',
			'entity.actordersupplyreceive.fields.f_fail_quantity' => '不合格の数量',
			'entity.actordersupplyreceive.fields.f_fail_container' => '不合格の入庫先のコンテナ(仮止め)',
			'entity.actordersupplyreceive.fields.f_reason' => '不合格の理由',
			'entity.actordersupplyhold.title' => '支給の受入(顧客から。検品の前)',
			'entity.actordersupplyhold.fields.f_target' => '対象',
			'entity.actordersupplyhold.fields.f_item' => '品目',
			'entity.actordersupplyhold.fields.f_supply_detail' => '支給明細',
			'entity.actordersupplyhold.fields.f_quantity' => '受け入れる数量',
			'entity.actordersupplyhold.fields.f_container' => '入庫先のコンテナ(仮止め)',
			'entity.actordersupplyhold.fields.f_remarks' => '備考',
			'entity.actordersupplyinspect.title' => '支給の検品(顧客から)',
			'entity.actordersupplyinspect.fields.f_target' => '対象',
			'entity.actordersupplyinspect.fields.f_item' => '品目',
			'entity.actordersupplyinspect.fields.f_lot' => '検品するロット',
			'entity.actordersupplyinspect.fields.f_pass_quantity' => '合格の数量',
			'entity.actordersupplyinspect.fields.f_reason' => '不合格の理由',
			'entity.supplyinspectable.title' => '検品待ちのロット',
			'entity.supplyinspectable.fields.f_symbol' => 'シンボル',
			'entity.supplyinspectable.fields.f_item' => '品目',
			'entity.supplyinspectable.fields.f_quantity' => '数量',
			'entity.supplyinspectable.fields.f_order_detail' => '受注明細',
			'entity.supplyreceivable.title' => '受け入れる支給明細',
			'entity.supplyreceivable.fields.f_symbol' => 'シンボル',
			'entity.supplyreceivable.fields.f_item' => '品目',
			'entity.supplyreceivable.fields.f_order_detail' => '受注明細',
			'entity.supplyreceivable.fields.f_scheduled_at' => '予定日',
			'entity.supplyreceivable.fields.f_quantity' => '支給の数量',
			'entity.supplyreceivable.fields.f_linked_lot_quantity' => 'つないだ数量',
			'entity.supplyreceivable.fields.f_remaining_quantity' => '未受入',
			_ => null,
		};
	}
}

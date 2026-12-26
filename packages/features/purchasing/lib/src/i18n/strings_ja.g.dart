///
/// Generated file. Do not edit.
///
// coverage:ignore-file
// ignore_for_file: type=lint, unused_import
// dart format off

part of 'strings.g.dart';

// Path: <root>
typedef PurchasingStringsJa = PurchasingStrings; // ignore: unused_element
class PurchasingStrings with BaseTranslations<PurchasingLocale, PurchasingStrings> {
	/// You can call this constructor and build your own translation instance of this locale.
	/// Constructing via the enum [PurchasingLocale.build] is preferred.
	PurchasingStrings({Map<String, Node>? overrides, PluralResolver? cardinalResolver, PluralResolver? ordinalResolver, TranslationMetadata<PurchasingLocale, PurchasingStrings>? meta})
		: assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
		  _meta = meta ?? TranslationMetadata(
		    locale: PurchasingLocale.ja,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  ) {
		_meta.setFlatMapFunction(_flatMapFunction);
	}

	/// Metadata for the translations of <ja>.
	final TranslationMetadata<PurchasingLocale, PurchasingStrings> _meta;
	@override TranslationMetadata<PurchasingLocale, PurchasingStrings> get $meta => _meta;

	/// Access flat map
	dynamic operator[](String key) => _meta.getTranslation(key);

	late final PurchasingStrings _root = this; // ignore: unused_field

	PurchasingStrings $copyWith({TranslationMetadata<PurchasingLocale, PurchasingStrings>? meta}) => PurchasingStrings(meta: meta ?? this.$meta);

	// Translations
	late final PurchasingStrings$complaintAction$ja complaintAction = PurchasingStrings$complaintAction$ja.internal(_root);
	late final PurchasingStrings$skipWarning$ja skipWarning = PurchasingStrings$skipWarning$ja.internal(_root);
	late final PurchasingStrings$menu$ja menu = PurchasingStrings$menu$ja.internal(_root);
	late final PurchasingStrings$entity$ja entity = PurchasingStrings$entity$ja.internal(_root);
}

// Path: complaintAction
class PurchasingStrings$complaintAction$ja {
	PurchasingStrings$complaintAction$ja.internal(this._root);

	final PurchasingStrings _root; // ignore: unused_field

	// Translations

	/// ja: '異常を登録'
	String get purchaseRec => '異常を登録';
}

// Path: skipWarning
class PurchasingStrings$skipWarning$ja {
	PurchasingStrings$skipWarning$ja.internal(this._root);

	final PurchasingStrings _root; // ignore: unused_field

	// Translations

	/// ja: '⚠スキップしている工程(前の工程に実績なし)'
	String get purchaserec => '⚠スキップしている工程(前の工程に実績なし)';
}

// Path: menu
class PurchasingStrings$menu$ja {
	PurchasingStrings$menu$ja.internal(this._root);

	final PurchasingStrings _root; // ignore: unused_field

	// Translations

	/// ja: '購買'
	String get group => '購買';
}

// Path: entity
class PurchasingStrings$entity$ja {
	PurchasingStrings$entity$ja.internal(this._root);

	final PurchasingStrings _root; // ignore: unused_field

	// Translations
	late final PurchasingStrings$entity$unrec$ja unrec = PurchasingStrings$entity$unrec$ja.internal(_root);
	late final PurchasingStrings$entity$unrecdetail$ja unrecdetail = PurchasingStrings$entity$unrecdetail$ja.internal(_root);
	late final PurchasingStrings$entity$purchase$ja purchase = PurchasingStrings$entity$purchase$ja.internal(_root);
	late final PurchasingStrings$entity$purdetail$ja purdetail = PurchasingStrings$entity$purdetail$ja.internal(_root);
	late final PurchasingStrings$entity$purchaserec$ja purchaserec = PurchasingStrings$entity$purchaserec$ja.internal(_root);
	late final PurchasingStrings$entity$purchaseline$ja purchaseline = PurchasingStrings$entity$purchaseline$ja.internal(_root);
	late final PurchasingStrings$entity$purchaseunreserved$ja purchaseunreserved = PurchasingStrings$entity$purchaseunreserved$ja.internal(_root);
	late final PurchasingStrings$entity$purcert$ja purcert = PurchasingStrings$entity$purcert$ja.internal(_root);
}

// Path: entity.unrec
class PurchasingStrings$entity$unrec$ja {
	PurchasingStrings$entity$unrec$ja.internal(this._root);

	final PurchasingStrings _root; // ignore: unused_field

	// Translations

	/// ja: '非計上'
	String get title => '非計上';

	late final PurchasingStrings$entity$unrec$fields$ja fields = PurchasingStrings$entity$unrec$fields$ja.internal(_root);
}

// Path: entity.unrecdetail
class PurchasingStrings$entity$unrecdetail$ja {
	PurchasingStrings$entity$unrecdetail$ja.internal(this._root);

	final PurchasingStrings _root; // ignore: unused_field

	// Translations

	/// ja: '非計上明細'
	String get title => '非計上明細';

	late final PurchasingStrings$entity$unrecdetail$fields$ja fields = PurchasingStrings$entity$unrecdetail$fields$ja.internal(_root);
}

// Path: entity.purchase
class PurchasingStrings$entity$purchase$ja {
	PurchasingStrings$entity$purchase$ja.internal(this._root);

	final PurchasingStrings _root; // ignore: unused_field

	// Translations

	/// ja: '発注'
	String get title => '発注';

	late final PurchasingStrings$entity$purchase$fields$ja fields = PurchasingStrings$entity$purchase$fields$ja.internal(_root);
}

// Path: entity.purdetail
class PurchasingStrings$entity$purdetail$ja {
	PurchasingStrings$entity$purdetail$ja.internal(this._root);

	final PurchasingStrings _root; // ignore: unused_field

	// Translations

	/// ja: '発注明細'
	String get title => '発注明細';

	late final PurchasingStrings$entity$purdetail$fields$ja fields = PurchasingStrings$entity$purdetail$fields$ja.internal(_root);
}

// Path: entity.purchaserec
class PurchasingStrings$entity$purchaserec$ja {
	PurchasingStrings$entity$purchaserec$ja.internal(this._root);

	final PurchasingStrings _root; // ignore: unused_field

	// Translations

	/// ja: '受入実績'
	String get title => '受入実績';

	late final PurchasingStrings$entity$purchaserec$fields$ja fields = PurchasingStrings$entity$purchaserec$fields$ja.internal(_root);
}

// Path: entity.purchaseline
class PurchasingStrings$entity$purchaseline$ja {
	PurchasingStrings$entity$purchaseline$ja.internal(this._root);

	final PurchasingStrings _root; // ignore: unused_field

	// Translations

	/// ja: '受入明細'
	String get title => '受入明細';

	late final PurchasingStrings$entity$purchaseline$fields$ja fields = PurchasingStrings$entity$purchaseline$fields$ja.internal(_root);
}

// Path: entity.purchaseunreserved
class PurchasingStrings$entity$purchaseunreserved$ja {
	PurchasingStrings$entity$purchaseunreserved$ja.internal(this._root);

	final PurchasingStrings _root; // ignore: unused_field

	// Translations

	/// ja: '未引当の発注明細'
	String get title => '未引当の発注明細';

	late final PurchasingStrings$entity$purchaseunreserved$fields$ja fields = PurchasingStrings$entity$purchaseunreserved$fields$ja.internal(_root);
}

// Path: entity.purcert
class PurchasingStrings$entity$purcert$ja {
	PurchasingStrings$entity$purcert$ja.internal(this._root);

	final PurchasingStrings _root; // ignore: unused_field

	// Translations

	/// ja: '発注品目成績書'
	String get title => '発注品目成績書';

	late final PurchasingStrings$entity$purcert$fields$ja fields = PurchasingStrings$entity$purcert$fields$ja.internal(_root);
}

// Path: entity.unrec.fields
class PurchasingStrings$entity$unrec$fields$ja {
	PurchasingStrings$entity$unrec$fields$ja.internal(this._root);

	final PurchasingStrings _root; // ignore: unused_field

	// Translations

	/// ja: '非計上番号'
	String get f_symbol => '非計上番号';

	/// ja: '決定日'
	String get f_decision_date => '決定日';

	/// ja: '納期'
	String get f_deadline => '納期';

	/// ja: '完了予定日'
	String get f_expected_completion_date => '完了予定日';

	/// ja: '出荷予定日'
	String get f_planned_shipping_date => '出荷予定日';

	/// ja: '備考'
	String get f_remarks => '備考';
}

// Path: entity.unrecdetail.fields
class PurchasingStrings$entity$unrecdetail$fields$ja {
	PurchasingStrings$entity$unrecdetail$fields$ja.internal(this._root);

	final PurchasingStrings _root; // ignore: unused_field

	// Translations

	/// ja: '数量'
	String get f_quantity => '数量';

	/// ja: '単価'
	String get f_unit_price => '単価';

	/// ja: '価格調整'
	String get f_price_adjustment => '価格調整';

	/// ja: '確定単価'
	String get f_fixed_price => '確定単価';

	/// ja: '資材支給区分'
	String get f_material_supply => '資材支給区分';

	/// ja: '有償支給区分'
	String get f_paid_supply => '有償支給区分';

	/// ja: '個別納期'
	String get f_deadline => '個別納期';

	/// ja: '品目'
	String get f_item_id => '品目';

	/// ja: '備考'
	String get f_remarks => '備考';
}

// Path: entity.purchase.fields
class PurchasingStrings$entity$purchase$fields$ja {
	PurchasingStrings$entity$purchase$fields$ja.internal(this._root);

	final PurchasingStrings _root; // ignore: unused_field

	// Translations

	/// ja: '発注番号'
	String get f_symbol => '発注番号';

	/// ja: '発注先'
	String get f_stakeholder_id => '発注先';

	/// ja: '登録日'
	String get f_register_at => '登録日';

	/// ja: '発注日'
	String get f_purchase_order_date => '発注日';

	/// ja: '発注期限'
	String get f_deadline => '発注期限';

	/// ja: '発注金額'
	String get f_purchase_amount => '発注金額';

	/// ja: '入荷金額'
	String get f_received_amount => '入荷金額';

	/// ja: '備考'
	String get f_remarks => '備考';
}

// Path: entity.purdetail.fields
class PurchasingStrings$entity$purdetail$fields$ja {
	PurchasingStrings$entity$purdetail$fields$ja.internal(this._root);

	final PurchasingStrings _root; // ignore: unused_field

	// Translations

	/// ja: '発注明細番号'
	String get f_symbol => '発注明細番号';

	/// ja: '資材計画'
	String get f_trans_resource_plan_id => '資材計画';

	/// ja: '在庫発注'
	String get f_restocking_purchase => '在庫発注';

	/// ja: '数量'
	String get f_quantity => '数量';

	/// ja: '単価'
	String get f_unit_price => '単価';

	/// ja: '価格調整'
	String get f_price_adjustment => '価格調整';

	/// ja: '確定単価'
	String get f_fixed_price => '確定単価';

	/// ja: '資材支給区分'
	String get f_material_supply => '資材支給区分';

	/// ja: '有償支給区分'
	String get f_paid_supply => '有償支給区分';

	/// ja: '納期'
	String get f_period => '納期';

	/// ja: '品目'
	String get f_item_id => '品目';

	/// ja: '備考'
	String get f_remarks => '備考';

	/// ja: 'キャンセル数量'
	String get f_cancel_quantity => 'キャンセル数量';

	/// ja: '停止'
	String get f_stop => '停止';

	/// ja: '受入済み'
	String get f_received_quantity => '受入済み';

	/// ja: '残'
	String get f_remaining_quantity => '残';

	/// ja: '発注残(停止中は0)'
	String get f_open_quantity => '発注残(停止中は0)';

	/// ja: '全部キャンセル済み'
	String get f_cancel_closed => '全部キャンセル済み';

	/// ja: '通貨記号'
	String get f_currency_symbol => '通貨記号';

	/// ja: '基準通貨の金額(目安)'
	String get f_amount_base => '基準通貨の金額(目安)';

	/// ja: 'レートが仮'
	String get f_rate_provisional => 'レートが仮';

	/// ja: '引当予約'
	String get f_reserve => '引当予約';

	/// ja: 'キャンセル'
	String get f_do_purchase_cancel => 'キャンセル';

	/// ja: '停止'
	String get f_do_purchase_stop => '停止';

	/// ja: '再開'
	String get f_do_purchase_resume => '再開';

	/// ja: '納期の変更'
	String get f_do_purchase_change => '納期の変更';
}

// Path: entity.purchaserec.fields
class PurchasingStrings$entity$purchaserec$fields$ja {
	PurchasingStrings$entity$purchaserec$fields$ja.internal(this._root);

	final PurchasingStrings _root; // ignore: unused_field

	// Translations

	/// ja: '発注番号'
	String get f_purchase_symbol => '発注番号';

	/// ja: '発注明細'
	String get f_trans_purchase_detail_id => '発注明細';

	/// ja: '受入日時'
	String get f_receive_at => '受入日時';

	/// ja: '数量'
	String get f_quantity => '数量';

	/// ja: '備考'
	String get f_remarks => '備考';
}

// Path: entity.purchaseline.fields
class PurchasingStrings$entity$purchaseline$fields$ja {
	PurchasingStrings$entity$purchaseline$fields$ja.internal(this._root);

	final PurchasingStrings _root; // ignore: unused_field

	// Translations

	/// ja: '棚ビジター'
	String get f_visiter_symbol => '棚ビジター';

	/// ja: '受入数量'
	String get f_quantity => '受入数量';

	/// ja: '備考'
	String get f_remarks => '備考';
}

// Path: entity.purchaseunreserved.fields
class PurchasingStrings$entity$purchaseunreserved$fields$ja {
	PurchasingStrings$entity$purchaseunreserved$fields$ja.internal(this._root);

	final PurchasingStrings _root; // ignore: unused_field

	// Translations

	/// ja: '発注明細番号'
	String get f_symbol => '発注明細番号';

	/// ja: '品目'
	String get f_mstr_item_id => '品目';

	/// ja: '発注数量'
	String get f_quantity => '発注数量';

	/// ja: '引当済み'
	String get f_reserved => '引当済み';

	/// ja: '未引当'
	String get f_unreserved => '未引当';
}

// Path: entity.purcert.fields
class PurchasingStrings$entity$purcert$fields$ja {
	PurchasingStrings$entity$purcert$fields$ja.internal(this._root);

	final PurchasingStrings _root; // ignore: unused_field

	// Translations

	/// ja: '成績書'
	String get f_trans_certificate_id => '成績書';

	/// ja: '備考'
	String get f_remarks => '備考';
}

/// The flat map containing all translations for locale <ja>.
/// Only for edge cases! For simple maps, use the map function of this library.
///
/// The Dart AOT compiler has issues with very large switch statements,
/// so the map is split into smaller functions (512 entries each).
extension on PurchasingStrings {
	dynamic _flatMapFunction(String path) {
		return switch (path) {
			'complaintAction.purchaseRec' => '異常を登録',
			'skipWarning.purchaserec' => '⚠スキップしている工程(前の工程に実績なし)',
			'menu.group' => '購買',
			'entity.unrec.title' => '非計上',
			'entity.unrec.fields.f_symbol' => '非計上番号',
			'entity.unrec.fields.f_decision_date' => '決定日',
			'entity.unrec.fields.f_deadline' => '納期',
			'entity.unrec.fields.f_expected_completion_date' => '完了予定日',
			'entity.unrec.fields.f_planned_shipping_date' => '出荷予定日',
			'entity.unrec.fields.f_remarks' => '備考',
			'entity.unrecdetail.title' => '非計上明細',
			'entity.unrecdetail.fields.f_quantity' => '数量',
			'entity.unrecdetail.fields.f_unit_price' => '単価',
			'entity.unrecdetail.fields.f_price_adjustment' => '価格調整',
			'entity.unrecdetail.fields.f_fixed_price' => '確定単価',
			'entity.unrecdetail.fields.f_material_supply' => '資材支給区分',
			'entity.unrecdetail.fields.f_paid_supply' => '有償支給区分',
			'entity.unrecdetail.fields.f_deadline' => '個別納期',
			'entity.unrecdetail.fields.f_item_id' => '品目',
			'entity.unrecdetail.fields.f_remarks' => '備考',
			'entity.purchase.title' => '発注',
			'entity.purchase.fields.f_symbol' => '発注番号',
			'entity.purchase.fields.f_stakeholder_id' => '発注先',
			'entity.purchase.fields.f_register_at' => '登録日',
			'entity.purchase.fields.f_purchase_order_date' => '発注日',
			'entity.purchase.fields.f_deadline' => '発注期限',
			'entity.purchase.fields.f_purchase_amount' => '発注金額',
			'entity.purchase.fields.f_received_amount' => '入荷金額',
			'entity.purchase.fields.f_remarks' => '備考',
			'entity.purdetail.title' => '発注明細',
			'entity.purdetail.fields.f_symbol' => '発注明細番号',
			'entity.purdetail.fields.f_trans_resource_plan_id' => '資材計画',
			'entity.purdetail.fields.f_restocking_purchase' => '在庫発注',
			'entity.purdetail.fields.f_quantity' => '数量',
			'entity.purdetail.fields.f_unit_price' => '単価',
			'entity.purdetail.fields.f_price_adjustment' => '価格調整',
			'entity.purdetail.fields.f_fixed_price' => '確定単価',
			'entity.purdetail.fields.f_material_supply' => '資材支給区分',
			'entity.purdetail.fields.f_paid_supply' => '有償支給区分',
			'entity.purdetail.fields.f_period' => '納期',
			'entity.purdetail.fields.f_item_id' => '品目',
			'entity.purdetail.fields.f_remarks' => '備考',
			'entity.purdetail.fields.f_cancel_quantity' => 'キャンセル数量',
			'entity.purdetail.fields.f_stop' => '停止',
			'entity.purdetail.fields.f_received_quantity' => '受入済み',
			'entity.purdetail.fields.f_remaining_quantity' => '残',
			'entity.purdetail.fields.f_open_quantity' => '発注残(停止中は0)',
			'entity.purdetail.fields.f_cancel_closed' => '全部キャンセル済み',
			'entity.purdetail.fields.f_currency_symbol' => '通貨記号',
			'entity.purdetail.fields.f_amount_base' => '基準通貨の金額(目安)',
			'entity.purdetail.fields.f_rate_provisional' => 'レートが仮',
			'entity.purdetail.fields.f_reserve' => '引当予約',
			'entity.purdetail.fields.f_do_purchase_cancel' => 'キャンセル',
			'entity.purdetail.fields.f_do_purchase_stop' => '停止',
			'entity.purdetail.fields.f_do_purchase_resume' => '再開',
			'entity.purdetail.fields.f_do_purchase_change' => '納期の変更',
			'entity.purchaserec.title' => '受入実績',
			'entity.purchaserec.fields.f_purchase_symbol' => '発注番号',
			'entity.purchaserec.fields.f_trans_purchase_detail_id' => '発注明細',
			'entity.purchaserec.fields.f_receive_at' => '受入日時',
			'entity.purchaserec.fields.f_quantity' => '数量',
			'entity.purchaserec.fields.f_remarks' => '備考',
			'entity.purchaseline.title' => '受入明細',
			'entity.purchaseline.fields.f_visiter_symbol' => '棚ビジター',
			'entity.purchaseline.fields.f_quantity' => '受入数量',
			'entity.purchaseline.fields.f_remarks' => '備考',
			'entity.purchaseunreserved.title' => '未引当の発注明細',
			'entity.purchaseunreserved.fields.f_symbol' => '発注明細番号',
			'entity.purchaseunreserved.fields.f_mstr_item_id' => '品目',
			'entity.purchaseunreserved.fields.f_quantity' => '発注数量',
			'entity.purchaseunreserved.fields.f_reserved' => '引当済み',
			'entity.purchaseunreserved.fields.f_unreserved' => '未引当',
			'entity.purcert.title' => '発注品目成績書',
			'entity.purcert.fields.f_trans_certificate_id' => '成績書',
			'entity.purcert.fields.f_remarks' => '備考',
			_ => null,
		};
	}
}

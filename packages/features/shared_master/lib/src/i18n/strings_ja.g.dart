///
/// Generated file. Do not edit.
///
// coverage:ignore-file
// ignore_for_file: type=lint, unused_import
// dart format off

part of 'strings.g.dart';

// Path: <root>
typedef SharedMasterStringsJa = SharedMasterStrings; // ignore: unused_element
class SharedMasterStrings with BaseTranslations<SharedMasterLocale, SharedMasterStrings> {
	/// You can call this constructor and build your own translation instance of this locale.
	/// Constructing via the enum [SharedMasterLocale.build] is preferred.
	SharedMasterStrings({Map<String, Node>? overrides, PluralResolver? cardinalResolver, PluralResolver? ordinalResolver, TranslationMetadata<SharedMasterLocale, SharedMasterStrings>? meta})
		: assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
		  _meta = meta ?? TranslationMetadata(
		    locale: SharedMasterLocale.ja,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  ) {
		_meta.setFlatMapFunction(_flatMapFunction);
	}

	/// Metadata for the translations of <ja>.
	final TranslationMetadata<SharedMasterLocale, SharedMasterStrings> _meta;
	@override TranslationMetadata<SharedMasterLocale, SharedMasterStrings> get $meta => _meta;

	/// Access flat map
	dynamic operator[](String key) => _meta.getTranslation(key);

	late final SharedMasterStrings _root = this; // ignore: unused_field

	SharedMasterStrings $copyWith({TranslationMetadata<SharedMasterLocale, SharedMasterStrings>? meta}) => SharedMasterStrings(meta: meta ?? this.$meta);

	// Translations
	late final SharedMasterStrings$complaintAction$ja complaintAction = SharedMasterStrings$complaintAction$ja.internal(_root);
	late final SharedMasterStrings$common$ja common = SharedMasterStrings$common$ja.internal(_root);
	late final SharedMasterStrings$menu$ja menu = SharedMasterStrings$menu$ja.internal(_root);
	late final SharedMasterStrings$stakeholder$ja stakeholder = SharedMasterStrings$stakeholder$ja.internal(_root);
	late final SharedMasterStrings$entity$ja entity = SharedMasterStrings$entity$ja.internal(_root);
}

// Path: complaintAction
class SharedMasterStrings$complaintAction$ja {
	SharedMasterStrings$complaintAction$ja.internal(this._root);

	final SharedMasterStrings _root; // ignore: unused_field

	// Translations

	/// ja: '苦情を登録'
	String get stakeholder => '苦情を登録';
}

// Path: common
class SharedMasterStrings$common$ja {
	SharedMasterStrings$common$ja.internal(this._root);

	final SharedMasterStrings _root; // ignore: unused_field

	// Translations

	/// ja: '保存'
	String get save => '保存';

	/// ja: '削除'
	String get delete => '削除';

	/// ja: 'キャンセル'
	String get cancel => 'キャンセル';
}

// Path: menu
class SharedMasterStrings$menu$ja {
	SharedMasterStrings$menu$ja.internal(this._root);

	final SharedMasterStrings _root; // ignore: unused_field

	// Translations

	/// ja: '営業'
	String get sales => '営業';

	/// ja: '購買'
	String get purchasing => '購買';
}

// Path: stakeholder
class SharedMasterStrings$stakeholder$ja {
	SharedMasterStrings$stakeholder$ja.internal(this._root);

	final SharedMasterStrings _root; // ignore: unused_field

	// Translations

	/// ja: '顧客台帳'
	String get customerLedger => '顧客台帳';

	/// ja: '外部供給者台帳'
	String get supplierLedger => '外部供給者台帳';

	/// ja: '提供項目'
	String get provisionLedger => '提供項目';

	/// ja: '顧客の選択'
	String get customerPick => '顧客の選択';

	/// ja: 'サプライヤーの選択'
	String get supplierPick => 'サプライヤーの選択';

	/// ja: '運送業者の選択'
	String get carrierPick => '運送業者の選択';
}

// Path: entity
class SharedMasterStrings$entity$ja {
	SharedMasterStrings$entity$ja.internal(this._root);

	final SharedMasterStrings _root; // ignore: unused_field

	// Translations
	late final SharedMasterStrings$entity$shipkind$ja shipkind = SharedMasterStrings$entity$shipkind$ja.internal(_root);
	late final SharedMasterStrings$entity$stakeholder$ja stakeholder = SharedMasterStrings$entity$stakeholder$ja.internal(_root);
	late final SharedMasterStrings$entity$contact$ja contact = SharedMasterStrings$entity$contact$ja.internal(_root);
	late final SharedMasterStrings$entity$stakeholderprovision$ja stakeholderprovision = SharedMasterStrings$entity$stakeholderprovision$ja.internal(_root);
}

// Path: entity.shipkind
class SharedMasterStrings$entity$shipkind$ja {
	SharedMasterStrings$entity$shipkind$ja.internal(this._root);

	final SharedMasterStrings _root; // ignore: unused_field

	// Translations

	/// ja: '配送区分台帳'
	String get title => '配送区分台帳';

	late final SharedMasterStrings$entity$shipkind$fields$ja fields = SharedMasterStrings$entity$shipkind$fields$ja.internal(_root);
}

// Path: entity.stakeholder
class SharedMasterStrings$entity$stakeholder$ja {
	SharedMasterStrings$entity$stakeholder$ja.internal(this._root);

	final SharedMasterStrings _root; // ignore: unused_field

	// Translations

	/// ja: '利害関係者'
	String get title => '利害関係者';

	late final SharedMasterStrings$entity$stakeholder$fields$ja fields = SharedMasterStrings$entity$stakeholder$fields$ja.internal(_root);
	late final SharedMasterStrings$entity$stakeholder$reverse$ja reverse = SharedMasterStrings$entity$stakeholder$reverse$ja.internal(_root);
}

// Path: entity.contact
class SharedMasterStrings$entity$contact$ja {
	SharedMasterStrings$entity$contact$ja.internal(this._root);

	final SharedMasterStrings _root; // ignore: unused_field

	// Translations

	/// ja: '担当者'
	String get title => '担当者';

	late final SharedMasterStrings$entity$contact$fields$ja fields = SharedMasterStrings$entity$contact$fields$ja.internal(_root);
}

// Path: entity.stakeholderprovision
class SharedMasterStrings$entity$stakeholderprovision$ja {
	SharedMasterStrings$entity$stakeholderprovision$ja.internal(this._root);

	final SharedMasterStrings _root; // ignore: unused_field

	// Translations

	/// ja: '利害関係者の提供項目'
	String get title => '利害関係者の提供項目';

	late final SharedMasterStrings$entity$stakeholderprovision$fields$ja fields = SharedMasterStrings$entity$stakeholderprovision$fields$ja.internal(_root);
}

// Path: entity.shipkind.fields
class SharedMasterStrings$entity$shipkind$fields$ja {
	SharedMasterStrings$entity$shipkind$fields$ja.internal(this._root);

	final SharedMasterStrings _root; // ignore: unused_field

	// Translations

	/// ja: '配送区分コード'
	String get f_code => '配送区分コード';

	/// ja: '配送区分名称'
	String get f_name => '配送区分名称';

	/// ja: '読み'
	String get f_pronunciation => '読み';

	/// ja: '略称'
	String get f_nickname => '略称';

	/// ja: '備考'
	String get f_remarks => '備考';
}

// Path: entity.stakeholder.fields
class SharedMasterStrings$entity$stakeholder$fields$ja {
	SharedMasterStrings$entity$stakeholder$fields$ja.internal(this._root);

	final SharedMasterStrings _root; // ignore: unused_field

	// Translations

	/// ja: '利害関係者コード'
	String get f_code => '利害関係者コード';

	/// ja: '管理コード'
	String get f_control_code => '管理コード';

	/// ja: '名称'
	String get f_name => '名称';

	/// ja: '読み'
	String get f_pronunciation => '読み';

	/// ja: '略称'
	String get f_nickname => '略称';

	/// ja: '顧客'
	String get f_is_customer => '顧客';

	/// ja: '外部供給者'
	String get f_is_supplier => '外部供給者';

	/// ja: '配送サービサー'
	String get f_is_logistics => '配送サービサー';

	/// ja: 'メール'
	String get f_mail => 'メール';

	/// ja: '住所'
	String get f_address => '住所';

	/// ja: '電話番号'
	String get f_phone => '電話番号';

	/// ja: '担当者'
	String get f_contact_names => '担当者';

	/// ja: '配送区分'
	String get f_mstr_shipping_kind_id => '配送区分';

	/// ja: '取引の通貨'
	String get f_mstr_currency_id => '取引の通貨';

	/// ja: '検収日'
	String get f_acceptance_day => '検収日';

	/// ja: '備考'
	String get f_remarks => '備考';
}

// Path: entity.stakeholder.reverse
class SharedMasterStrings$entity$stakeholder$reverse$ja {
	SharedMasterStrings$entity$stakeholder$reverse$ja.internal(this._root);

	final SharedMasterStrings _root; // ignore: unused_field

	// Translations

	/// ja: '品目仕入先'
	String get itemsupplier => '品目仕入先';

	/// ja: '監査'
	String get audit => '監査';
}

// Path: entity.contact.fields
class SharedMasterStrings$entity$contact$fields$ja {
	SharedMasterStrings$entity$contact$fields$ja.internal(this._root);

	final SharedMasterStrings _root; // ignore: unused_field

	// Translations

	/// ja: '氏名'
	String get f_name => '氏名';

	/// ja: '部署'
	String get f_dept => '部署';

	/// ja: '電話番号'
	String get f_tel => '電話番号';

	/// ja: 'メール'
	String get f_mail => 'メール';
}

// Path: entity.stakeholderprovision.fields
class SharedMasterStrings$entity$stakeholderprovision$fields$ja {
	SharedMasterStrings$entity$stakeholderprovision$fields$ja.internal(this._root);

	final SharedMasterStrings _root; // ignore: unused_field

	// Translations

	/// ja: '提供番号'
	String get f_symbol => '提供番号';

	/// ja: '提供項目'
	String get f_provision => '提供項目';

	/// ja: '利害関係者'
	String get f_stakeholder => '利害関係者';

	/// ja: '備考'
	String get f_remarks => '備考';
}

/// The flat map containing all translations for locale <ja>.
/// Only for edge cases! For simple maps, use the map function of this library.
///
/// The Dart AOT compiler has issues with very large switch statements,
/// so the map is split into smaller functions (512 entries each).
extension on SharedMasterStrings {
	dynamic _flatMapFunction(String path) {
		return switch (path) {
			'complaintAction.stakeholder' => '苦情を登録',
			'common.save' => '保存',
			'common.delete' => '削除',
			'common.cancel' => 'キャンセル',
			'menu.sales' => '営業',
			'menu.purchasing' => '購買',
			'stakeholder.customerLedger' => '顧客台帳',
			'stakeholder.supplierLedger' => '外部供給者台帳',
			'stakeholder.provisionLedger' => '提供項目',
			'stakeholder.customerPick' => '顧客の選択',
			'stakeholder.supplierPick' => 'サプライヤーの選択',
			'stakeholder.carrierPick' => '運送業者の選択',
			'entity.shipkind.title' => '配送区分台帳',
			'entity.shipkind.fields.f_code' => '配送区分コード',
			'entity.shipkind.fields.f_name' => '配送区分名称',
			'entity.shipkind.fields.f_pronunciation' => '読み',
			'entity.shipkind.fields.f_nickname' => '略称',
			'entity.shipkind.fields.f_remarks' => '備考',
			'entity.stakeholder.title' => '利害関係者',
			'entity.stakeholder.fields.f_code' => '利害関係者コード',
			'entity.stakeholder.fields.f_control_code' => '管理コード',
			'entity.stakeholder.fields.f_name' => '名称',
			'entity.stakeholder.fields.f_pronunciation' => '読み',
			'entity.stakeholder.fields.f_nickname' => '略称',
			'entity.stakeholder.fields.f_is_customer' => '顧客',
			'entity.stakeholder.fields.f_is_supplier' => '外部供給者',
			'entity.stakeholder.fields.f_is_logistics' => '配送サービサー',
			'entity.stakeholder.fields.f_mail' => 'メール',
			'entity.stakeholder.fields.f_address' => '住所',
			'entity.stakeholder.fields.f_phone' => '電話番号',
			'entity.stakeholder.fields.f_contact_names' => '担当者',
			'entity.stakeholder.fields.f_mstr_shipping_kind_id' => '配送区分',
			'entity.stakeholder.fields.f_mstr_currency_id' => '取引の通貨',
			'entity.stakeholder.fields.f_acceptance_day' => '検収日',
			'entity.stakeholder.fields.f_remarks' => '備考',
			'entity.stakeholder.reverse.itemsupplier' => '品目仕入先',
			'entity.stakeholder.reverse.audit' => '監査',
			'entity.contact.title' => '担当者',
			'entity.contact.fields.f_name' => '氏名',
			'entity.contact.fields.f_dept' => '部署',
			'entity.contact.fields.f_tel' => '電話番号',
			'entity.contact.fields.f_mail' => 'メール',
			'entity.stakeholderprovision.title' => '利害関係者の提供項目',
			'entity.stakeholderprovision.fields.f_symbol' => '提供番号',
			'entity.stakeholderprovision.fields.f_provision' => '提供項目',
			'entity.stakeholderprovision.fields.f_stakeholder' => '利害関係者',
			'entity.stakeholderprovision.fields.f_remarks' => '備考',
			_ => null,
		};
	}
}

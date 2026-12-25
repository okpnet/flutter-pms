///
/// Generated file. Do not edit.
///
// coverage:ignore-file
// ignore_for_file: type=lint, unused_import
// dart format off

part of 'strings.g.dart';

// Path: <root>
typedef TradeReturnStringsJa = TradeReturnStrings; // ignore: unused_element
class TradeReturnStrings with BaseTranslations<TradeReturnLocale, TradeReturnStrings> {
	/// You can call this constructor and build your own translation instance of this locale.
	/// Constructing via the enum [TradeReturnLocale.build] is preferred.
	TradeReturnStrings({Map<String, Node>? overrides, PluralResolver? cardinalResolver, PluralResolver? ordinalResolver, TranslationMetadata<TradeReturnLocale, TradeReturnStrings>? meta})
		: assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
		  _meta = meta ?? TranslationMetadata(
		    locale: TradeReturnLocale.ja,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  ) {
		_meta.setFlatMapFunction(_flatMapFunction);
	}

	/// Metadata for the translations of <ja>.
	final TranslationMetadata<TradeReturnLocale, TradeReturnStrings> _meta;
	@override TranslationMetadata<TradeReturnLocale, TradeReturnStrings> get $meta => _meta;

	/// Access flat map
	dynamic operator[](String key) => _meta.getTranslation(key);

	late final TradeReturnStrings _root = this; // ignore: unused_field

	TradeReturnStrings $copyWith({TranslationMetadata<TradeReturnLocale, TradeReturnStrings>? meta}) => TradeReturnStrings(meta: meta ?? this.$meta);

	// Translations
	late final TradeReturnStrings$menu$ja menu = TradeReturnStrings$menu$ja.internal(_root);
	late final TradeReturnStrings$entity$ja entity = TradeReturnStrings$entity$ja.internal(_root);
}

// Path: menu
class TradeReturnStrings$menu$ja {
	TradeReturnStrings$menu$ja.internal(this._root);

	final TradeReturnStrings _root; // ignore: unused_field

	// Translations

	/// ja: '返品'
	String get group => '返品';
}

// Path: entity
class TradeReturnStrings$entity$ja {
	TradeReturnStrings$entity$ja.internal(this._root);

	final TradeReturnStrings _root; // ignore: unused_field

	// Translations
	late final TradeReturnStrings$entity$returnhistory$ja returnhistory = TradeReturnStrings$entity$returnhistory$ja.internal(_root);
	late final TradeReturnStrings$entity$actorderreturn$ja actorderreturn = TradeReturnStrings$entity$actorderreturn$ja.internal(_root);
	late final TradeReturnStrings$entity$actpurreturn$ja actpurreturn = TradeReturnStrings$entity$actpurreturn$ja.internal(_root);
	late final TradeReturnStrings$entity$returnkindreceive$ja returnkindreceive = TradeReturnStrings$entity$returnkindreceive$ja.internal(_root);
	late final TradeReturnStrings$entity$returnkindsend$ja returnkindsend = TradeReturnStrings$entity$returnkindsend$ja.internal(_root);
}

// Path: entity.returnhistory
class TradeReturnStrings$entity$returnhistory$ja {
	TradeReturnStrings$entity$returnhistory$ja.internal(this._root);

	final TradeReturnStrings _root; // ignore: unused_field

	// Translations

	/// ja: '返品の履歴'
	String get title => '返品の履歴';

	late final TradeReturnStrings$entity$returnhistory$fields$ja fields = TradeReturnStrings$entity$returnhistory$fields$ja.internal(_root);
}

// Path: entity.actorderreturn
class TradeReturnStrings$entity$actorderreturn$ja {
	TradeReturnStrings$entity$actorderreturn$ja.internal(this._root);

	final TradeReturnStrings _root; // ignore: unused_field

	// Translations

	/// ja: '受注明細の返品(顧客から)'
	String get title => '受注明細の返品(顧客から)';

	late final TradeReturnStrings$entity$actorderreturn$fields$ja fields = TradeReturnStrings$entity$actorderreturn$fields$ja.internal(_root);
}

// Path: entity.actpurreturn
class TradeReturnStrings$entity$actpurreturn$ja {
	TradeReturnStrings$entity$actpurreturn$ja.internal(this._root);

	final TradeReturnStrings _root; // ignore: unused_field

	// Translations

	/// ja: '発注明細の返品(仕入先・外注先へ)'
	String get title => '発注明細の返品(仕入先・外注先へ)';

	late final TradeReturnStrings$entity$actpurreturn$fields$ja fields = TradeReturnStrings$entity$actpurreturn$fields$ja.internal(_root);
}

// Path: entity.returnkindreceive
class TradeReturnStrings$entity$returnkindreceive$ja {
	TradeReturnStrings$entity$returnkindreceive$ja.internal(this._root);

	final TradeReturnStrings _root; // ignore: unused_field

	// Translations

	/// ja: '返品区分(顧客から)'
	String get title => '返品区分(顧客から)';

	late final TradeReturnStrings$entity$returnkindreceive$fields$ja fields = TradeReturnStrings$entity$returnkindreceive$fields$ja.internal(_root);
}

// Path: entity.returnkindsend
class TradeReturnStrings$entity$returnkindsend$ja {
	TradeReturnStrings$entity$returnkindsend$ja.internal(this._root);

	final TradeReturnStrings _root; // ignore: unused_field

	// Translations

	/// ja: '返品区分(仕入先・外注先へ)'
	String get title => '返品区分(仕入先・外注先へ)';

	late final TradeReturnStrings$entity$returnkindsend$fields$ja fields = TradeReturnStrings$entity$returnkindsend$fields$ja.internal(_root);
}

// Path: entity.returnhistory.fields
class TradeReturnStrings$entity$returnhistory$fields$ja {
	TradeReturnStrings$entity$returnhistory$fields$ja.internal(this._root);

	final TradeReturnStrings _root; // ignore: unused_field

	// Translations

	/// ja: '返品日'
	String get f_return_at => '返品日';

	/// ja: 'コード'
	String get f_code => 'コード';

	/// ja: '顧客から'
	String get f_receive => '顧客から';

	/// ja: '返品区分'
	String get f_return_kind => '返品区分';

	/// ja: '相手先'
	String get f_stakeholder => '相手先';

	/// ja: '品目'
	String get f_item => '品目';

	/// ja: '数量'
	String get f_quantity => '数量';

	/// ja: '代品あり'
	String get f_replacement => '代品あり';

	/// ja: '理由'
	String get f_reason => '理由';
}

// Path: entity.actorderreturn.fields
class TradeReturnStrings$entity$actorderreturn$fields$ja {
	TradeReturnStrings$entity$actorderreturn$fields$ja.internal(this._root);

	final TradeReturnStrings _root; // ignore: unused_field

	// Translations

	/// ja: '対象'
	String get f_target => '対象';

	/// ja: '品目'
	String get f_item => '品目';

	/// ja: '返品区分'
	String get f_return_kind => '返品区分';

	/// ja: '数量'
	String get f_quantity => '数量';

	/// ja: '代品あり'
	String get f_replacement => '代品あり';

	/// ja: '理由'
	String get f_reason => '理由';
}

// Path: entity.actpurreturn.fields
class TradeReturnStrings$entity$actpurreturn$fields$ja {
	TradeReturnStrings$entity$actpurreturn$fields$ja.internal(this._root);

	final TradeReturnStrings _root; // ignore: unused_field

	// Translations

	/// ja: '対象'
	String get f_target => '対象';

	/// ja: '品目'
	String get f_item => '品目';

	/// ja: '返品区分'
	String get f_return_kind => '返品区分';

	/// ja: '払い出すロット'
	String get f_lot => '払い出すロット';

	/// ja: '数量'
	String get f_quantity => '数量';

	/// ja: '代品あり'
	String get f_replacement => '代品あり';

	/// ja: '理由'
	String get f_reason => '理由';
}

// Path: entity.returnkindreceive.fields
class TradeReturnStrings$entity$returnkindreceive$fields$ja {
	TradeReturnStrings$entity$returnkindreceive$fields$ja.internal(this._root);

	final TradeReturnStrings _root; // ignore: unused_field

	// Translations

	/// ja: 'コード'
	String get f_code => 'コード';

	/// ja: '名称'
	String get f_name => '名称';
}

// Path: entity.returnkindsend.fields
class TradeReturnStrings$entity$returnkindsend$fields$ja {
	TradeReturnStrings$entity$returnkindsend$fields$ja.internal(this._root);

	final TradeReturnStrings _root; // ignore: unused_field

	// Translations

	/// ja: 'コード'
	String get f_code => 'コード';

	/// ja: '名称'
	String get f_name => '名称';
}

/// The flat map containing all translations for locale <ja>.
/// Only for edge cases! For simple maps, use the map function of this library.
///
/// The Dart AOT compiler has issues with very large switch statements,
/// so the map is split into smaller functions (512 entries each).
extension on TradeReturnStrings {
	dynamic _flatMapFunction(String path) {
		return switch (path) {
			'menu.group' => '返品',
			'entity.returnhistory.title' => '返品の履歴',
			'entity.returnhistory.fields.f_return_at' => '返品日',
			'entity.returnhistory.fields.f_code' => 'コード',
			'entity.returnhistory.fields.f_receive' => '顧客から',
			'entity.returnhistory.fields.f_return_kind' => '返品区分',
			'entity.returnhistory.fields.f_stakeholder' => '相手先',
			'entity.returnhistory.fields.f_item' => '品目',
			'entity.returnhistory.fields.f_quantity' => '数量',
			'entity.returnhistory.fields.f_replacement' => '代品あり',
			'entity.returnhistory.fields.f_reason' => '理由',
			'entity.actorderreturn.title' => '受注明細の返品(顧客から)',
			'entity.actorderreturn.fields.f_target' => '対象',
			'entity.actorderreturn.fields.f_item' => '品目',
			'entity.actorderreturn.fields.f_return_kind' => '返品区分',
			'entity.actorderreturn.fields.f_quantity' => '数量',
			'entity.actorderreturn.fields.f_replacement' => '代品あり',
			'entity.actorderreturn.fields.f_reason' => '理由',
			'entity.actpurreturn.title' => '発注明細の返品(仕入先・外注先へ)',
			'entity.actpurreturn.fields.f_target' => '対象',
			'entity.actpurreturn.fields.f_item' => '品目',
			'entity.actpurreturn.fields.f_return_kind' => '返品区分',
			'entity.actpurreturn.fields.f_lot' => '払い出すロット',
			'entity.actpurreturn.fields.f_quantity' => '数量',
			'entity.actpurreturn.fields.f_replacement' => '代品あり',
			'entity.actpurreturn.fields.f_reason' => '理由',
			'entity.returnkindreceive.title' => '返品区分(顧客から)',
			'entity.returnkindreceive.fields.f_code' => 'コード',
			'entity.returnkindreceive.fields.f_name' => '名称',
			'entity.returnkindsend.title' => '返品区分(仕入先・外注先へ)',
			'entity.returnkindsend.fields.f_code' => 'コード',
			'entity.returnkindsend.fields.f_name' => '名称',
			_ => null,
		};
	}
}

/// Generated file. Do not edit.
///
/// Source: lib/src/i18n
/// To regenerate, run: `dart run slang`
///
/// Locales: 2
/// Strings: 116 (58 per locale)
///
/// Built on 2026-12-25 at 00:00 UTC

// coverage:ignore-file
// ignore_for_file: type=lint, unused_import
// dart format off

import 'package:intl/intl.dart';
import 'package:slang/generated.dart';
import 'package:slang/slang.dart';
export 'package:slang/slang.dart';

import 'strings_en.g.dart' deferred as l_en;
part 'strings_ja.g.dart';

/// Supported locales.
///
/// Usage:
/// - LocaleSettings.setLocale(TradeSupplyLocale.ja) // set locale
/// - Locale locale = TradeSupplyLocale.ja.flutterLocale // get flutter locale from enum
/// - if (LocaleSettings.currentLocale == TradeSupplyLocale.ja) // locale check
enum TradeSupplyLocale with BaseAppLocale<TradeSupplyLocale, TradeSupplyStrings> {
	ja(languageCode: 'ja'),
	en(languageCode: 'en');

	const TradeSupplyLocale({
		required this.languageCode,
		this.scriptCode, // ignore: unused_element, unused_element_parameter
		this.countryCode, // ignore: unused_element, unused_element_parameter
	});

	@override final String languageCode;
	@override final String? scriptCode;
	@override final String? countryCode;

	@override
	Future<TradeSupplyStrings> build({
		Map<String, Node>? overrides,
		PluralResolver? cardinalResolver,
		PluralResolver? ordinalResolver,
	}) async {
		switch (this) {
			case TradeSupplyLocale.ja:
				return TradeSupplyStringsJa(
					overrides: overrides,
					cardinalResolver: cardinalResolver,
					ordinalResolver: ordinalResolver,
				);
			case TradeSupplyLocale.en:
				await l_en.loadLibrary();
				return l_en.TradeSupplyStringsEn(
					overrides: overrides,
					cardinalResolver: cardinalResolver,
					ordinalResolver: ordinalResolver,
				);
		}
	}

	@override
	TradeSupplyStrings buildSync({
		Map<String, Node>? overrides,
		PluralResolver? cardinalResolver,
		PluralResolver? ordinalResolver,
	}) {
		switch (this) {
			case TradeSupplyLocale.ja:
				return TradeSupplyStringsJa(
					overrides: overrides,
					cardinalResolver: cardinalResolver,
					ordinalResolver: ordinalResolver,
				);
			case TradeSupplyLocale.en:
				return l_en.TradeSupplyStringsEn(
					overrides: overrides,
					cardinalResolver: cardinalResolver,
					ordinalResolver: ordinalResolver,
				);
		}
	}
}

/// Provides utility functions without any side effects.
class AppLocaleUtils extends BaseAppLocaleUtils<TradeSupplyLocale, TradeSupplyStrings> {
	AppLocaleUtils._() : super(
		baseLocale: TradeSupplyLocale.ja,
		locales: TradeSupplyLocale.values,
	);

	static final instance = AppLocaleUtils._();

	// static aliases (checkout base methods for documentation)
	static TradeSupplyLocale parse(String rawLocale) => instance.parse(rawLocale);
	static TradeSupplyLocale parseLocaleParts({required String languageCode, String? scriptCode, String? countryCode}) => instance.parseLocaleParts(languageCode: languageCode, scriptCode: scriptCode, countryCode: countryCode);
	static List<String> get supportedLocalesRaw => instance.supportedLocalesRaw;
}

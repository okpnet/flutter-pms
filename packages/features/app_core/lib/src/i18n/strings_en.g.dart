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
class AppCoreStringsEn extends AppCoreStrings with BaseTranslations<AppCoreLocale, AppCoreStrings> {
	/// You can call this constructor and build your own translation instance of this locale.
	/// Constructing via the enum [AppCoreLocale.build] is preferred.
	AppCoreStringsEn({Map<String, Node>? overrides, PluralResolver? cardinalResolver, PluralResolver? ordinalResolver, TranslationMetadata<AppCoreLocale, AppCoreStrings>? meta})
		: assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
		  _meta = meta ?? TranslationMetadata(
		    locale: AppCoreLocale.en,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  ),
		  super(cardinalResolver: cardinalResolver, ordinalResolver: ordinalResolver) {
		_meta.setFlatMapFunction(_flatMapFunction);
	}

	/// Metadata for the translations of <en>.
	final TranslationMetadata<AppCoreLocale, AppCoreStrings> _meta;
	@override TranslationMetadata<AppCoreLocale, AppCoreStrings> get $meta => _meta;

	/// Access flat map
	@override dynamic operator[](String key) => _meta.getTranslation(key) ?? super[key];

	late final AppCoreStringsEn _root = this; // ignore: unused_field

	@override 
	AppCoreStringsEn $copyWith({TranslationMetadata<AppCoreLocale, AppCoreStrings>? meta}) => AppCoreStringsEn(meta: meta ?? this.$meta);

	// Translations
	@override late final _AppCoreStrings$app$en app = _AppCoreStrings$app$en._(_root);
	@override late final _AppCoreStrings$shell$en shell = _AppCoreStrings$shell$en._(_root);
	@override late final _AppCoreStrings$dashboard$en dashboard = _AppCoreStrings$dashboard$en._(_root);
	@override late final _AppCoreStrings$boot$en boot = _AppCoreStrings$boot$en._(_root);
	@override late final _AppCoreStrings$accessDenied$en accessDenied = _AppCoreStrings$accessDenied$en._(_root);
	@override late final _AppCoreStrings$unavailable$en unavailable = _AppCoreStrings$unavailable$en._(_root);
	@override late final _AppCoreStrings$error$en error = _AppCoreStrings$error$en._(_root);
	@override late final _AppCoreStrings$settings$en settings = _AppCoreStrings$settings$en._(_root);
}

// Path: app
class _AppCoreStrings$app$en extends AppCoreStrings$app$ja {
	_AppCoreStrings$app$en._(AppCoreStringsEn root) : this._root = root, super.internal(root);

	final AppCoreStringsEn _root; // ignore: unused_field

	// Translations
	@override String get title => 'Production management';
}

// Path: shell
class _AppCoreStrings$shell$en extends AppCoreStrings$shell$ja {
	_AppCoreStrings$shell$en._(AppCoreStringsEn root) : this._root = root, super.internal(root);

	final AppCoreStringsEn _root; // ignore: unused_field

	// Translations
	@override String get dashboard => 'Dashboard';
	@override String get openMenu => 'Open menu';
	@override String get userMenu => 'User menu';
	@override String get settings => 'Settings';
	@override String inquiry({required Object group}) => '${group} inquiries';
	@override String get logout => 'Sign out';
}

// Path: dashboard
class _AppCoreStrings$dashboard$en extends AppCoreStrings$dashboard$ja {
	_AppCoreStrings$dashboard$en._(AppCoreStringsEn root) : this._root = root, super.internal(root);

	final AppCoreStringsEn _root; // ignore: unused_field

	// Translations
	@override String get title => 'Dashboard';
	@override String get edit => 'Edit layout';
	@override String get done => 'Done';
}

// Path: boot
class _AppCoreStrings$boot$en extends AppCoreStrings$boot$ja {
	_AppCoreStrings$boot$en._(AppCoreStringsEn root) : this._root = root, super.internal(root);

	final AppCoreStringsEn _root; // ignore: unused_field

	// Translations
	@override String title({required Object app}) => 'Starting ${app}…';
	@override String get message => 'Loading data and settings.';
}

// Path: accessDenied
class _AppCoreStrings$accessDenied$en extends AppCoreStrings$accessDenied$ja {
	_AppCoreStrings$accessDenied$en._(AppCoreStringsEn root) : this._root = root, super.internal(root);

	final AppCoreStringsEn _root; // ignore: unused_field

	// Translations
	@override String get title => 'You do not have permission to view this page';
	@override String get message => 'The pages you can open are set by an administrator. Contact an administrator if you need access.';
	@override String get toDashboard => 'Go to the dashboard';
	@override String get toLogin => 'Go to sign in';
}

// Path: unavailable
class _AppCoreStrings$unavailable$en extends AppCoreStrings$unavailable$ja {
	_AppCoreStrings$unavailable$en._(AppCoreStringsEn root) : this._root = root, super.internal(root);

	final AppCoreStringsEn _root; // ignore: unused_field

	// Translations
	@override String get title => 'This screen is not available yet';
	@override String get message => 'It is planned for removal, under consideration or only proposed, so there is nowhere to open. Please record your comments as a proposal during evaluation.';
	@override String target({required Object name}) => 'Screen you tried to open: ${name}';
	@override String get back => 'Back';
}

// Path: error
class _AppCoreStrings$error$en extends AppCoreStrings$error$ja {
	_AppCoreStrings$error$en._(AppCoreStringsEn root) : this._root = root, super.internal(root);

	final AppCoreStringsEn _root; // ignore: unused_field

	// Translations
	@override String get title => 'Error';
	@override String get message => 'An error occurred in the application';
	@override String get back => 'Back';
}

// Path: settings
class _AppCoreStrings$settings$en extends AppCoreStrings$settings$ja {
	_AppCoreStrings$settings$en._(AppCoreStringsEn root) : this._root = root, super.internal(root);

	final AppCoreStringsEn _root; // ignore: unused_field

	// Translations
	@override String get title => 'Settings';
	@override String get note => 'These settings affect only the user who is signed in, not all users.';
	@override late final _AppCoreStrings$settings$language$en language = _AppCoreStrings$settings$language$en._(_root);
	@override late final _AppCoreStrings$settings$layout$en layout = _AppCoreStrings$settings$layout$en._(_root);
	@override late final _AppCoreStrings$settings$calendar$en calendar = _AppCoreStrings$settings$calendar$en._(_root);
	@override late final _AppCoreStrings$settings$theme$en theme = _AppCoreStrings$settings$theme$en._(_root);
	@override late final _AppCoreStrings$settings$user$en user = _AppCoreStrings$settings$user$en._(_root);
	@override late final _AppCoreStrings$settings$about$en about = _AppCoreStrings$settings$about$en._(_root);
}

// Path: settings.language
class _AppCoreStrings$settings$language$en extends AppCoreStrings$settings$language$ja {
	_AppCoreStrings$settings$language$en._(AppCoreStringsEn root) : this._root = root, super.internal(root);

	final AppCoreStringsEn _root; // ignore: unused_field

	// Translations
	@override String get title => 'Language';
	@override String get system => 'Follow the system';
	@override String get ja => '日本語';
	@override String get en => 'English';
}

// Path: settings.layout
class _AppCoreStrings$settings$layout$en extends AppCoreStrings$settings$layout$ja {
	_AppCoreStrings$settings$layout$en._(AppCoreStringsEn root) : this._root = root, super.internal(root);

	final AppCoreStringsEn _root; // ignore: unused_field

	// Translations
	@override String get title => 'Screen';
	@override String get sidebarIconOnly => 'Show only icons in the sidebar';
}

// Path: settings.calendar
class _AppCoreStrings$settings$calendar$en extends AppCoreStrings$settings$calendar$ja {
	_AppCoreStrings$settings$calendar$en._(AppCoreStringsEn root) : this._root = root, super.internal(root);

	final AppCoreStringsEn _root; // ignore: unused_field

	// Translations
	@override String get title => 'Calendar';
	@override String get firstWeekday => 'First day of the week';
	@override String get visibleWeekdays => 'Days to show';
	@override String get sunday => 'Sunday';
	@override String get monday => 'Monday';
	@override List<String> get weekdays => [
		'Mon',
		'Tue',
		'Wed',
		'Thu',
		'Fri',
		'Sat',
		'Sun',
	];
}

// Path: settings.theme
class _AppCoreStrings$settings$theme$en extends AppCoreStrings$settings$theme$ja {
	_AppCoreStrings$settings$theme$en._(AppCoreStringsEn root) : this._root = root, super.internal(root);

	final AppCoreStringsEn _root; // ignore: unused_field

	// Translations
	@override String get title => 'Theme';
	@override String get note => 'Switches the colors and shapes. Light and dark can also follow the operating system.';
	@override late final _AppCoreStrings$settings$theme$mode$en mode = _AppCoreStrings$settings$theme$mode$en._(_root);
	@override String get selection => 'Color theme';
}

// Path: settings.user
class _AppCoreStrings$settings$user$en extends AppCoreStrings$settings$user$ja {
	_AppCoreStrings$settings$user$en._(AppCoreStringsEn root) : this._root = root, super.internal(root);

	final AppCoreStringsEn _root; // ignore: unused_field

	// Translations
	@override String get title => 'Signed-in user';
	@override String get note => 'The user name and role shown on screen. Not saved; reverts to the standard values on every start.';
	@override String get name => 'User name';
	@override String get role => 'Role / department';
	@override String get apply => 'Apply';
	@override String get reset => 'Reset to standard';
}

// Path: settings.about
class _AppCoreStrings$settings$about$en extends AppCoreStrings$settings$about$ja {
	_AppCoreStrings$settings$about$en._(AppCoreStringsEn root) : this._root = root, super.internal(root);

	final AppCoreStringsEn _root; // ignore: unused_field

	// Translations
	@override String get title => 'About';
	@override String get version => 'Application version';
}

// Path: settings.theme.mode
class _AppCoreStrings$settings$theme$mode$en extends AppCoreStrings$settings$theme$mode$ja {
	_AppCoreStrings$settings$theme$mode$en._(AppCoreStringsEn root) : this._root = root, super.internal(root);

	final AppCoreStringsEn _root; // ignore: unused_field

	// Translations
	@override String get title => 'Appearance';
	@override String get system => 'Follow the system';
	@override String get light => 'Light';
	@override String get dark => 'Dark';
}

/// The flat map containing all translations for locale <en>.
/// Only for edge cases! For simple maps, use the map function of this library.
///
/// The Dart AOT compiler has issues with very large switch statements,
/// so the map is split into smaller functions (512 entries each).
extension on AppCoreStringsEn {
	dynamic _flatMapFunction(String path) {
		return switch (path) {
			'app.title' => 'Production management',
			'shell.dashboard' => 'Dashboard',
			'shell.openMenu' => 'Open menu',
			'shell.userMenu' => 'User menu',
			'shell.settings' => 'Settings',
			'shell.inquiry' => ({required Object group}) => '${group} inquiries',
			'shell.logout' => 'Sign out',
			'dashboard.title' => 'Dashboard',
			'dashboard.edit' => 'Edit layout',
			'dashboard.done' => 'Done',
			'boot.title' => ({required Object app}) => 'Starting ${app}…',
			'boot.message' => 'Loading data and settings.',
			'accessDenied.title' => 'You do not have permission to view this page',
			'accessDenied.message' => 'The pages you can open are set by an administrator. Contact an administrator if you need access.',
			'accessDenied.toDashboard' => 'Go to the dashboard',
			'accessDenied.toLogin' => 'Go to sign in',
			'unavailable.title' => 'This screen is not available yet',
			'unavailable.message' => 'It is planned for removal, under consideration or only proposed, so there is nowhere to open. Please record your comments as a proposal during evaluation.',
			'unavailable.target' => ({required Object name}) => 'Screen you tried to open: ${name}',
			'unavailable.back' => 'Back',
			'error.title' => 'Error',
			'error.message' => 'An error occurred in the application',
			'error.back' => 'Back',
			'settings.title' => 'Settings',
			'settings.note' => 'These settings affect only the user who is signed in, not all users.',
			'settings.language.title' => 'Language',
			'settings.language.system' => 'Follow the system',
			'settings.language.ja' => '日本語',
			'settings.language.en' => 'English',
			'settings.layout.title' => 'Screen',
			'settings.layout.sidebarIconOnly' => 'Show only icons in the sidebar',
			'settings.calendar.title' => 'Calendar',
			'settings.calendar.firstWeekday' => 'First day of the week',
			'settings.calendar.visibleWeekdays' => 'Days to show',
			'settings.calendar.sunday' => 'Sunday',
			'settings.calendar.monday' => 'Monday',
			'settings.calendar.weekdays.0' => 'Mon',
			'settings.calendar.weekdays.1' => 'Tue',
			'settings.calendar.weekdays.2' => 'Wed',
			'settings.calendar.weekdays.3' => 'Thu',
			'settings.calendar.weekdays.4' => 'Fri',
			'settings.calendar.weekdays.5' => 'Sat',
			'settings.calendar.weekdays.6' => 'Sun',
			'settings.theme.title' => 'Theme',
			'settings.theme.note' => 'Switches the colors and shapes. Light and dark can also follow the operating system.',
			'settings.theme.mode.title' => 'Appearance',
			'settings.theme.mode.system' => 'Follow the system',
			'settings.theme.mode.light' => 'Light',
			'settings.theme.mode.dark' => 'Dark',
			'settings.theme.selection' => 'Color theme',
			'settings.user.title' => 'Signed-in user',
			'settings.user.note' => 'The user name and role shown on screen. Not saved; reverts to the standard values on every start.',
			'settings.user.name' => 'User name',
			'settings.user.role' => 'Role / department',
			'settings.user.apply' => 'Apply',
			'settings.user.reset' => 'Reset to standard',
			'settings.about.title' => 'About',
			'settings.about.version' => 'Application version',
			_ => null,
		};
	}
}

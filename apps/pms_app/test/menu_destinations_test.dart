import 'dart:async';
import 'package:app_core/app_core_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logger_provider/logger_provider.dart';
import 'package:pms_app/imports.dart';
import 'package:pms_app/services/access/route_access.dart';
import 'package:pms_app/services/services.dart';

void main() {
  test('メニューの項目は、包みが二重でも(帳票・バーコード)パスに解決される', () async {
    final container = ProviderContainer(
      overrides: [
        loggerProvider.overrideWithValue(const NoopLoggerProvider()),
        themeLoggerProvider.overrideWithValue(const NoopLoggerProvider()),
        commandBusProvider.overrideWith(createFeatureCommandBus),
      ],
    );
    addTearDown(container.dispose);
    final navigator = GoRouterDestinationNavigator(
      router: container.read(rootRouterProvider),
      modules: [...featureModules, ...standaloneFeatureModules],
    );
    const settings = SettingsDestination();
    final once = asTopLevel(settings);
    final twice = asTopLevel(once);
    expect(identical(once, twice), isTrue, reason: '包みを重ねない');
    expect(
      navigator.resolve(unwrapTopLevel(TopLevelDestination(once))),
      '/settings',
      reason: '二重の包みも外れる',
    );
  });

  test('開き先が無い遷移先は、例外にせず案内の画面へ向かう', () async {
    final container = ProviderContainer(
      overrides: [
        loggerProvider.overrideWithValue(const NoopLoggerProvider()),
        themeLoggerProvider.overrideWithValue(const NoopLoggerProvider()),
        commandBusProvider.overrideWith(createFeatureCommandBus),
      ],
    );
    addTearDown(container.dispose);
    final router = container.read(rootRouterProvider);
    final navigator = AccessGuardNavigator(
      inner: GoRouterDestinationNavigator(
        router: router,
        modules: [...featureModules, ...standaloneFeatureModules],
      ),
      allowed: (_) async => true,
      logger: const NoopLoggerProvider(),
    );
    unawaited(navigator.navigate<void>(const _Orphan()));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(
      router.routeInformationProvider.value.uri.path,
      '/unavailable',
    );
  });
}

final class _Orphan extends PageDestination<void> {
  const _Orphan();
}

import 'package:flutter/widgets.dart' show SizedBox;
import 'package:entity_screens/entity_screens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:graphql/client.dart';
import 'package:logger_provider/logger_provider.dart';
import 'package:pms_app/imports.dart' show MenuContributor;
import 'package:pms_app/services/services.dart';
import 'package:feature_shared/feature_shared.dart';
import 'package:baton_lib/baton_lib.dart';
import 'package:theme_lib/theme_lib.dart';

/// 機能の追加・削除は `app_features.dart` の 1 か所(ビルド時の指定。画面・DB・設定には出さない)で決める。
/// どの機能を外しても、アプリの組み立て(ルート・命令の窓口・メニュー・取得元・上書き)が成り立つことを確かめる。
void main() {
  test('機能の識別子は重複しない。外せない機能(起動・ログイン・メンテナンス・裏設定・照会)は、指定しても外れない', () {
    final ids = [for (final f in allAppFeatures) f.id];
    expect(ids.toSet(), hasLength(ids.length));
    final all = {for (final f in allAppFeatures) f.id};
    final kept = selectFeatures(allAppFeatures, all);
    expect({for (final f in kept) f.id}, {
      for (final f in allAppFeatures)
        if (f.required) f.id,
    });
    expect({for (final f in kept) f.id}, containsAll(['app_core', 'maintenance', 'backstage', 'auth_files', 'auth_files_entry', 'inquiry']));
  });

  test('知らない識別子を指定しても何も外れない。並びは変わらない', () {
    final features = selectFeatures(allAppFeatures, {'no_such_feature'});
    expect([for (final f in features) f.id], [for (final f in allAppFeatures) f.id]);
  });

  test('既定(ビルド時の指定なし)では、すべての機能が組み込まれている', () {
    expect(excludedFeatureIds, isEmpty);
    expect(enabledAppFeatures, hasLength(allAppFeatures.length));
    expect(featureModules, isNotEmpty);
    expect(standaloneFeatureModules.map((m) => m.runtimeType.toString()), contains('BackstageModule'));
  });

  for (final removed in allAppFeatures.where((f) => !f.required)) {
    testWidgets('「${removed.id}」を外しても、ルート・命令の窓口・メニュー・取得元・上書きを組み立てられる', (tester) async {
      final features = selectFeatures(allAppFeatures, {removed.id});
      expect(features.any((f) => f.id == removed.id), isFalse);
      final framed = framedModulesOf(features);
      final standalone = standaloneModulesOf(features);

      // ルート(同じパスの重複・不正な定義があると、組み立てで例外になる)
      final router = GoRouter(
        routes: [
          for (final m in standalone) ...m.routes,
          ShellRoute(
            builder: (context, state, child) => child,
            routes: [for (final m in framed) ...m.routes],
          ),
        ],
      );
      addTearDown(router.dispose);

      // 取得元(GraphQL 版。組み立てるだけで通信しない)
      final client = GraphQLClient(link: HttpLink('http://localhost:1/graphql'), cache: GraphQLCache());
      final repos = repositoriesOf(
        features,
        RepositoryContext(client: client, auditUser: null, fileTransfer: const UnsupportedEntityFileTransfer()),
      );
      expect({for (final r in repos) r.definition.key}, hasLength(repos.length));

      // 上書き・命令の窓口・メニュー
      final registry = CommandHandlerRegistry();
      final probe = Provider<int>((ref) {
        for (final m in [...framed, ...standalone]) {
          m.registerHandlers(registry, ref);
        }
        return 0;
      });
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            loggerProvider.overrideWithValue(const NoopLoggerProvider()),
            themeLoggerProvider.overrideWithValue(const NoopLoggerProvider()),
            ...appFeatureOverrides(features: features),
          ],
          child: Consumer(
            builder: (context, ref, _) {
              ref.read(probe);
              for (final m in framed) {
                if (m is MenuContributor) (m as MenuContributor).menuEntries(ref);
              }
              return const SizedBox();
            },
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    });
  }
}

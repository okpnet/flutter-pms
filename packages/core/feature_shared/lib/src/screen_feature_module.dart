import 'package:baton_lib/baton_lib.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:localized_values/localized_values.dart';
import 'package:screen_mvvm/screen_mvvm.dart';

import 'feature_module.dart';
import 'locale_provider.dart';
import 'menu.dart';

/// [ScreenFeature](MVVM で作った機能の宣言)を開く遷移先。
final class ScreenFeatureDestination extends PageDestination<void> {
  const ScreenFeatureDestination(this.featureId, {this.query = const {}});

  /// [ScreenFeature.id]。
  final String featureId;

  /// 画面へ渡す条件(パスの `?キー=値`)。画面は、ルートの状態から読む(例: 帳票の出力の `path`・`id`)。
  final Map<String, String> query;

  @override
  Map<String, Object?> toJson() => {
    ...super.toJson(),
    'featureId': featureId,
    if (query.isNotEmpty) 'query': query,
  };
}

/// [ScreenFeature] を、アプリの枠(ルート・メニュー・使用言語)につなぐ土台。
///
/// 機能のパッケージは、サブクラスで [feature] を返すだけ。ルート(`feature.path`)・遷移先の変換
/// ([ScreenFeatureDestination])・メニューの項目(`menuGroupId` があるとき)・固定ラベルと使用言語の注入
/// ([LabelScope]。言語は [localeProvider])を、ここが受け持つ(各機能で重ねて書かない)。
/// 画面(View)・ViewModel は `screen_mvvm` で書き、アプリの枠を知らない。
/// パターン: Adapter(`ScreenFeature` を `FeatureModule` に合わせる)/ Template Method。
abstract class ScreenFeatureModule implements FeatureModule, MenuContributor {
  const ScreenFeatureModule();

  /// この機能の宣言。
  ScreenFeature get feature;

  /// アプリ共通の固定ラベルに、この機能の固定ラベルを足したものを、画面に注入する。
  /// 共通のラベルを足したいときは、上書きする。
  LabelCatalog appLabels(WidgetRef ref) => LabelCatalog.empty;

  @override
  List<RouteBase> get routes => [
    GoRoute(
      path: feature.path,
      builder: (context, state) => _ScreenFeatureHost(
        feature: feature,
        appLabels: (ref) => appLabels(ref),
      ),
    ),
  ];

  @override
  String? locationOf(PageDestination<Object?> destination) {
    if (destination is! ScreenFeatureDestination ||
        destination.featureId != feature.id) {
      return null;
    }
    if (destination.query.isEmpty) return feature.path;
    return Uri(path: feature.path, queryParameters: destination.query).toString();
  }

  @override
  void registerHandlers(CommandHandlerRegistry registry, Ref ref) {}

  @override
  List<MenuEntry> menuEntries(WidgetRef ref) {
    final group = feature.menuGroupId;
    if (group == null) return const [];
    final language = ref.watch(localeProvider).toLanguageTag();
    final labels = _labels(appLabels(ref));
    return [
      MenuEntry(
        groupId: group,
        groupLabel: feature.menuGroupKey == null
            ? group
            : labels.resolve(feature.menuGroupKey!, language),
        label: labels.resolve(feature.titleKey, language),
        destination: TopLevelDestination(ScreenFeatureDestination(feature.id)),
      ),
    ];
  }

  LabelCatalog _labels(LabelCatalog app) =>
      feature.labels == null ? app : app.merge(feature.labels!);
}

/// 機能の画面を、固定ラベルと使用言語を注入して開く(使用言語が変わると、画面の文字も変わる)。
class _ScreenFeatureHost extends ConsumerWidget {
  const _ScreenFeatureHost({required this.feature, required this.appLabels});

  final ScreenFeature feature;
  final LabelCatalog Function(WidgetRef ref) appLabels;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final base = appLabels(ref);
    final labels = feature.labels == null ? base : base.merge(feature.labels!);
    return LabelScope(
      catalog: labels,
      language: ref.watch(localeProvider).toLanguageTag(),
      child: Builder(builder: feature.builder),
    );
  }
}

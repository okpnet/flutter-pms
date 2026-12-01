import 'package:flutter/widgets.dart';
import 'package:localized_values/localized_values.dart';

/// MVVM で作った機能(画面 + ViewModel + その固定ラベル)の宣言。アプリの枠(ルーター・メニュー)に載せる単位。
///
/// アプリ側(例: `pms_app_example`)は、宣言を [ScreenFeatureRegistry] から読み、パス → 画面のルート、
/// [titleKey] → メニューの項目、[labels] → アプリのラベルの一覧に足す([LabelCatalog.merge])。
/// `screen_mvvm` は、アプリの枠(`feature_shared` など)を知らない。つなぎは、機能のパッケージに置く。
/// パターン: Strategy(画面の作り方を値として渡す)/ Registry。
@immutable
class ScreenFeature {
  const ScreenFeature({
    required this.id,
    required this.path,
    required this.titleKey,
    required this.builder,
    this.menuGroupId,
    this.menuGroupKey,
    this.labels,
  });

  /// 機能の識別子(一意。`report_designer` など)。
  final String id;

  /// 画面のパス(`/report/designer`)。
  final String path;

  /// 画面の名前(メニュー・見出し)の固定ラベルのキー。
  final String titleKey;

  /// メニューのグループの識別子(同じ識別子の項目は 1 つのグループにまとまる。無ければメニューに出さない)。
  final String? menuGroupId;

  /// メニューのグループの名前の固定ラベルのキー([menuGroupId] があるとき)。
  final String? menuGroupKey;

  /// 画面を作る(ViewModel を作る `ScreenBinder` を返す)。
  final WidgetBuilder builder;

  /// この機能の固定ラベル(アプリの一覧に足される)。
  final LabelCatalog? labels;
}

/// [ScreenFeature] の登録簿。同じ識別子・同じパスは登録できない(後から入れ替えず、すぐに気づく)。
class ScreenFeatureRegistry {
  final Map<String, ScreenFeature> _features = {};

  Iterable<ScreenFeature> get features => _features.values;

  void register(ScreenFeature feature) {
    if (_features.containsKey(feature.id)) {
      throw ArgumentError('機能の識別子が重複しています: ${feature.id}');
    }
    if (_features.values.any((f) => f.path == feature.path)) {
      throw ArgumentError('機能のパスが重複しています: ${feature.path}');
    }
    _features[feature.id] = feature;
  }

  ScreenFeature? byPath(String path) {
    for (final f in _features.values) {
      if (f.path == path) return f;
    }
    return null;
  }

  /// すべての機能の固定ラベルを 1 つにまとめる(後から登録した機能の値が、同じキーを上書きする)。
  LabelCatalog get labels {
    var merged = LabelCatalog.empty;
    for (final f in _features.values) {
      final l = f.labels;
      if (l != null) merged = merged.merge(l);
    }
    return merged;
  }
}

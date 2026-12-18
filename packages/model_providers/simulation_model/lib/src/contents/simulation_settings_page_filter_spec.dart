// simulation_settings_page_filter_spec.dart
//
// このファイルは gen_filter_spec が生成した検索条件の対応表です。直接編集しないでください。
// graphql/simulation_settings_page/simulation_settings_page_read.graphql の選択経路から、平坦化キー -> Filterの経路を作る。
// 使い方: FlatFilterConverter(SimulationSettingsPageFilterSpec.spec).convert(平坦なMap, variables: {...})
import 'package:pms_graphql/pms_graphql.dart';

abstract class SimulationSettingsPageFilterSpec {
  static const FlatFilterSpec spec = FlatFilterSpec('InfoAppFilter', {
    'infoAppId': FlatFilterPath([], 'infoAppId'),
    'name': FlatFilterPath([], 'name'),
    'symbol': FlatFilterPath([], 'symbol'),
    'revision': FlatFilterPath([], 'revision'),
    'settings': FlatFilterPath([], 'settings'),
    'updateAt': FlatFilterPath([], 'updateAt'),
    'remove': FlatFilterPath([], 'remove'),
  });
}

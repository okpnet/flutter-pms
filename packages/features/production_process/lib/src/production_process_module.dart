import 'package:entity_screens/entity_screens.dart';
import 'package:feature_shared/feature_shared.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'entities/production_process_definitions.dart';
import 'entities/production_process_labels.dart';
import 'entities/production_process_seeds.dart';
import 'i18n/strings_provider.dart';

/// 工程をアプリへ組み込むための口。
///
/// 台帳・編集の画面は実体の定義から作る([EntityFeatureModule])。
/// 取得元はサンプル(メモリ上)で、GraphQL 版は [repositories] を差し替える。
class ProductionProcessModule extends EntityFeatureModule {
  const ProductionProcessModule();

  /// 行の操作「レコード帳票」: 子の台帳を持つ実体(選んだ 1 件 + 子)
  static const _recordReports = {'task', 'operation', 'taskres'};

  @override
  List<EntityDefinition> get definitions => withRecordReportActions(productionProcessDefinitions, _recordReports);

  @override
  Map<String, List<EntityRecord>> get seeds => productionProcessSeeds;

  @override
  EntityLabels labelsOf(WidgetRef ref) =>
      ProductionProcessLabels(ref.watch(productionProcessStringsProvider));

  @override
  String get menuGroupId => 'production_process';

  @override
  String menuGroupLabel(WidgetRef ref) => ProductionProcessLabels(
    ref.watch(productionProcessStringsProvider),
  ).menuGroup;
}

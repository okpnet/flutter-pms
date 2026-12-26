import 'package:entity_screens/entity_screens.dart';
import 'package:feature_shared/feature_shared.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'entities/production_plan_definitions.dart';
import 'entities/production_plan_labels.dart';
import 'entities/production_plan_seeds.dart';
import 'i18n/strings_provider.dart';
import 'production_order/production_order_section.dart';
import 'production_order/work_plan_ordering.dart';

/// 生産計画(実体の画面)をアプリへ組み込むための口。
///
/// 台帳・編集の画面は実体の定義から作る([EntityFeatureModule])。
/// 取得元はサンプル(メモリ上)で、GraphQL 版は [repositories] を差し替える。
class ProductionPlanEntityModule extends EntityFeatureModule {
  const ProductionPlanEntityModule();

  /// 行の操作「レコード帳票」: 生産計画(子の作業指示を含む)・作業指示(1 件)。作業指示になるもの(生産計画)は、子を含めて出す。
  static const _recordReports = {'opsplan', 'workplan'};

  /// 行の操作「レコード帳票」: 子の台帳を持つ実体(選んだ 1 件 + 子)
  static const _recordReportKeys = {'resplan'};

  @override
  List<EntityDefinition> get definitions => withRecordReportActions(_baseDefinitions, _recordReportKeys);

  List<EntityDefinition> get _baseDefinitions => [
    for (final d in productionPlanDefinitions) _recordReports.contains(d.key) ? withRecordReportAction(d) : d,
  ];

  /// 生産指示(資材計画 1 件 = 1 つの生産品目)の編集画面の下に、その品目の生産計画と作業指示(工程順をドラッグで変える)を出す。
  @override
  Widget? editSection(BuildContext context, WidgetRef ref, String entityKey, String id) =>
      entityKey == 'resplan' ? ProductionOrderSection(key: ValueKey('po:$id'), resourcePlanId: id) : null;

  /// サンプル(メモリ上)の取得元。作業指示は、並べ替え・差し替え(DB の関数と同じ規則)ができる取得元にする。
  @override
  List<IEntityRepository> repositories() => [
    for (final d in definitions)
      d.key == 'workplan' ? InMemoryWorkPlanRepository(d, seeds[d.key]) : InMemoryEntityRepository(d, seeds[d.key]),
  ];

  @override
  Map<String, List<EntityRecord>> get seeds => productionPlanSeeds;

  @override
  EntityLabels labelsOf(WidgetRef ref) =>
      ExtraFieldLabels(
        ProductionPlanLabels(ref.watch(productionPlanStringsProvider)),
        {'workplan.skipwarn': ref.watch(productionPlanStringsProvider).skipWarning.workplan},
      );

  @override
  String get menuGroupId => 'production_plan';

  @override
  String menuGroupLabel(WidgetRef ref) =>
      ProductionPlanLabels(ref.watch(productionPlanStringsProvider)).menuGroup;
}

// 手書き(tools/entity_gen/gen.js は上書きしない): 生成の雛形から、手で書き足している
import 'package:entity_screens/entity_screens.dart';
import 'package:flutter/widgets.dart';
import 'package:feature_shared/feature_shared.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'calendar/work_calendar_page.dart';
import 'entities/resource_definitions.dart';
import 'entities/resource_labels.dart';
import 'entities/resource_seeds.dart';
import 'i18n/strings_provider.dart';

/// 資源をアプリへ組み込むための口。
///
/// 台帳・編集の画面は実体の定義から作る([EntityFeatureModule])。
/// 取得元はサンプル(メモリ上)で、GraphQL 版は [repositories] を差し替える。
class ResourceModule extends EntityFeatureModule {
  const ResourceModule();

  /// 行の操作「レコード帳票」: 子の台帳を持つ実体(選んだ 1 件 + 子)
  static const _recordReports = {'inspectionitem', 'inspectionoperation', 'inspectionschedule', 'scheduledetail', 'inspectionresult'};

  @override
  List<EntityDefinition> get definitions => withRecordReportActions(resourceDefinitions, _recordReports);

  @override
  Map<String, List<EntityRecord>> get seeds => resourceSeeds;

  @override
  EntityLabels labelsOf(WidgetRef ref) =>
      ResourceLabels(ref.watch(resourceStringsProvider));

  /// 稼働カレンダー(`/e/workcalendar`)は、表ではなく、実際のカレンダー表示を出す。
  @override
  Widget? customListPage(WidgetRef ref, String key) =>
      key == 'workcalendar' ? WorkCalendarPage(scope: entityScope(ref)) : null;

  @override
  String get menuGroupId => 'resource';

  @override
  String menuGroupLabel(WidgetRef ref) =>
      ResourceLabels(ref.watch(resourceStringsProvider)).menuGroup;
}

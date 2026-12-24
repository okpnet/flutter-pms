import 'package:entity_screens/entity_screens.dart';
import 'package:feature_shared/feature_shared.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'entities/lot_picker_definitions.dart';
import 'entities/lot_picker_labels.dart';
import 'i18n/strings_provider.dart';

/// ロットの選択をアプリへ組み込むための口。
///
/// 支給・返品など、ロットを選ぶ機能は、この機能を知らず、実体のキー(`lotvalpick`)で選択画面を開く
/// (`EntityPickerDestination`)。アプリに入っているときだけ、ロットを選べる(入っていなければ、選択画面が開かない)。
/// 取得元はサンプル(メモリ上。空)で、GraphQL 版は `lotPickerRepositories` を差し替える。
class LotPickerModule extends EntityFeatureModule {
  const LotPickerModule();

  @override
  List<EntityDefinition> get definitions => const [lotPickDefinition];

  @override
  EntityLabels labelsOf(WidgetRef ref) =>
      LotPickerLabels(ref.watch(lotPickerStringsProvider));
}

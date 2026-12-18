import 'package:feature_shared/feature_shared.dart';
import 'package:screen_mvvm/screen_mvvm.dart';

import '../simulation_api.dart' show simulationAccessPath;
import 'simulation_labels.dart';
import 'simulation_view.dart';

/// 生産シミュレーションの機能の宣言(MVVM)。
final ScreenFeature simulationFeature = ScreenFeature(
  id: simulationFeatureId,
  path: simulationAccessPath,
  titleKey: 'sim.title',
  menuGroupId: 'production',
  menuGroupKey: 'sim.group',
  labels: simulationLabels(),
  builder: (context) => const SimulationScreen(),
);

const simulationFeatureId = 'simulation';

/// アプリの枠への接続([ScreenFeatureModule])。取得元は [simulationGatewayProvider] で、アプリが差し込む。
class SimulationModule extends ScreenFeatureModule {
  const SimulationModule();

  @override
  ScreenFeature get feature => simulationFeature;
}

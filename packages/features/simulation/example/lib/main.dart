import 'package:feature_shared/feature_shared.dart';
import 'package:flutter/material.dart';
import 'package:logger_provider/logger_provider.dart';
import 'package:simulation/simulation.dart';
import 'package:simulation/simulation_api.dart';
import 'package:theme_lib/theme_lib.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final logger = await DefaultLoggerProvider.fromConfig(const LoggerProviderConfig());
  runApp(ExampleApp(logger: logger));
}

/// 生産シミュレーションを単体で確認するアプリ。本番(pms_app)と同じ配線で、この機能だけを載せる。
///
/// 取得元は組み込みの見本(`SampleSimulationGateway`。メモリ上)。設定の編集は管理者の扱いにする。
class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key, required this.logger});

  final ILoggerProvider logger;

  @override
  Widget build(BuildContext context) => FeatureHost(
    title: '生産シミュレーション (example)',
    modules: const [SimulationModule()],
    entries: const [FeatureHostEntry('生産シミュレーション', simulationDestination)],
    logger: logger,
    overrides: [
      themeLoggerProvider.overrideWithValue(logger),
      simulationGatewayProvider.overrideWithValue(
        SampleSimulationGateway(demoSimulationSnapshot(), customers: demoSimulationCustomers),
      ),
      simulationCanManageProvider.overrideWithValue(true),
    ],
    themeOf: (ref) => ref.watch(lightThemeProvider),
    darkThemeOf: (ref) => ref.watch(darkThemeProvider),
    themeModeOf: (ref) => ref.watch(themeModeProvider),
  );
}

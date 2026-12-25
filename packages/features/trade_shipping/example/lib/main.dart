import 'package:feature_shared/feature_shared.dart';
import 'package:flutter/material.dart';
import 'package:logger_provider/logger_provider.dart';
import 'package:item/item.dart';
import 'package:lot_picker/lot_picker.dart';
import 'package:sales/sales.dart';
import 'package:shared_master/shared_master.dart';
import 'package:trade_shipping/trade_shipping.dart';
import 'package:theme_lib/theme_lib.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final logger = await DefaultLoggerProvider.fromConfig(
    const LoggerProviderConfig(),
  );
  runApp(ExampleApp(logger: logger));
}

/// 出荷実績 を単体で確認するアプリ。本番(pms_app)と同じ配線で、この機能と、操作を足す先の台帳の機能だけを載せる。
/// 操作は、台帳の行を選んで、上部の「操作」メニューから開く。
class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key, required this.logger});

  final ILoggerProvider logger;

  @override
  Widget build(BuildContext context) => FeatureHost(
    title: '出荷実績 (example)',
    modules: const [TradeShippingModule(), SalesModule(), ItemModule(), SharedMasterModule(), LotPickerModule()],
    entries: const [
      FeatureHostEntry('出荷予定', EntityListDestination('shipplan')),
    ],
    logger: logger,
    // flgtable_lib / theme_lib が使うテーマ側のロガー
    overrides: [themeLoggerProvider.overrideWithValue(logger)],
    themeOf: (ref) => ref.watch(lightThemeProvider),
    darkThemeOf: (ref) => ref.watch(darkThemeProvider),
    themeModeOf: (ref) => ref.watch(themeModeProvider),
  );
}

import 'package:feature_shared/feature_shared.dart';
import 'package:flutter/material.dart';
import 'package:logger_provider/logger_provider.dart';
import 'package:item/item.dart';
import 'package:lot_picker/lot_picker.dart';
import 'package:purchasing/purchasing.dart';
import 'package:sales/sales.dart';
import 'package:shared_master/shared_master.dart';
import 'package:trade_return/trade_return.dart';
import 'package:theme_lib/theme_lib.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final logger = await DefaultLoggerProvider.fromConfig(
    const LoggerProviderConfig(),
  );
  runApp(ExampleApp(logger: logger));
}

/// 返品 を単体で確認するアプリ。本番(pms_app)と同じ配線で、この機能と、操作を足す先の台帳の機能だけを載せる。
/// 操作は、台帳の行を選んで、上部の「操作」メニューから開く。
class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key, required this.logger});

  final ILoggerProvider logger;

  @override
  Widget build(BuildContext context) => FeatureHost(
    title: '返品 (example)',
    modules: const [TradeReturnModule(), SalesModule(), PurchasingModule(), ItemModule(), SharedMasterModule(), LotPickerModule()],
    entries: const [
      FeatureHostEntry('受注', EntityListDestination('order')),
      FeatureHostEntry('発注', EntityListDestination('purchase')),
    ],
    logger: logger,
    // flgtable_lib / theme_lib が使うテーマ側のロガー
    overrides: [themeLoggerProvider.overrideWithValue(logger)],
    themeOf: (ref) => ref.watch(lightThemeProvider),
    darkThemeOf: (ref) => ref.watch(darkThemeProvider),
    themeModeOf: (ref) => ref.watch(themeModeProvider),
  );
}

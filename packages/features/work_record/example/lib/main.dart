import 'package:feature_shared/feature_shared.dart';
import 'package:flutter/material.dart';
import 'package:logger_provider/logger_provider.dart';
import 'package:item/item.dart';
import 'package:organization/organization.dart';
import 'package:production_plan/production_plan.dart';
import 'package:resource/resource.dart';
import 'package:work_record/work_record.dart';
import 'package:theme_lib/theme_lib.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final logger = await DefaultLoggerProvider.fromConfig(
    const LoggerProviderConfig(),
  );
  runApp(ExampleApp(logger: logger));
}

/// 作業実績 を単体で確認するアプリ。本番(pms_app)と同じ配線で、この機能だけを載せる。
/// 参照先が別の機能にある実体は、その機能も一緒に載せて選択肢を引けるようにしている。
class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key, required this.logger});

  final ILoggerProvider logger;

  @override
  Widget build(BuildContext context) => FeatureHost(
    title: '作業実績 (example)',
    modules: const [WorkRecordModule(), ItemModule(), OrganizationModule(), ProductionPlanModule(), ResourceModule()],
    entries: const [FeatureHostEntry('コンテナ', EntityListDestination('container')), FeatureHostEntry('引き当て', EntityListDestination('invapply')), FeatureHostEntry('引き当て予約', EntityListDestination('invreq')), FeatureHostEntry('成績書', EntityListDestination('certificate')), FeatureHostEntry('作業実績', EntityListDestination('workrec')), FeatureHostEntry('ロットの品目経路照会', EntityListDestination('mrpvisiter')), FeatureHostEntry('在庫状況照会', EntityListDestination('stockstatus'))],
    logger: logger,
    // flgtable_lib / theme_lib が使うテーマ側のロガー
    overrides: [themeLoggerProvider.overrideWithValue(logger)],
    themeOf: (ref) => ref.watch(lightThemeProvider),
    darkThemeOf: (ref) => ref.watch(darkThemeProvider),
    themeModeOf: (ref) => ref.watch(themeModeProvider),
  );
}

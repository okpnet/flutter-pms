import 'package:feature_shared/feature_shared.dart';
import 'package:flutter/material.dart';
import 'package:logger_provider/logger_provider.dart';
import 'package:report/report.dart';
import 'package:report/report_api.dart';
import 'package:theme_lib/theme_lib.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final logger = await DefaultLoggerProvider.fromConfig(
    const LoggerProviderConfig(),
  );
  runApp(ExampleApp(logger: logger));
}

/// 帳票の出力を単体で確認するアプリ。本番(pms_app)と同じ配線で、この機能だけを載せる。
///
/// 取得元は組み込みの見本(請求書・バーコードの票)、PDF の保存は OS のダイアログ、フォントは同梱のもの。
/// 使用言語は `feature_shared` の `localeProvider`(既定は日本語)。
class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key, required this.logger});

  final ILoggerProvider logger;

  @override
  Widget build(BuildContext context) => FeatureHost(
    title: '帳票の出力 (example)',
    modules: const [ReportModule()],
    entries: const [FeatureHostEntry('プレビューと印刷', reportDestination)],
    logger: logger,
    overrides: [themeLoggerProvider.overrideWithValue(logger)],
    themeOf: (ref) => ref.watch(lightThemeProvider),
    darkThemeOf: (ref) => ref.watch(darkThemeProvider),
    themeModeOf: (ref) => ref.watch(themeModeProvider),
  );
}

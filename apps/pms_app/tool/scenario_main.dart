// 開発用の起動の入口(シナリオの実動作テスト)。
// PocketBase が無い環境(手元の PostgreSQL + PostGraphile だけ)で、ログイン済みの状態で本物の画面を動かす。
// 本番の認証は変えない(この入口は、アプリの本番のビルドに入らない。tool/ は flutter run -t で指定したときだけ)。
//
// 起動例(JWT は、PostGraphile の鍵で作った短期のもの。Git・ログに入れない):
//   flutter run -d windows -t tool/scenario_main.dart --dart-define=GRAPHQL_URL=http://localhost:5000/graphql \n//     --dart-define=SCENARIO_JWT=<JWT> --dart-define=SCENARIO_STAFF_ID=<担当者の ID> --dart-define=SCENARIO_ADMIN=true
// Project imports:
import 'package:app_core/app_core.dart';
import 'package:backstage/backstage.dart';
import 'package:dashboard_container/dashboard_container_api.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:logger_provider/logger_provider.dart';
import 'package:report/report.dart'
    show reportSettingsAutoSaveProvider, reportSettingsOriginatorProvider;
import 'package:settings_keeper/settings_keeper.dart';
import 'package:user_profile/user_profile.dart' show MyImagePanel;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pms_app/services/services.dart';

import 'package:app_core/app_core_api.dart' show signInDestinationProvider;
import 'package:auth_files/auth_files.dart';
import 'package:auth_files/auth_files_api.dart';
import 'package:current_user/current_user.dart';
import 'package:graphql/client.dart';
import 'package:organization/organization.dart' show staffHistoryLookup;
import 'package:page_mediator_extension/page_mediator_extension.dart';
import 'package:pms_app/contents/_splash/_splash.dart';
import 'package:pms_app/imports.dart';
import 'package:pms_app/services/session/pocketbase_user_identity.dart' show userIdentitySourceProvider;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // 準備(裏設定・ログ・接続先)の間も、最初のフレームから読み込み中を表示する
  runApp(const BootSplash());
  await yieldToFrame();
  // 裏設定の材料を読む(アセット・保管庫・起動時の値)。値の優先順位は 起動時の指定 > 裏設定 > 既定値。
  // 接続先・ログのレベルは起動時に使うので、ここで決める(保存した変更は再起動で反映される)
  var backstage = await loadBackstageForStartup();
  final values = backstage.values;
  final logger = await createLoggerWithLevel(
    'assets/logger_config.json',
    values.logLevel,
  );
  backstage = backstage.withStore(SecureBackstageStore(logger: logger));
  final pocketbase = await pocketbaseOverrides(
    logger,
    url: values.pocketbaseUrl ?? '',
  );
  runApp(
    ProviderScope(
      overrides: [
        loggerProvider.overrideWithValue(logger),
        commandBusProvider.overrideWith(createFeatureCommandBus),
        //ページ用の拡張(メンテナンス・認証のセッション確認)とダッシュボードの件数の元
        ...backstageOverrides(backstage),
        // 認証の差し替えは scenarioOverrides()(本番の sessionOverrides は、セッション確認を二重に上書きするため使わない)
        authModeProvider.overrideWithValue(AuthMode.server),
        signInDestinationProvider.overrideWithValue(const LoginDestination()),
        ...dashboardOverrides(),
        //ログインユーザーの表示(名前・所属・顔写真)
        ...userSummaryOverrides(),
        //マニュアル(Wiki)の編集権限(管理者だけ)
        ...manualOverrides(),
        ...approvalOverrides(),
        ...announcementOverrides(),
        //金額の通貨の表示(設定の currency。無ければ日本円)
        ...moneyOverrides(),
        ...exchangeOverrides(),
        //帳票(レポートマスタ)の管理(画面の標準にする)は管理者だけ
        ...reportOverrides(),
        ...simulationOverrides(),
        ...mrpOverrides(),
        ...barcodeOverrides(),
        //ファイルの項目の出し入れ(PocketBase の共有ファイル)
        entityFileTransferProvider.overrideWith(PocketBaseEntityFileTransfer.new),
        //画面の取得元(GRAPHQL_URL を指定したときだけ GraphQL 版)
        ...appFeatureOverrides(),
        //PocketBase への接続(POCKETBASE_URL を指定したときだけ)
        ...pocketbase,
        ...scenarioOverrides(),
        //使用言語は実行環境(OS)に従う。設定画面で変更できる
        localeProvider.overrideWith(SystemLocaleNotifier.new),
        themeLoggerProvider.overrideWithValue(logger),
        //画面の見出しに入れるアプリの名前は、使用言語に合わせる
        appNameProvider.overrideWith(
          (ref) => ref.watch(appCoreStringsProvider).app.title,
        ),
        //設定画面のユーザーの画像(変更できるかは裏設定の isChangeUserImage)
        userImageSlotProvider.overrideWithValue((_) => const MyImagePanel()),
        //設定の保存先は shared_preferences
        settingsStorageProvider.overrideWithValue(
          SharedPreferencesSettingsStorage(SharedPreferencesAsync()),
        ),
      ],
      child: const AppMain(),
    ),
  );
}

class AppMain extends ConsumerStatefulWidget {
  const AppMain({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => _AppMain();
}

class _AppMain extends ConsumerState {
  bool isInitialized = false;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    await yieldToFrame();
    //追加のテーマ(ocean・forest。theme_lib の外部のJSONファイル)を取り込む。保存した設定にテーマの選択が
    //あるので、設定の復元より前に行う。取り込めないテーマがあっても起動は止めず、ログに残す
    final themeFailures = await ref
        .read(themeManagerProvider.notifier)
        .importAssets(ThemeAssets.all);
    for (final failure in themeFailures) {
      ref.read(loggerProvider).error('[pms_app] テーマを取り込めませんでした: $failure');
    }
    //裏設定(暗号化した設定ファイル)で追加したテーマ。取り込めないものがあっても起動は止めず、ログに残す
    for (final theme in ref.read(backstageValuesProvider).themes) {
      try {
        ref.read(themeManagerProvider.notifier).importJson(theme, activate: false);
      } catch (e) {
        ref.read(loggerProvider).error('[pms_app] 裏設定のテーマを取り込めませんでした: $e');
      }
    }
    await yieldToFrame();
    //保存した設定(言語・サイドバー・テーマ・ユーザー)を復元してから、変更の保存を始める
    await ref
        .read(settingsKeeperProvider)
        .restore(ref.read(userSettingsOriginatorProvider));
    ref.read(userSettingsAutoSaveProvider);
    //帳票のダイレクト印刷のプリンタの指定(アプリの指定)も、同じ保存先に保存・復元する
    await ref
        .read(settingsKeeperProvider)
        .restore(ref.read(reportSettingsOriginatorProvider));
    ref.read(reportSettingsAutoSaveProvider);
    //ログインしたユーザーごとに、ダッシュボードの配置を読み出す(ユーザーの変更で読み直す)
    ref.read(userDashboardProvider);
    await yieldToFrame();
    //ダッシュボードの配置を復元する。保存が無いときは初期の配置にする
    final dashboard = ref.read(dashboardContainersProvider.notifier);
    if (!await dashboard.restore()) {
      await dashboard.replace(defaultDashboardLayout());
    }
    await yieldToFrame();
    await ref.read(mockCoreServiceProvider.future);
    setState(() => isInitialized = true);
  }

  @override
  Widget build(BuildContext context) {
    debugPrint('main_widget');

    return isInitialized
        ? MaterialApp.router(
            routerConfig: ref.read(rootRouterProvider),
            //長時間の処理(資材所要計算など)の間は、メニューを含む画面全体の操作と戻る操作を無効にする
            builder: (context, child) =>
                BusyScope(child: child ?? const SizedBox.shrink()),
            theme: ref.watch(lightThemeProvider),
            darkTheme: ref.watch(darkThemeProvider),
            themeMode: ref.watch(themeModeProvider),
            // 日付の選択・標準の部品の文字を、使用言語(設定)にする
            locale: ref.watch(localeProvider),
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            supportedLocales: const [Locale('ja'), Locale('en')],
          )
        : const StartSplashScreen();
  }
}

const _scenarioJwt = String.fromEnvironment('SCENARIO_JWT');
const _scenarioStaffId = String.fromEnvironment('SCENARIO_STAFF_ID');
const _scenarioAdmin = bool.fromEnvironment('SCENARIO_ADMIN');

/// ログイン済み(固定の担当者・固定の JWT)として動かす差し替え。
List<Override> scenarioOverrides() => [
  graphqlTokenProvider.overrideWith(_ScenarioToken.new),
  // 通信の様子を標準出力へ出す(固定の JWT)。
  graphqlClientProvider.overrideWith((ref) {
    final link = AuthLink(getToken: () async => 'Bearer $_scenarioJwt')
        .concat(_LogLink())
        .concat(HttpLink(const String.fromEnvironment('GRAPHQL_URL')));
    return GraphQLClient(link: link, cache: GraphQLCache());
  }),
  // 更新者(PocketBase を使わないので、本番の差し込みは null になる)。担当者の履歴の ID は、最新の履歴を引く。
  currentUserHolderProvider.overrideWith((ref) {
    final client = ref.watch(graphqlClientProvider)!;
    return CurrentUserHolder(
      identity: ref.watch(userIdentitySourceProvider),
      lookupHistory: staffHistoryLookup(client),
      languageCode: () => ref.read(localeProvider).languageCode,
    );
  }),
  userIdentitySourceProvider.overrideWithValue(
    const _ScenarioIdentity(),
  ),
  pageSessionMediatorProvider.overrideWithValue(const _ScenarioSession()),
  // サイドバー・ユーザー表示は、ユーザーがいるときだけ出る
  userSummaryProvider.overrideWith(
    () => UserSummaryNotifier(const UserSummary(name: 'シナリオ担当(管理者)', role: 'ADMIN')),
  ),
];

class _ScenarioToken extends GraphqlTokenNotifier {
  @override
  String? build() => _scenarioJwt;
}

class _ScenarioIdentity implements IUserIdentitySource {
  const _ScenarioIdentity();
  @override
  UserIdentity? get current => const UserIdentity(staffId: _scenarioStaffId, isAdmin: _scenarioAdmin);
}

class _ScenarioSession implements IPageSessionMediator {
  const _ScenarioSession();
  @override
  Future<PageSessionStatus> check() async => PageSessionStatus.valid;
  @override
  Future<PageSessionStatus> refresh() async => PageSessionStatus.valid;
  @override
  Map<String, Object?> toJson() => {'type': 'ScenarioSession'};
}

class _LogLink extends Link {
  @override
  Stream<Response> request(Request request, [NextLink? forward]) {
    final name = request.operation.operationName;
    debugPrint('[gql] -> $name');
    return forward!(request).map((r) {
      debugPrint('[gql] <- $name errors=${r.errors?.map((e) => e.message).toList()}');
      return r;
    }).handleError((Object e) {
      debugPrint('[gql] !! $name $e');
      throw e;
    });
  }
}

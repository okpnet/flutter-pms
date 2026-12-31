import 'package:access_control/access_control.dart';
import 'package:announcement/announcement.dart';
import 'package:app_core/app_core.dart';
import 'package:approval/approval.dart';
import 'package:auth_files/auth_files.dart';
import 'package:backstage/backstage.dart';
import 'package:barcode_entry/barcode_entry.dart';
import 'package:cost/cost.dart';
import 'package:dashboard_container/dashboard_container_api.dart'
    show
        GraphLocale,
        IGraphSource,
        IMetricSource,
        graphSourcesProvider,
        metricSourcesProvider;
import 'package:document_settings/document_settings.dart';
import 'package:entity_screens/entity_screens.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:item/item.dart';
import 'package:logger_provider/logger_provider.dart' show loggerProvider;
import 'package:lot_picker/lot_picker.dart';
import 'package:maintenance/maintenance.dart';
import 'package:manual/manual.dart';
import 'package:organization/organization.dart';
import 'package:plan_change/plan_change.dart';
import 'package:pms_graphql/pms_graphql.dart' show AuditUserSource;
import 'package:production_plan/production_plan.dart';
import 'package:production_process/production_process.dart';
import 'package:purchasing/purchasing.dart';
import 'package:quality/quality.dart';
import 'package:quality_common/quality_common.dart';
import 'package:quality_document/quality_document.dart';
import 'package:report/report.dart';
import 'package:resource/resource.dart';
import 'package:sales/sales.dart';
import 'package:shared_master/shared_master.dart';
import 'package:simulation/simulation.dart';
import 'package:system/system.dart';
import 'package:trade_return/trade_return.dart';
import 'package:trade_shipping/trade_shipping.dart';
import 'package:trade_supply/trade_supply.dart';
import 'package:user_profile/user_profile.dart';
import 'package:work_record/work_record.dart';
import 'package:graphql/client.dart' show GraphQLClient;
import 'package:organization/organization_api.dart';
import 'package:plan_change/plan_change_api.dart';
import 'package:production_plan/production_plan_api.dart';
import 'package:purchasing/purchasing_api.dart';
import 'package:quality/quality_api.dart';
import 'package:resource/resource_api.dart';
import 'package:sales/sales_api.dart';

import '../../imports.dart';
import '../announcement/announcement_overrides.dart';
import '../approval/approval_overrides.dart';
import '../barcode/barcode_overrides.dart';
import '../exchange/exchange_overrides.dart';
import '../graphql/graphql_overrides.dart';
import '../manual/manual_overrides.dart';
import '../money/money_overrides.dart';
import '../mrp/mrp_overrides.dart';
import '../report/report_overrides.dart';
import '../simulation/simulation_overrides.dart';

/// 取得元(GraphQL 版)を作るときに、機能へ渡す材料。
class RepositoryContext {
  const RepositoryContext({
    required this.client,
    required this.auditUser,
    required this.fileTransfer,
  });

  final GraphQLClient client;
  final AuditUserSource? auditUser;
  final IEntityFileTransfer fileTransfer;
}

/// アプリに組み込む機能(ライブラリ)1 つ分の、アプリとの接続のすべて。
///
/// 機能の追加・削除は、この 1 か所([allAppFeatures])で決める。機能ごとの、画面のモジュール([module])・
/// 取得元(GraphQL 版。[repositories])・アプリが差し込む Riverpod の上書き([overrides])は、必ずここに集める
/// (アプリの別の場所に、機能の名前を書かない)。
///
/// 外す手段は、**ビルド時の指定**だけ(`--dart-define=PMS_EXCLUDE_FEATURES=report,simulation`。[excludedFeatureIds])。
/// 画面・DB・設定のどこにも出さないため、アプリを使うユーザー・管理者には見えない(購入した機能の構成は、
/// ビルドで決まる)。[required] の機能は、外せない(指定しても無視する)。
///
/// パターン: Registry(機能の登録簿)+ Strategy(機能ごとの取得元・上書きの組み立て)
class AppFeature {
  const AppFeature(
    this.id,
    this.module, {
    this.required = false,
    this.standalone = false,
    this.repositories,
    this.overrides = const [],
    this.metricSources,
    this.graphSources,
  });

  /// 機能の識別子(パッケージ名。外す指定に使う)。
  final String id;

  final FeatureModule module;

  /// 外せない機能(起動・ログイン・メンテナンス・裏設定・照会の枠)。
  final bool required;

  /// アプリの枠(ShellRoute)の外に置く機能(ログイン前・メンテナンス・裏設定)。
  final bool standalone;

  /// 取得元(GraphQL 版)。接続先(`GRAPHQL_URL`)があるときだけ使う。
  final List<IEntityRepository> Function(RepositoryContext context)?
  repositories;

  /// この機能のためにアプリが差し込む Riverpod の上書き。
  final List<Override> overrides;

  /// ダッシュボードの集計値の元(GraphQL に接続するときだけ。外すと、その元は出なくなる)。
  final List<IMetricSource> Function(GraphQLClient client)? metricSources;

  /// ダッシュボードのグラフの元(GraphQL に接続するときだけ。文字は使用言語に合わせる)。
  final List<IGraphSource> Function(GraphQLClient client, GraphLocale locale)?
  graphSources;
}

/// ビルド時に外す機能の識別子(`--dart-define=PMS_EXCLUDE_FEATURES=a,b`)。
const _excludeRaw = String.fromEnvironment('PMS_EXCLUDE_FEATURES');

/// [_excludeRaw] を分けた集合。
final Set<String> excludedFeatureIds = {
  for (final id in _excludeRaw.split(','))
    if (id.trim().isNotEmpty) id.trim(),
};

/// [all] から [excluded] の機能を外す([AppFeature.required] は外さない)。並びは変えない。
List<AppFeature> selectFeatures(List<AppFeature> all, Set<String> excluded) => [
  for (final f in all)
    if (f.required || !excluded.contains(f.id)) f,
];

/// いま組み込まれている機能(ビルド時の指定を反映)。
final List<AppFeature> enabledAppFeatures = selectFeatures(
  allAppFeatures,
  excludedFeatureIds,
);

/// 枠(ShellRoute)の中の機能のモジュール。並び順がサイドバーのグループの並び順になる。
List<FeatureModule> framedModulesOf(List<AppFeature> features) => [
  for (final f in features)
    if (!f.standalone) f.module,
];

/// 枠の外の機能のモジュール(メンテナンス・裏設定・ログイン前)。
List<FeatureModule> standaloneModulesOf(List<AppFeature> features) => [
  for (final f in features)
    if (f.standalone) f.module,
];

/// 取得元(GraphQL 版)を、組み込まれている機能から集める。接続先が無いとき(`client` が null)は空。
List<IEntityRepository> repositoriesOf(
  List<AppFeature> features,
  RepositoryContext? context,
) => context == null
    ? const []
    : [
        for (final f in features)
          if (f.repositories != null) ...f.repositories!(context),
      ];

/// アプリが差し込む上書きのうち、機能ごとのもの(取得元を含む)。
List<Override> appFeatureOverrides({List<AppFeature>? features}) {
  final enabled = features ?? enabledAppFeatures;
  return [
    for (final f in enabled) ...f.overrides,
    // ダッシュボードの集計値・グラフの元は、組み込まれている機能が出したものを集める
    metricSourcesProvider.overrideWith((ref) {
      final client = ref.watch(graphqlClientProvider);
      if (client == null) return const [];
      return [
        for (final f in enabled)
          if (f.metricSources != null) ...f.metricSources!(client),
      ];
    }),
    graphSourcesProvider.overrideWith((ref) {
      final client = ref.watch(graphqlClientProvider);
      if (client == null) return const [];
      final locale = GraphLocale(ref.watch(localeProvider).languageCode);
      return [
        for (final f in enabled)
          if (f.graphSources != null) ...f.graphSources!(client, locale),
      ];
    }),
    // 取得元を GraphQL 版にする(接続先が無いときは、サンプルのまま)
    entityRepositoryOverridesProvider.overrideWith((ref) {
      final client = ref.watch(graphqlClientProvider);
      if (client == null) return const [];
      return repositoriesOf(
        enabled,
        RepositoryContext(
          client: client,
          auditUser: ref.watch(auditUserProvider),
          fileTransfer: ref.watch(entityFileTransferProvider),
        ),
      );
    }),
  ];
}

/// ログインできるアプリ全体の機能。並び順がサイドバーのグループの並び順になる(枠の外の機能は別の並び)。
final List<AppFeature> allAppFeatures = [
  // ---- 枠(ShellRoute)の外 ----
  const AppFeature(
    'maintenance',
    MaintenanceModule(),
    required: true,
    standalone: true,
  ),
  // 裏設定(ログインページの特定の入口からだけ入れる)
  const AppFeature(
    'backstage',
    BackstageModule(),
    required: true,
    standalone: true,
  ),
  // ログイン前の画面(ログイン・登録申請・再設定・コード入力)
  const AppFeature(
    'auth_files_entry',
    AuthFilesModule(includeFramed: false),
    required: true,
    standalone: true,
  ),

  // ---- 枠の中 ----
  const AppFeature('app_core', AppCoreModule(), required: true),
  AppFeature(
    'organization',
    const OrganizationModule(),
    repositories: (c) => organizationRepositories(
      c.client,
      auditUser: c.auditUser,
      fileTransfer: c.fileTransfer,
    ),
    metricSources: (client) => [staffCountMetricSource(client)],
    graphSources: organizationGraphSources,
    overrides: [
      // ログインユーザーの名前と所属: ログインの直後に、担当者のモデル(userDisplayLookup。GraphQL)から引く。
      // GraphQL に接続しないとき・引けないとき(通信の失敗など)は、認証サーバーの氏名(無ければユーザーID)だけにする
      userSummaryResolverProvider.overrideWith((ref) {
        final client = ref.watch(graphqlClientProvider);
        final lookup = client == null ? null : userDisplayLookup(client);
        return (request) async {
          final base = request.name.isNotEmpty
              ? request.name
              : request.username;
          if (lookup == null) return UserSummary(name: base);
          try {
            final d = await lookup(request.staffId);
            return UserSummary(
              name: d.name.isNotEmpty ? d.name : base,
              role: d.department,
            );
          } catch (e, st) {
            ref
                .read(loggerProvider)
                .warn('[pms_app] 担当者の氏名・所属を引けませんでした', ex: e, trace: st);
            return UserSummary(name: base);
          }
        };
      }),
      // 標準の承認パターン(会社情報の「承認」)と承認の段。接続先が無いときはメモリ上
      approvalDefaultsGatewayProvider.overrideWith((ref) {
        final client = ref.watch(graphqlClientProvider);
        if (client == null) return InMemoryApprovalDefaultsGateway();
        return GraphqlApprovalDefaultsGateway(
          client,
          auditUser: ref.watch(auditUserProvider),
        );
      }),
      approvalStepsGatewayProvider.overrideWith((ref) {
        final client = ref.watch(graphqlClientProvider);
        if (client == null) return InMemoryApprovalStepsGateway();
        return GraphqlApprovalStepsGateway(
          client,
          auditUser: ref.watch(auditUserProvider),
        );
      }),
    ],
  ),
  AppFeature(
    'item',
    const ItemModule(),
    repositories: (c) => itemRepositories(c.client, auditUser: c.auditUser),
  ),
  AppFeature(
    'resource',
    const ResourceModule(),
    repositories: (c) => resourceRepositories(
      c.client,
      auditUser: c.auditUser,
      fileTransfer: c.fileTransfer,
    ),
    metricSources: resourceMetricSources,
  ),
  AppFeature(
    'sales',
    const SalesModule(),
    repositories: (c) => salesRepositories(c.client, auditUser: c.auditUser),
    metricSources: salesMetricSources,
    graphSources: salesGraphSources,
  ),
  AppFeature(
    'purchasing',
    const PurchasingModule(),
    repositories: (c) =>
        purchasingRepositories(c.client, auditUser: c.auditUser),
    metricSources: purchasingMetricSources,
    graphSources: purchasingGraphSources,
  ),
  AppFeature(
    'production_plan',
    const ProductionPlanModule(),
    repositories: (c) =>
        productionPlanRepositories(c.client, auditUser: c.auditUser),
    metricSources: productionPlanMetricSources,
    graphSources: productionPlanGraphSources,
    overrides: mrpOverrides(),
  ),
  AppFeature(
    'plan_change',
    const PlanChangeModule(),
    repositories: (c) => planChangeRepositories(c.client),
    graphSources: planChangeGraphSources,
  ),
  // 返品・出荷実績・支給(受注明細・発注明細などの行の操作。外すと、操作は出なくなる)
  AppFeature(
    'trade_return',
    const TradeReturnModule(),
    repositories: (c) => tradeReturnRepositories(c.client),
  ),
  AppFeature(
    'trade_shipping',
    const TradeShippingModule(),
    repositories: (c) => tradeShippingRepositories(c.client),
  ),
  AppFeature(
    'trade_supply',
    const TradeSupplyModule(),
    repositories: (c) => tradeSupplyRepositories(c.client),
  ),
  AppFeature(
    'lot_picker',
    const LotPickerModule(),
    repositories: (c) => lotPickerRepositories(c.client),
  ),
  // 原価(読み取り専用。メニューは品目・作業実績のグループに並ぶ)
  AppFeature(
    'cost',
    const CostModule(),
    repositories: (c) => costRepositories(c.client),
  ),
  AppFeature(
    'production_process',
    const ProductionProcessModule(),
    repositories: (c) => productionProcessRepositories(c.client),
  ),
  AppFeature(
    'work_record',
    const WorkRecordModule(),
    repositories: (c) => workRecordRepositories(c.client),
    overrides: [
      // 実績登録(開始・終了は DB 関数)。接続先が無いときはサンプル
      workRegisterGatewayProvider.overrideWith((ref) {
        final client = ref.watch(graphqlClientProvider);
        if (client == null) return InMemoryWorkRegisterGateway();
        return GraphqlWorkRegisterGateway(
          client,
          auditUser: ref.watch(auditUserProvider),
        );
      }),
    ],
  ),
  AppFeature(
    'barcode_entry',
    const BarcodeEntryModule(),
    overrides: barcodeOverrides(),
  ),
  AppFeature(
    'quality',
    const QualityModule(),
    repositories: (c) => qualityRepositories(
      c.client,
      auditUser: c.auditUser,
      fileTransfer: c.fileTransfer,
    ),
    graphSources: (client, locale) => [
      ...complaintGraphSources(client, locale),
      ...rateGraphSources(client, locale),
    ],
    overrides: [
      // 監査計画・異常の登録・監査の通知・監査の実施。接続先が無いときはメモリ上
      auditPlanGatewayProvider.overrideWith((ref) {
        final client = ref.watch(graphqlClientProvider);
        if (client == null) return sampleAuditPlanGateway();
        return GraphqlAuditPlanGateway(
          client,
          auditUser: ref.watch(auditUserProvider),
        );
      }),
      complaintRegisterGatewayProvider.overrideWith((ref) {
        final client = ref.watch(graphqlClientProvider);
        if (client == null) return InMemoryComplaintRegisterGateway();
        return GraphqlComplaintRegisterGateway(
          client,
          auditUser: ref.watch(auditUserProvider),
        );
      }),
      auditNoticeSourceProvider.overrideWith((ref) {
        final client = ref.watch(graphqlClientProvider);
        if (client == null) return InMemoryAuditNoticeSource();
        return GraphqlAuditNoticeSource(
          client,
          auditUser: ref.watch(auditUserProvider),
        );
      }),
      auditRunGatewayProvider.overrideWith((ref) {
        final client = ref.watch(graphqlClientProvider);
        if (client == null) return sampleAuditRunGateway();
        return GraphqlAuditRunGateway(
          client,
          auditUser: ref.watch(auditUserProvider),
        );
      }),
    ],
  ),
  AppFeature(
    'quality_common',
    const QualityCommonModule(),
    repositories: (c) =>
        qualityCommonRepositories(c.client, auditUser: c.auditUser),
  ),
  AppFeature('manual', const ManualModule(), overrides: manualOverrides()),
  AppFeature(
    'quality_document',
    const QualityDocumentModule(),
    repositories: (c) => qualityDocumentRepositories(
      c.client,
      auditUser: c.auditUser,
      fileTransfer: c.fileTransfer,
    ),
  ),
  const AppFeature('document_settings', DocumentSettingsModule()),
  AppFeature(
    'shared_master',
    const SharedMasterModule(),
    repositories: (c) =>
        sharedMasterRepositories(c.client, auditUser: c.auditUser),
  ),
  AppFeature(
    'system',
    const SystemModule(),
    repositories: (c) => systemRepositories(c.client, auditUser: c.auditUser),
    overrides: [
      // 金額の通貨の表示(設定の currency。無ければ日本円)と、為替レートの設定
      ...moneyOverrides(),
      ...exchangeOverrides(),
      // 新規登録の初期値: 利害関係者の取引の通貨は、基準通貨(info_app)。DB の既定値では入れない(NULL を許さないため)
      entityNewDefaultsProvider.overrideWith((ref, entityKey) async {
        if (entityKey != 'stakeholder') return const {};
        final client = ref.watch(graphqlClientProvider);
        if (client == null) return const {};
        final id = await baseCurrencyId(client);
        return id == null ? const {} : {'mstr_currency_id': id};
      }),
    ],
  ),
  AppFeature(
    'access_control',
    const AccessControlModule(),
    repositories: (c) => accessControlRepositories(c.client),
  ),
  // 共有ファイル・管理者の画面(ログイン前の画面は 'auth_files_entry')
  const AppFeature(
    'auth_files',
    AuthFilesModule(includeEntry: false),
    required: true,
  ),
  // ユーザー情報の表示(自分のイメージ)
  AppFeature(
    'user_profile',
    const UserProfileModule(),
    // ログインユーザーの顔写真(取得中・取得できないときは写真なし)
    overrides: [
      userPhotoProvider.overrideWith(
        (ref) => ref.watch(userAvatarProvider).value?.image,
      ),
    ],
  ),
  // 通知(入口はダッシュボードの未読通知)
  AppFeature(
    'announcement',
    const AnnouncementModule(),
    overrides: announcementOverrides(),
  ),
  // 帳票の出力(MVVM の機能。メニューは「帳票」のグループ)
  AppFeature('report', const ReportModule(), overrides: reportOverrides()),
  // 生産シミュレーション(納期の調整・MRP の事前検証。MVVM の機能)
  AppFeature(
    'simulation',
    const SimulationModule(),
    overrides: simulationOverrides(),
  ),
  // 承認一覧(各メニューのグループの末尾に並ぶよう、最後に置く)
  AppFeature(
    'approval',
    const ApprovalModule(),
    overrides: approvalOverrides(),
  ),
  // 照会(閲覧のみの台帳を、メニューのグループごとにタブで 1 画面にまとめる)
  const AppFeature('inquiry', InquiryFeatureModule(), required: true),
];

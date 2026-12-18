import 'package:feature_shared/feature_shared.dart' show userSummaryProvider;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:simulation/simulation.dart'
    show
        GraphqlSimulationGateway,
        SampleSimulationGateway,
        demoSimulationCustomers,
        demoSimulationSnapshot,
        simulationCanManageProvider,
        simulationGatewayProvider;

import '../graphql/graphql_overrides.dart'
    show auditUserProvider, graphqlClientProvider, pocketbaseEnabledProvider;
import '../session/pocketbase_user_identity.dart';

/// 生産シミュレーションの取得元を、アプリの接続先と権限で差し込む。
///
/// - 取得元: GraphQL に接続するとき、DB の関数(`simulation_snapshot`・`sim_mrp_preview`・`sim_save`・
///   `quotation_register`・`quotation_to_order`)と、設定(`info_app.settings` の `simulation`)を使う。
///   設定の書き込みは更新者つき。接続しないときは、メモリ上の見本の条件(画面の確認用)。
///   MRP の事前検証は、受注の件数に応じて時間がかかる(全受注で 100 件 ≒ 5 秒)ため、クライアントの待ち時間の上限に注意する。
/// - 設定の書き換え: 管理者だけ(DB も、`info_app.settings` の変更を管理者だけに限る。`ADM01`)。
///   PocketBase に接続しない環境(判定する元が無い)は、できる(画面の確認用)。
List<Override> simulationOverrides() => [
  simulationGatewayProvider.overrideWith((ref) {
    final client = ref.watch(graphqlClientProvider);
    if (client == null) return SampleSimulationGateway(demoSimulationSnapshot(), customers: demoSimulationCustomers);
    return GraphqlSimulationGateway(client, auditUser: ref.watch(auditUserProvider));
  }),
  simulationCanManageProvider.overrideWith((ref) {
    ref.watch(userSummaryProvider);
    if (!ref.read(pocketbaseEnabledProvider)) return true;
    return ref.read(userIdentitySourceProvider).current?.isAdmin ?? false;
  }),
];

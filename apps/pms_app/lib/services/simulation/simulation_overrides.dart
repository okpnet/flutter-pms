import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:simulation/simulation.dart'
    show
        GraphqlSimulationGateway,
        SampleSimulationGateway,
        demoSimulationSnapshot,
        simulationGatewayProvider;

import '../graphql/graphql_overrides.dart' show graphqlClientProvider;

/// 生産シミュレーションの取得元を、アプリの接続先で差し込む。
///
/// GraphQL に接続するとき、DB の関数(`simulation_snapshot`・`sim_mrp_preview`)を使う。接続しないときは、
/// メモリ上の見本の条件(画面の確認用)。MRP の事前検証は、受注の件数に応じて時間がかかる
/// (全受注で 100 件 ≒ 5 秒)ため、クライアントの待ち時間の上限に注意する。
List<Override> simulationOverrides() => [
  simulationGatewayProvider.overrideWith((ref) {
    final client = ref.watch(graphqlClientProvider);
    if (client == null) return SampleSimulationGateway(demoSimulationSnapshot());
    return GraphqlSimulationGateway(client);
  }),
];

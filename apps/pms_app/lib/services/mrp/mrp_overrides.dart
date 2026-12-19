import 'package:feature_shared/feature_shared.dart' show userSummaryProvider;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:production_plan/production_plan.dart'
    show GraphqlMrpGateway, UnavailableMrpGateway, mrpGatewayProvider, mrpStaffIdProvider;

import '../graphql/graphql_overrides.dart' show graphqlClientProvider;
import '../session/pocketbase_user_identity.dart';

/// 資材所要計算(MRP)の窓口を、アプリの接続先とログイン中の担当者で差し込む。
///
/// - 窓口: GraphQL に接続するときは DB の関数 `mrp_execute`(`GraphqlMrpGateway`)。接続しないときは、
///   既定のまま(実体なし。画面は失敗として出す)。品目名の言語は、言語コード `ja` の ID を最初の 1 回だけ引く。
/// - 実行者: ログイン中の担当者の ID(`p_staff_id`)。ログインしていないときは空(DB が JWT の担当者を使う)。
List<Override> mrpOverrides() => [
  mrpGatewayProvider.overrideWith((ref) {
    final client = ref.watch(graphqlClientProvider);
    if (client == null) return const UnavailableMrpGateway();
    return GraphqlMrpGateway(client: client);
  }),
  mrpStaffIdProvider.overrideWith((ref) {
    ref.watch(userSummaryProvider);
    return ref.read(userIdentitySourceProvider).current?.staffId ?? '';
  }),
];

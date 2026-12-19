import 'package:barcode_entry/barcode_entry.dart' show GraphqlScanGateway, InMemoryScanGateway, scanGatewayProvider;
import 'package:barcode_entry_model/scan_client.dart' show ScanClient;
import 'package:feature_shared/feature_shared.dart' show userSummaryProvider;
import 'package:flutter_riverpod/misc.dart' show Override;

import '../graphql/graphql_overrides.dart' show graphqlClientProvider;
import '../session/pocketbase_user_identity.dart';

/// バーコード実績登録の取得元を、アプリの接続先とログイン中の担当者で差し込む。
///
/// - 取得元: GraphQL に接続するときは `GraphqlScanGateway`(`ScanClient`。名称の言語は言語コード `ja` の ID を最初の 1 回だけ引く)。
///   接続しないときは、既定のメモリ上のサンプルのまま。
/// - 担当者: ログイン中の担当者の ID(登録の担当者)。
List<Override> barcodeOverrides() => [
  scanGatewayProvider.overrideWith((ref) {
    final client = ref.watch(graphqlClientProvider);
    ref.watch(userSummaryProvider);
    final staffId = ref.read(userIdentitySourceProvider).current?.staffId;
    if (client == null) return InMemoryScanGateway();
    return GraphqlScanGateway(client: ScanClient(client: client), staffId: staffId);
  }),
];

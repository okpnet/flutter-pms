import 'dart:convert';

import 'package:feature_shared/feature_shared.dart' show entityReportEnabledProvider, userSummaryProvider;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:pbapi/pbapi.dart' show sharedFileServiceProvider;
import 'package:report/report.dart'
    show
        GraphqlReportMasterGateway,
        InMemoryReportMasterGateway,
        reportCanManageProvider,
        reportMasterGatewayProvider;

import '../graphql/graphql_overrides.dart'
    show graphqlClientProvider, pocketbaseEnabledProvider;
import '../session/pocketbase_user_identity.dart';

/// 帳票(レポートマスタ)を、アプリの接続先と権限で差し込む。
///
/// - 窓口: GraphQL に接続するとき、DB(`v_report_for_screen`・`report_set_default`)と、帳票の定義(JSON)のファイル
///   (実体は PocketBase の共有ファイル)を使う。接続しないときは、メモリ上の空(画面の標準は同梱の標準だけ)。
/// - 管理(画面の標準にする): 管理者だけ(DB は、レポートマスタの登録・更新を管理者だけに限る。`trg_00_admin_only_report`)。
///   PocketBase に接続しない環境(判定する元が無い)は、できる(画面の確認用)。
List<Override> reportOverrides() => [
  // 台帳(実体の一覧)の見出しに「帳票」ボタンを出す(アクセスパス `/e/<実体のキー>` のレポートマスタ)
  entityReportEnabledProvider.overrideWithValue(true),
  reportMasterGatewayProvider.overrideWith((ref) {
    final client = ref.watch(graphqlClientProvider);
    if (client == null) return InMemoryReportMasterGateway();
    return GraphqlReportMasterGateway(
      client: client,
      readFile: (fileId) async {
        final downloaded = await ref
            .read(sharedFileServiceProvider)
            .download(fileId);
        return downloaded == null ? null : utf8.decode(downloaded.bytes);
      },
    );
  }),
  reportCanManageProvider.overrideWith((ref) {
    ref.watch(userSummaryProvider);
    if (!ref.read(pocketbaseEnabledProvider)) return true;
    return ref.read(userIdentitySourceProvider).current?.isAdmin ?? false;
  }),
];

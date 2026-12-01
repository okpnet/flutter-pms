import 'package:feature_shared/feature_shared.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:report/report.dart' show reportCanManageProvider;

import '../graphql/graphql_overrides.dart' show pocketbaseEnabledProvider;
import '../session/pocketbase_user_identity.dart';

/// 帳票(レポートマスタ)の管理(画面の標準にする)を、アプリの権限で差し込む。
///
/// できるのは管理者だけ(DB は、レポートマスタの登録・更新を管理者だけに限る。`trg_00_admin_only_report`)。
/// PocketBase に接続しない環境(判定する元が無い)は、できる(画面の確認用)。
List<Override> reportOverrides() => [
  reportCanManageProvider.overrideWith((ref) {
    ref.watch(userSummaryProvider);
    if (!ref.read(pocketbaseEnabledProvider)) return true;
    return ref.read(userIdentitySourceProvider).current?.isAdmin ?? false;
  }),
];

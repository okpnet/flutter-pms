import 'package:auth_files/auth_files_api.dart' show LogoutDestination;
import 'package:feature_shared/feature_shared.dart'
    show commandBusProvider, localeProvider;
import 'package:current_user/current_user.dart';
import 'package:backstage/backstage.dart' show backstageBootProvider;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:graphql/client.dart';
import 'package:pbapi/pbapi.dart';
import 'package:pms_graphql/pms_graphql.dart'
    show AuditUser, AuditUserSource, SessionUnavailableException;
import 'package:organization/organization.dart' show staffHistoryLookup;

import '../pocketbase/pocketbase_overrides.dart';
import '../session/pocketbase_user_identity.dart';
import '../router/root_router.dart' show rootRouterProvider;
import 'package:page_mediator_extension/page_mediator_extension.dart';

/// GraphQL(PostGraphile)のエンドポイント。`--dart-define=GRAPHQL_URL=http://.../graphql` で指定する。
/// 未指定のときは、サンプル(メモリ上)の取得元のまま動く。
const graphqlUrl = String.fromEnvironment('GRAPHQL_URL');

/// ログインユーザーの GraphQL 用 JWT(PocketBase の `/api/app/graphql-token`)。
/// ログインできたら [GraphqlTokenNotifier.set] で保存し、ログアウトで消す。期限(既定15分)の前に取り直す。
/// 通信のたびに読むので、更新すれば次の通信から反映される。
final graphqlTokenProvider = NotifierProvider<GraphqlTokenNotifier, String?>(
  GraphqlTokenNotifier.new,
);

class GraphqlTokenNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void set(String? token) => state = token;
}

/// GraphQL の通信ごとに付ける認証ヘッダー(`Authorization`)の値を返す。
///
/// [pocketbaseUrl] が指定されているときは、PocketBase のセッション(`pbapi` の `SessionService.graphqlToken`)から
/// GraphQL 用の JWT を得る。期限の手前までは取得済みを使い回し、切れたら取り直す。ログインしていない(または取得できない)
/// ときは [SessionUnavailableException] を投げる(通信しない。結果は `SessionExpiredError`(missing)になる。
/// 認証サーバーに接続できないだけのときは `transient: true` で、`NetworkError`になる)。
/// ヘッダーを付けずに送ると、匿名のロールで `permission denied` になり、セッション切れと区別できないため。
/// 未指定のときは [graphqlTokenProvider] の値を使う(テスト・手動の指定用。トークンが無ければヘッダーを付けない)。
/// PocketBase を使うか([pocketbaseUrl] の指定の有無)。テストで上書きできる。
final pocketbaseEnabledProvider = Provider<bool>(
  // 接続先は起動時に決まった値(起動時の指定 > 裏設定 > 既定値)。実行中に裏設定を保存しても、ここは変わらない(再起動で反映)
  (ref) =>
      (ref.watch(backstageBootProvider).values.pocketbaseUrl ?? '').isNotEmpty,
);

/// GraphQL にアクセスする前の確認(メンテナンス・セッション)。PocketBase を使うときだけ行う。
final graphqlAccessGuardProvider = Provider<GraphqlAccessGuard>(
  (ref) => GraphqlAccessGuard(
    session: ref.read(pageSessionMediatorProvider),
    // メンテナンス中は、ルーターの評価し直しでメンテナンスのページへ向く
    onMaintenance: () => ref.read(rootRouterProvider).refresh(),
    onSessionExpired: () => ref
        .read(commandBusProvider)
        .execute(const LogoutDestination(sessionExpired: true)),
  ),
);

final graphqlAuthorizationProvider = Provider<Future<String?> Function()>((
  ref,
) {
  return () async {
    if (ref.read(pocketbaseEnabledProvider)) {
      await ref.read(graphqlAccessGuardProvider).ensure();
      try {
        final token = await ref.read(sessionServiceProvider).graphqlToken();
        return bearerOf(token.token);
      } on PbException catch (e) {
        throw SessionUnavailableException(
          transient: e.isTransient,
          message: e.logMessage,
        );
      }
    }
    return bearerOf(ref.read(graphqlTokenProvider));
  };
});

/// 認証ヘッダー(`Authorization: Bearer <JWT>`)。トークンが無いときは付けない。
String? bearerOf(String? token) =>
    token == null || token.isEmpty ? null : 'Bearer $token';

/// [graphqlUrl] が指定されているときの [GraphQLClient]。未指定は null。
final graphqlClientProvider = Provider<GraphQLClient?>((ref) {
  final url = ref.watch(backstageBootProvider).values.graphqlUrl ?? '';
  if (url.isEmpty) return null;
  final link = AuthLink(
    getToken: ref.read(graphqlAuthorizationProvider),
  ).concat(HttpLink(url));
  return GraphQLClient(link: link, cache: GraphQLCache());
});

/// 更新者(ログイン中の担当者)。登録・更新・論理削除の `update_user_id`・`update_user_history_id` に渡す。
///
/// 担当者の ID は、ログインしているユーザーの身元(`current_user` の `IUserIdentitySource`。PocketBase の実装は
/// `PocketBaseUserIdentity`)から、書き込みのたびに貰う(ログインし直しに追従する)。履歴の ID は、その担当者の
/// 最新の履歴を引いて [CurrentUserHolder] が使い回す。PocketBase を使わないとき・ログインしていないときは
/// null(更新者を送らない)。
final currentUserHolderProvider = Provider<CurrentUserHolder?>((ref) {
  if (!ref.read(pocketbaseEnabledProvider)) return null;
  final client = ref.watch(graphqlClientProvider);
  if (client == null) return null;
  final identity = ref.watch(userIdentitySourceProvider);
  return CurrentUserHolder(
    identity: identity,
    // 担当者の最新の履歴の ID は、organization 機能の生成モデル(StaffHistoryLatestPage)で引く
    lookupHistory: staffHistoryLookup(client),
    // 言語コードは、使用言語(localeProvider)から、呼ぶたびに取り直す(設定の変更に追従する)
    languageCode: () => ref.read(localeProvider).languageCode,
  );
});

/// 取得元(リポジトリ)に渡す更新者の窓口。
final auditUserProvider = Provider<AuditUserSource?>((ref) {
  final holder = ref.watch(currentUserHolderProvider);
  if (holder == null) return null;
  return () async {
    final u = await holder();
    return u == null
        ? null
        : AuditUser(staffId: u.staffId, staffHistoryId: u.staffHistoryId);
  };
});

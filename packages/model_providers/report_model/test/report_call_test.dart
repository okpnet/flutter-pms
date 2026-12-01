// レポートマスタの DB(ビュー v_report_for_screen・関数 report_set_default)の配線の通信テスト(検証用サーバー)。
// 読み取りと、失敗する呼び出しだけで、サーバーのデータは変わらない。一般ユーザーの資格情報を渡して実行する。
import 'package:data_test_harness/data_test_harness.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graphql/client.dart';
import 'package:pms_graphql/pms_graphql.dart';
import 'package:report_model/report_model.dart';

const _zeroId = '00000000-0000-0000-0000-000000000000';

void main() {
  serverTest('画面ごとのレポートの一覧(v_report_for_screen)を読める', (server) async {
    final result = await server.provider.query(
      QueryOptions(
        document: documentNodeQueryReportForScreenPageRead,
        variables: Variables$Query$ReportForScreenPageRead(
          first: 1,
          languageCodeId: _zeroId,
          filter: Input$VReportForScreenFilter(
            usecasePath: Input$StringFilter(equalTo: '/no/such/path'),
          ),
        ).toJson(),
      ),
    );
    expect(result, isA<Ok<Map<dynamic, dynamic>>>(), reason: '$result');
    final data = Query$ReportForScreenPageRead.fromJson(
      Map<String, dynamic>.from((result as Ok<Map<dynamic, dynamic>>).value),
    );
    expect(data.allVReportForScreens?.nodes, isEmpty);
  });

  serverTest('存在しないレポートを標準にすると OPR01(レポートが見つかりません)', (server) async {
    final result = await server.provider.client.mutate(
      MutationOptions(
        document: documentNodeMutationReportSetDefaultPageCall,
        variables: Variables$Mutation$ReportSetDefaultPageCall(
          pReportId: _zeroId,
        ).toJson(),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final errors = result.exception?.graphqlErrors ?? const <GraphQLError>[];
    expect(errors, isNotEmpty, reason: '失敗するはずの呼び出しが成功した: $result');
    expect(errors.first.message, contains('レポートが見つかりません'));
  });

  serverTest('種類(is_record)で絞れる(レコードレポート・リストレポート)', (server) async {
    for (final record in [true, false]) {
      final result = await server.provider.query(
        QueryOptions(
          document: documentNodeQueryReportForScreenPageRead,
          variables: Variables$Query$ReportForScreenPageRead(
            first: 1,
            languageCodeId: _zeroId,
            filter: Input$VReportForScreenFilter(
              isRecord: Input$BooleanFilter(equalTo: record),
            ),
          ).toJson(),
        ),
      );
      expect(result, isA<Ok<Map<dynamic, dynamic>>>(), reason: '$result');
      final data = Query$ReportForScreenPageRead.fromJson(
        Map<String, dynamic>.from((result as Ok<Map<dynamic, dynamic>>).value),
      );
      for (final n in data.allVReportForScreens?.nodes ?? const []) {
        expect(n?.isRecord, record);
      }
    }
  });
}

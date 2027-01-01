import 'package:data_test_harness/data_test_harness.dart';
import 'package:entity_screens/entity_screens.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graphql/client.dart';
import 'package:work_record/work_record.dart';

/// 作業実績の取得元(GraphQL 版。読み取り専用)の通信テスト(検証用サーバー。読み取りだけ)。
/// 一般ユーザーの資格情報を渡して実行する(packages/infra/data_test_harness/CLAUDE.md)。
void main() {
  group('検証用サーバー: 作業実績の取得元(読み取り専用)', () {
    serverTest('コンテナ・成績書・選択用(作業実績・ロット)を、画面の値(名称は言語コード ja)で取得できる', (
      server,
    ) async {
      final repos = workRecordRepositories(server.provider.client);
      for (final key in [
        'container',
        'certificate',
        'workrec',
        'stockstatus',
        'workrecpick',
        'lotpick',
      ]) {
        final repo = repos.firstWhere((r) => r.definition.key == key);
        final rows = await repo.find(take: 50);
        // 検証用 DB にデータが無い実体は、取得できる(空)ことだけを確認する
        if (rows.isEmpty) continue;
        final again = await repo.findById(rows.first.id);
        expect(again?.values, rows.first.values, reason: key);
      }
    });

    serverTest('作業実績の台帳は、作業指示を指定せずに全件を読める(項目が画面の定義に合う)', (server) async {
      final repo = workRecordRepositories(
        server.provider.client,
      ).firstWhere((r) => r.definition.key == 'workrec');
      final rows = await repo.find(take: 50);
      final keys = {for (final f in repo.definition.fields) f.key};
      for (final row in rows) {
        // 行の値は、定義の項目と、更新者・更新日時(台帳が足す共通の列)だけ
        expect(
          row.values.keys.where(
            (k) => !keys.contains(k) && !k.startsWith('update'),
          ),
          isEmpty,
          reason: '${row.id}',
        );
      }
    });

    test('実体は読み取り専用: 新規・保存・削除を出さず、書き込もうとすると失敗する', () {
      final repos = workRecordRepositories(
        GraphQLClient(
          link: HttpLink('http://localhost:1'),
          cache: GraphQLCache(),
        ),
      );
      expect(repos.map((r) => r.definition.key), [
        'container',
        'certificate',
        'workrec',
        'stockstatus',
        'workrecpick',
        'lotpick',
      ]);
      for (final r in repos) {
        expect(r.definition.viewOnly, isTrue);
        expect(r.definition.fields.every((f) => f.readOnly), isTrue);
        expect(
          () => r.save(const EntityRecord(id: '', values: {})),
          throwsUnsupportedError,
        );
        expect(() => r.remove('x'), throwsUnsupportedError);
      }
    });
  });
}

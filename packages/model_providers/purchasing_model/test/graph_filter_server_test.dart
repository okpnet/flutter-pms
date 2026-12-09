// ダッシュボードのグラフの元が使う「範囲の絞り込み」を、実サーバー(Actions の PostGraphile + 07_dummy)で確かめる。
// 日付の列は `yyyy-MM-dd`、日時の列は UTC の ISO 8601(`graphRangeFilter` と同じ形式)。
// 確かめること: ① 形式をサーバーが受け付ける ② 絞り込みが効く(範囲の外だけだと 0 件。広い範囲の件数は全件以下)。
import 'package:data_test_harness/data_test_harness.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gql/ast.dart';
import 'package:graphql/client.dart';
import 'package:pms_graphql/pms_graphql.dart';
import 'package:purchasing_model/purchasing_model.dart';

Map<String, dynamic> _range(String field, String from, String to) => {
  field: {'greaterThanOrEqualTo': from, 'lessThan': to},
};

/// 絞り込みなしの件数、広い範囲の件数、過去の範囲だけの件数を返す(件数は totalCount)。
Future<({int all, int wide, int past})> _counts(
  TestServer server,
  DocumentNode document,
  String root,
  String field,
  bool dateOnly, [
  Map<String, dynamic> extra = const {},
]) async {
  Future<int> count(Map<String, dynamic>? filter) async {
    final result = await server.provider.query(
      QueryOptions(
        document: document,
        variables: {'first': 1, ...extra, 'filter': ?filter},
      ),
    );
    expect(result, isA<Ok<Map<dynamic, dynamic>>>(), reason: '$result');
    final data = (result as Ok<Map<dynamic, dynamic>>).value;
    return (data[root] as Map)['totalCount'] as int;
  }

  String text(int year) =>
      dateOnly ? '$year-01-01' : DateTime.utc(year).toIso8601String();
  return (
    all: await count(null),
    wide: await count(_range(field, text(2000), text(2100))),
    past: await count(_range(field, text(1900), text(1901))),
  );
}

void main() {
  serverTest('purchaseAmount: 範囲の絞り込み', (server) async {
    final c = await _counts(
      server,
      documentNodeQueryPurchaseAmountPageRead,
      'allVPurchaseAmounts',
      'period',
      true,
    );
    // ignore: avoid_print
    print('purchaseAmount: 全件 ${c.all}、広い範囲 ${c.wide}、過去の範囲 ${c.past}');
    expect(c.wide, lessThanOrEqualTo(c.all));
    expect(c.past, 0);
  });
  serverTest('purchaseCompliance: 範囲の絞り込み', (server) async {
    final c = await _counts(
      server,
      documentNodeQueryPurchaseDeliveryCompliancePageRead,
      'allVPurchaseDeliveryCompliances',
      'period',
      true,
    );
    // ignore: avoid_print
    print('purchaseCompliance: 全件 ${c.all}、広い範囲 ${c.wide}、過去の範囲 ${c.past}');
    expect(c.wide, lessThanOrEqualTo(c.all));
    expect(c.past, 0);
  });
  serverTest('receiptAmount: 範囲の絞り込み', (server) async {
    final c = await _counts(
      server,
      documentNodeQueryPurchaseRecAmountGraphPageRead,
      'allVPurchaseRecAmounts',
      'receiveAt',
      false,
    );
    // ignore: avoid_print
    print('receiptAmount: 全件 ${c.all}、広い範囲 ${c.wide}、過去の範囲 ${c.past}');
    expect(c.wide, lessThanOrEqualTo(c.all));
    expect(c.past, 0);
  });
  serverTest('purchaseDetailAmount: 範囲の絞り込み', (server) async {
    final c = await _counts(
      server,
      documentNodeQueryPurchaseDetailAmountGraphPageRead,
      'allVPurchaseDetailAmounts',
      'period',
      true,
    );
    // ignore: avoid_print
    print('purchaseDetailAmount: 全件 ${c.all}、広い範囲 ${c.wide}、過去の範囲 ${c.past}');
    expect(c.wide, lessThanOrEqualTo(c.all));
    expect(c.past, 0);
  });
}

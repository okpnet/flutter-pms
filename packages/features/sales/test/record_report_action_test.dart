import 'package:feature_shared/feature_shared.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sales/sales.dart';

/// 行の操作「レコード帳票」: 受注(明細を含む)・出荷予定(出荷指示を含む)。
void main() {
  const module = SalesModule();
  bool has(String key) =>
      module.definitions.firstWhere((d) => d.key == key).rowActions.any((a) => a.key == recordReportActionKey);

  test('受注・出荷予定の台帳に操作がある。受注の「complaint」も残る。明細の台帳には無い', () {
    expect(has('order'), isTrue);
    expect(has('shipplan'), isTrue);
    expect(has('orderdetail'), isFalse);
    expect(
      module.definitions.firstWhere((d) => d.key == 'order').rowActions.map((a) => a.key),
      contains('complaint'),
    );
  });
}

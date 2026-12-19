import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// `ScanClient` は、作業指示の読み込みの別名(`operationsPlan`・`resourcePlan`)で指示数量・品目を読む。
/// YAML の別名が snake_case のままだと、応答のキーが合わず、指示数量 0(完了と誤判定)になる。
void main() {
  for (final name in ['scan_work_plan_page', 'scan_replaced_work_plan_page']) {
    test('$name の別名が ScanClient の読み取りと合う', () {
      final text = File('lib/src/graphql/$name/${name}_read.graphql').readAsStringSync();
      expect(text, contains('operationsPlan: transOperationsPlanByTransOperationsPlanId'));
      expect(text, isNot(contains('operations_plan:')));
    });
  }
}

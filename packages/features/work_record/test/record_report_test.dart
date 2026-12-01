import 'package:feature_shared/feature_shared.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:work_record/work_record.dart';

/// 作業実績・コンテナ・ロットの在庫(バーコードの入出庫の対象)の、行の操作「レコード帳票」。
void main() {
  const module = WorkRecordModule();

  test('作業実績・コンテナ・ロットの在庫の台帳に、行の操作「レコード帳票」がある(ほかには無い)', () {
    final withAction = {
      for (final d in module.definitions)
        if (d.rowActions.any((a) => a.key == recordReportActionKey)) d.key,
    };
    expect(withAction, {'workrec', 'container', 'stockstatus'});
  });

  test('ロットの在庫は、元の行の操作(引当予約)を持ったまま、レコード帳票を足している', () {
    final d = module.definitions.firstWhere((d) => d.key == 'stockstatus');
    expect(d.rowActions.map((a) => a.key), containsAll(['reserve', recordReportActionKey]));
  });
}

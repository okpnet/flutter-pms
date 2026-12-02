import 'package:barcode_entry/barcode_entry.dart';
import 'package:barcode_entry/barcode_entry_api.dart' show BarcodeCode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logger_provider/logger_provider.dart';

/// 変更・取消で無くなった作業指示(論理削除された作業指示)を返す取得元。
class _ReplacedGateway extends InMemoryScanGateway {
  @override
  Future<ReplacedWork?> findReplacedWork(String symbol) async => switch (symbol.toUpperCase()) {
    'OLD-1' => const ReplacedWork(symbol: 'OLD-1', taskName: '曲げ', planCancelled: false, currentTasks: ['レーザー切断', '溶接']),
    'OLD-2' => const ReplacedWork(symbol: 'OLD-2', taskName: '曲げ', planCancelled: true),
    _ => null,
  };
}

/// 作業指示書を印刷したあとに、作業指示が変わったとき: 読み込んだ工程が無くなっていることを警告する(間違ったバーコードとは別の通知)。
void main() {
  late ProviderContainer c;
  setUp(() {
    c = ProviderContainer(
      overrides: [
        scanGatewayProvider.overrideWithValue(_ReplacedGateway()),
        loggerProvider.overrideWithValue(const NoopLoggerProvider()),
      ],
    );
    addTearDown(c.dispose);
  });

  ScanFlow flow() => c.read(scanFlowProvider.notifier);
  ScanState st() => c.read(scanFlowProvider);

  test('変更で無くなった工程は、変更の警告(いまの工程の一覧つき)で、登録の段階へ進まない', () async {
    await flow().submit('OLD-1');
    expect(st().step, ScanStep.top);
    expect(st().notice?.kind, NoticeKind.workReplaced);
    expect(st().notice?.isError, isTrue);
    expect(st().notice?.args['cancelled'], isFalse);
    expect(st().notice?.args['task'], '曲げ');
    expect(st().notice?.args['current'], 'レーザー切断 → 溶接');
  });

  test('コード付き(WR)でも同じ。生産ごと取り消された工程は、取消の警告', () async {
    await flow().submit(BarcodeCode.work.encode('OLD-2'));
    expect(st().notice?.kind, NoticeKind.workReplaced);
    expect(st().notice?.args['cancelled'], isTrue);
  });

  test('無い symbol は、これまでどおり「登録のない symbol」(変更の警告ではない)', () async {
    await flow().submit('NOPE-9');
    expect(st().notice?.kind, NoticeKind.unknown);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:localized_values/localized_values.dart';
import 'package:screen_mvvm/screen_mvvm.dart';
import 'package:theme_lib/theme_lib.dart' show SpaceField;

class _CounterViewModel extends ViewModel {
  int count = 0;
  late final increment = ViewAction.sync(() {
    count++;
    notifyListeners();
  }, canRun: () => count < 2);
  late final slow = ViewAction(() async {
    await Future<void>.delayed(const Duration(milliseconds: 10));
    throw StateError('失敗');
  });

  Future<int?> load({bool fail = false}) => runBusy(() async {
    if (fail) throw StateError('読めない');
    return 42;
  });

  @override
  void dispose() {
    increment.dispose();
    slow.dispose();
    super.dispose();
  }
}

class _CounterView extends ScreenView<_CounterViewModel> {
  const _CounterView();

  @override
  Widget buildView(BuildContext context, _CounterViewModel vm, ScreenDesign design) =>
      Column(
        children: [
          Text('count=${vm.count}'),
          LabelText('counter.title'),
          Text('gap=${design.gap}'),
          ActionButton(action: vm.increment, labelKey: 'counter.add'),
        ],
      );
}

final _labels = LabelCatalog.fromJson({
  'labels': {
    'counter.title': {'ja': 'カウンター', 'en': 'Counter'},
    'counter.add': {'ja': '足す', 'en': 'Add'},
  },
});

Widget _app(Widget child, {String? language, ThemeData? theme}) => MaterialApp(
  theme: theme,
  home: Scaffold(
    body: LabelScope(catalog: _labels, language: language, child: child),
  ),
);

void main() {
  testWidgets('ViewModel を作って View に渡し、操作で View が作り直される。条件を満たさないと押せない', (tester) async {
    await tester.pumpWidget(
      _app(
        ViewModelScope<_CounterViewModel>(
          create: _CounterViewModel.new,
          child: const _CounterView(),
        ),
        language: 'ja',
      ),
    );
    expect(find.text('count=0'), findsOneWidget);
    await tester.tap(find.text('足す'));
    await tester.pump();
    await tester.tap(find.text('足す'));
    await tester.pump();
    expect(find.text('count=2'), findsOneWidget);
    // 上限(count < 2)に達したので、ボタンは押せない
    final button = tester.widget<OutlinedButton>(find.byType(OutlinedButton));
    expect(button.onPressed, isNull);
  });

  testWidgets('固定ラベルは注入した一覧と言語で変わる。スコープが無いときはキー', (tester) async {
    Widget view() => ViewModelScope<_CounterViewModel>(
      create: _CounterViewModel.new,
      child: const _CounterView(),
    );
    await tester.pumpWidget(_app(view(), language: 'en'));
    expect(find.text('Counter'), findsOneWidget);
    expect(find.text('Add'), findsOneWidget);
    await tester.pumpWidget(_app(view(), language: 'ja'));
    expect(find.text('カウンター'), findsOneWidget);
    // スコープ無し
    await tester.pumpWidget(
      MaterialApp(
        home: ViewModelScope<_CounterViewModel>(
          create: _CounterViewModel.new,
          child: const _CounterView(),
        ),
      ),
    );
    expect(find.text('counter.title'), findsOneWidget);
  });

  testWidgets('デザインはテーマから決まる(SpaceField の余白)', (tester) async {
    final theme = ThemeData(extensions: const [SpaceField(spacing: 6)]);
    await tester.pumpWidget(
      _app(
        ScreenBinder<_CounterViewModel>(
          create: _CounterViewModel.new,
          builder: (context, vm, d) => Text('gap=${d.gap} s=${d.gapS}'),
        ),
        theme: theme,
      ),
    );
    expect(find.text('gap=12.0 s=6.0'), findsOneWidget);
  });

  test('runBusy: 失敗は例外にせず error に入れる。処理中は isBusy。破棄後は通知しない', () async {
    final vm = _CounterViewModel();
    var notified = 0;
    vm.addListener(() => notified++);
    expect(await vm.load(), 42);
    expect(vm.isBusy, isFalse);
    expect(await vm.load(fail: true), isNull);
    expect(vm.error, isA<StateError>());
    vm.clearError();
    expect(vm.error, isNull);
    final before = notified;
    vm.dispose();
    vm.notifyListeners(); // 破棄後は無視(例外にならない)
    expect(notified, before);
  });

  test('ViewAction: 失敗は lastError に入り、実行中は重ねて実行しない', () async {
    final vm = _CounterViewModel();
    final first = vm.slow.execute();
    expect(vm.slow.isRunning, isTrue);
    expect(vm.slow.canExecute, isFalse);
    await vm.slow.execute(); // 実行中は何もしない
    await first;
    expect(vm.slow.isRunning, isFalse);
    expect(vm.slow.lastError, isA<StateError>());
    vm.dispose();
  });

  test('ScreenFeatureRegistry: 重複は登録できない。ラベルは機能をまたいで合成する', () {
    Widget b(BuildContext c) => const SizedBox();
    final registry = ScreenFeatureRegistry()
      ..register(
        ScreenFeature(
          id: 'a',
          path: '/a',
          titleKey: 'a.title',
          builder: b,
          labels: LabelCatalog.fromJson({
            'labels': {
              'a.title': {'ja': 'A'},
            },
          }),
        ),
      )
      ..register(
        ScreenFeature(
          id: 'b',
          path: '/b',
          titleKey: 'b.title',
          builder: b,
          labels: LabelCatalog.fromJson({
            'labels': {
              'b.title': {'ja': 'B'},
            },
          }),
        ),
      );
    expect(registry.byPath('/b')?.id, 'b');
    expect(registry.labels.resolve('a.title', 'ja'), 'A');
    expect(registry.labels.resolve('b.title', 'ja'), 'B');
    expect(
      () => registry.register(ScreenFeature(id: 'a', path: '/x', titleKey: 'x', builder: b)),
      throwsArgumentError,
    );
    expect(
      () => registry.register(ScreenFeature(id: 'c', path: '/a', titleKey: 'x', builder: b)),
      throwsArgumentError,
    );
  });
}

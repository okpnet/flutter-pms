# screen_mvvm の使い方

## 1. 機能(ViewModel)を書く
画面の部品を知らない。状態を変えたら `notifyListeners()`。時間のかかる処理は `runBusy` で包む(失敗は `error` に入る)。操作は `ViewAction`(ボタンに結び付ける)。

```dart
class ItemsViewModel extends ViewModel {
  ItemsViewModel(this._repository);
  final ItemRepository _repository;
  List<Item> items = const [];

  late final reload = ViewAction(() async {
    items = await _repository.fetch() ?? items;
    notifyListeners();
  });
}
```

## 2. 画面(View)を書く
`ScreenView<VM>` を継承し、`buildView` で ViewModel とデザインから組み立てる。色・余白は `ScreenDesign`、文字は `context.label`。

```dart
class ItemsView extends ScreenView<ItemsViewModel> {
  const ItemsView({super.key});
  @override
  Widget buildView(BuildContext context, ItemsViewModel vm, ScreenDesign d) => ScreenPanel(
    titleKey: 'items.title',
    actions: [ActionButton(action: vm.reload, labelKey: 'items.reload', icon: Icons.refresh)],
    child: Column(children: [for (final i in vm.items) Text(i.name, style: d.body)]),
  );
}
```
クラスを作るほどでないときは `ScreenBinder<VM>(create:, builder: (context, vm, design) => …)`。

## 3. 固定ラベルを注入する
```dart
final labels = LabelCatalog.fromJson({
  'labels': {'items.title': {'ja': '品目', 'en': 'Items'}, 'items.reload': {'ja': '再読み込み', 'en': 'Reload'}},
});
LabelScope(catalog: labels, language: 'en', child: …)
```
アプリのラベルは、機能ごとの一覧を `LabelCatalog.merge` で足していく(`ScreenFeatureRegistry.labels` がまとめる)。別の言語・別の表現は、一覧を差し替えるだけ(画面は変えない)。

## 4. アプリに載せる(`pms_app_example` など)
```dart
final feature = ScreenFeature(
  id: 'items',
  path: '/items',
  titleKey: 'items.title',
  labels: labels,
  builder: (context) => ScreenBinder<ItemsViewModel>(
    create: () => ItemsViewModel(…),
    builder: (context, vm, d) => const ItemsView(),
  ),
);
```
`feature_shared` の `ScreenFeatureModule`(`feature` を返すサブクラス)が、ルート・遷移先・メニュー・使用言語での固定ラベルの注入を受け持つ。アプリは `featureModules` に足すだけ(手本は `packages/features/report`)。

## 5. テスト
ViewModel は `flutter_test` だけで単体テストできる(画面不要)。View は `LabelScope` と `ViewModelScope.value(vm)` で包んで `pumpWidget`。

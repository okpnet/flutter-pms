# screen_mvvm

画面(View)と機能(ViewModel)を分け、テーマからデザインを適用し、固定ラベルを注入して多言語にする MVVM の基盤。`pms_app_example`(と `pms_app`)へ機能を足すときの、画面の作り方の土台。ルートの `CLAUDE.md` の規則を適用する。
利用者: `tools/report_designer`(帳票作成アプリ)・`packages/features/report`(帳票の出力。アプリに組み込んだ最初の機能)。

## 構成
| 場所 | 内容 |
|---|---|
| `lib/src/view_model/view_model.dart` | `ViewModel`(状態・通知・`runBusy`)・`ViewAction`(ボタンに結び付ける操作。実行できるか・実行中か) |
| `lib/src/view/view_model_scope.dart` | `ViewModelScope`(ViewModel を作って下へ渡す・破棄)・`ScreenView`(View の基底)・`ScreenBinder`(関数で書く View) |
| `lib/src/design/screen_design.dart` | `ScreenDesign`(余白・角丸・色・文字。**テーマから**作る) |
| `lib/src/design/designed_widgets.dart` | `ScreenPanel`(見出しつきの枠)・`ActionButton`(`ViewAction` に結び付けたボタン) |
| `lib/src/labels/label_scope.dart` | `LabelScope`(固定ラベルの一覧と言語を下へ渡す)・`context.label(キー)`・`LabelText` |
| `lib/src/feature/screen_feature.dart` | `ScreenFeature`(機能の宣言: id・パス・題名のキー・メニューのグループ・画面・固定ラベル)・`ScreenFeatureRegistry` |

## 仕様
1.  **分離**: ViewModel は画面の部品(`Widget`・`BuildContext`)を知らない。View は状態・処理を持たず、ViewModel と `ScreenDesign` を受け取って組み立てるだけ。通知は `ChangeNotifier`(破棄後の通知は無視)。Riverpod には依存しない(使うアプリは、`ViewModel` を Provider で包んで `ViewModelScope.value` に渡す)。
1.  **デザインはテーマから**: 色・余白・角丸は `ScreenDesign.of(context)`(`theme_lib` の `SpaceField`・`BorderField`・`AppColors`、無ければ `ColorScheme`)。View に色・数値の余白を直接書かない。テーマを変えると、すべての画面が揃って変わる。
1.  **多言語(固定ラベルの注入)**: 画面の文字は `context.label('キー')`(引数は `{名前}`)で引く。一覧は `LabelCatalog`(`localized_values`)を `LabelScope` で外から差し込む(アプリ・設定ファイル・テスト)。言語は、スコープの指定 → アプリの言語(`Localizations`)→ `ja`。スコープが無い・キーが無いときは、キーをそのまま出す(画面が壊れない)。エラーは文字列でなく種類(enum・例外の型)で持ち、画面が表示のときに文字にする。
1.  **機能の足し方**: 機能のパッケージが、ViewModel・View・固定ラベルをまとめた `ScreenFeature` を作り、アプリが `ScreenFeatureRegistry` に登録する。アプリ側が、パス → ルート、`titleKey` → メニュー、`labels` → アプリのラベルの一覧(`LabelCatalog.merge`)に写す。この写しは `feature_shared`(core)の `ScreenFeatureModule`(`ScreenFeature` を `FeatureModule`・`MenuContributor` に合わせる Adapter。ルート・遷移先 `ScreenFeatureDestination`・メニュー・使用言語での `LabelScope` の注入)が受け持つ(本パッケージは ui のため、core を知らない)。機能のパッケージは `feature` を返すだけ(手本は `packages/features/report`)。同じ id・同じパスは登録できない。
1.  ログは持たない(失敗は `ViewModel.error`・`ViewAction.lastError` に入れ、アプリがログに残す)。

## 使い方の要点
```dart
class CounterViewModel extends ViewModel {
  int count = 0;
  late final increment = ViewAction.sync(() { count++; notifyListeners(); });
}

class CounterView extends ScreenView<CounterViewModel> {
  const CounterView({super.key});
  @override
  Widget buildView(BuildContext context, CounterViewModel vm, ScreenDesign d) => ScreenPanel(
    titleKey: 'counter.title',
    child: Row(children: [Text('${vm.count}'), ActionButton(action: vm.increment, labelKey: 'counter.add')]),
  );
}

// 使う側
LabelScope(catalog: labels, child: ViewModelScope(create: CounterViewModel.new, child: const CounterView()));
```
詳細は `doc/contents/usage.md`。

## テスト
`flutter test`(サーバー不要)。ViewModel の単体、View のスコープ・固定ラベルの言語・テーマの余白、機能の登録簿。

## 規則/仕様
`packages/ui` の他のパッケージと同じ(ディレクトリ/ファイル・命名・バレルファイル・JSON 化・ログ・GoF)。パターン名は各クラスのコメントに書く。
生成結果のレポートは `doc/log`、使い方は `doc/contents`、追加・変更の指示は `issue`。決定の経緯は、リポジトリのルートの `issue/202612.md#20261201_0001`。

## 規則: プロジェクト間をまたぐ指示
指示や実装が、プロジェクト(アプリ・ライブラリ)をまたいで行われるときの`issue`・`doc/log`の扱い。
1.  指示をしたプロジェクト
    1.  `doc/log`に、指示の内容・指示した先のプロジェクト・実施した結果を記録する。
2.  指示を受けたプロジェクト
    1.  指示の内容と、指示をしたプロジェクトを`issue`に追加する。
    2.  実施した結果を`doc/log`に記録する。

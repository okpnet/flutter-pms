/// 画面(View)と機能(ViewModel)を分け、テーマからデザインを適用し、固定ラベルを注入して多言語にする MVVM の基盤。
///
/// ViewModel([ViewModel]・[ViewAction])は画面の部品を知らず、画面([ScreenView]・[ScreenBinder])は状態・処理を持たない。
/// 色・余白は [ScreenDesign](テーマから)、文字は [LabelScope](注入した一覧から)。使い方は `doc/contents/usage.md`。
library;

export 'src/design/designed_widgets.dart';
export 'src/design/screen_design.dart';
export 'src/feature/screen_feature.dart';
export 'src/labels/label_scope.dart';
export 'src/view/view_model_scope.dart';
export 'src/view_model/view_model.dart';

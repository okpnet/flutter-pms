# report_designer ソフトウェア設計記述(SDD)

## 1. 概要
MVVM。画面(View)は `screen_mvvm` の `ScreenView` で、状態・処理を持たない。`DesignerViewModel` が帳票の定義・選択・表示の状態・Undo/Redo・ファイル・PDF を持つ。帳票の定義・文字の決定・PDF・検査は `report_template`(画面を持たない)。

## 2. 構成
```
lib/main.dart ── ViewModelScope(DesignerViewModel) ── MaterialApp(theme_lib のテーマ)
                      │                                  └ LabelScope(固定ラベル + 画面の言語)
                      │                                       └ DesignerScreen
DesignerScreen ─ _Toolbar / _PalettePanel / _ViewBar / DesignCanvas / InspectorPanel / _StatusBar
InspectorPanel ─ ElementPanel / PagePanel / LabelsPanel / DataPanel / ProblemsPanel
DesignerViewModel ─ ReportFiles(ファイル) / loadFonts(フォント) / ReportPdfRenderer / UndoStack
```

## 3. 主要な型
| 型 | 役割 | パターン |
|---|---|---|
| `DesignerViewModel` | 状態と全操作。不変の `ReportTemplate` を作り直して Undo に積む | Observer(ChangeNotifier)・Memento(スナップショットの Undo)・Command(`ViewAction`) |
| `ReportFiles` / `LocalReportFiles` | ファイルの窓口(テストで代役) | Facade・Gateway |
| `DesignCanvas` | 用紙の WYSIWYG。`ReportResolver` の結果を描く | — |
| `CommitTextField` | 確定のときだけ値を渡す(1 文字ごとに履歴を増やさない) | — |
| `DesignerNotice` | 通知の種類(文字は画面が固定ラベルから引く) | — |
| `DataKey` / `DataKeyCatalog`(`report_template`) | データのキー(変数名)とその一覧のファイル。帳票(`ReportTemplate.dataKeys`)に持つ | Value Object |

## 4. 設計上の決定
1.  **Undo はスナップショット**: 帳票の定義は不変の値で、変更ごとに新しい定義を `UndoStack`(`undo_redo`)へ積む(`ValueUndoCommand`)。ドラッグは `beginGesture` ~ `endGesture` の間は積まず、終わりに 1 件(`isImmediately: false`)。ファイルを開く・新規で履歴を捨てる。
1.  **確定で渡す入力**: 入力欄は Enter・フォーカスが外れたときに確定する。外から値が変わったとき(Undo)は、入力中でなければ表示を合わせる。
1.  **文字の決定を共通にする**: `ReportResolver` が、データ・言語・注入したラベルから文字を決める。画面(`DesignCanvas`)と PDF(`ReportPdfRenderer`)が同じ結果になる。
1.  **ラベルは値として注入**: 画面のラベル(`designerLabels()`)と帳票のラベルは、どちらも `LabelCatalog`。外からの上書きは `merge`(未入力でない値だけ)。
1.  **エラーは種類**: 失敗は例外にせず `DesignerNotice` に入れ、画面が `notice.<名前>` を引く。検査も `ReportProblemKind` → `problem.<名前>`。
1.  **当たり判定**: 細い線(0.4 mm)も選べるように、当たり判定は最小 10 画素。
1.  **ViewModel を作るのは起動の 1 か所**: `ReportDesignerApp(viewModel:)` が `ViewModelScope` に渡す。画面の言語の切り替えは `LabelScope` だけが作り直される。
1.  **複数選択**: 選んだ id を選んだ順に持ち、先頭が基準。ドラッグは、基準の位置を丸めた移動量を全部に掛ける。編集は `updateSelected`(1 件の Undo)。整列は `arrange`(基準に合わせる)。
1.  **読み取り専用**: 複数選択のとき、種類ごとの項目は `readOnly`(鍵の印・基準の値)。固定のバーコードの大きさは、`DesignerViewModel.normalize` が、変更のたびに `BarcodeLayout.naturalSize` の値にそろえる(幅・2 次元は高さも読み取り専用)。
1.  **用紙の描画は `report_view`**: `DesignCanvas` は `ReportPageView` に、選択の枠・ドラッグを `elementBuilder` で差し込むだけ(文字・バーコードの形を持たない)。

1.  **共通部・部**: 部の分け方・ページ割りは `ReportResolver.placedElements`(デザイナーの用紙・プレビュー・PDF が共通)。デザイナーは、部の帯(`showBands`)と、2 ページ目以降を見るだけにする制御(`isContinuationPreview`)を持つ。

1.  **データのキーの割り当て**: 画面が書き出した「利用できるキー」(`DataKeyCatalog`)を `importDataKeys` が取り込み、`dataKeys`(帳票に保存)と確認用のデータに入れる(1 件の Undo)。要素の値のパス・表の行・列の入力欄に、キーから選ぶボタン(`_withKeyPicker`。値 = 配列以外、行 = 配列、列 = 選んだ配列の子)を付ける。入力欄の手入力も残す(キーに無いパスは検査 `unknownKey` が知らせる)。キーを持たない帳票は検査しない。

## 5. エラー処理とログ
読めない・保存できない・PDF にできないは通知にする。ログは持たない(ツールのため)。

## 6. テスト方針
ViewModel は `FakeFiles` と同梱フォントで単体テスト。画面は `ReportDesignerApp` を `pumpWidget` し、固定ラベル・言語・注入・部品の追加・編集・Undo・ラベルのタブを確かめる。見た目の確認は利用者。

## 7. 今後の拡張(未実施)
- 等間隔の配置・範囲(ラバーバンド)選択・グリッドの表示・キーボードの移動・コピー/貼り付け。
- 画像・承認スタンプ(`approval_stamp`)・ページごとに違う要素。
- 帳票の取得元(DB・ファイル)と、デザイナーで作った帳票の配布(`packages/features/report` の `IReportSource` の実装)。

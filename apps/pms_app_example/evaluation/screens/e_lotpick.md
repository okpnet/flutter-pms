# ロットの選択(台帳・編集)(/e/lotpick)

- 機能: work_record
- 画面のコード: WL

## モデルのプロパティ(物理名 / 論理名 / 画面に定義 / 画面に必要)
- packages/model_providers/work_record_model/lib/src/graphql/lot_pick_page/lot_pick_page_read.graphql
	- transVisiterId / 棚ビジターID [定義:無 必要:無]
	- symbol / リニアシンボル [定義:無 必要:有] (共通列)
	- quantity / 数量 [定義:有 必要:有]
	- release / 入出庫許可 [定義:有 必要:有]
	- adjustment / 調整区分 [定義:無 必要:無]

## 共通列
- 必要: historyInfoStaffByUpdateUser, remarks, remove, symbol, updateAt
- 含む: symbol
- モレ: historyInfoStaffByUpdateUser, remarks, remove, updateAt
- ダブリ: 

## 画面の項目
- 表示: quantity, release, symbol, update_at, update_user_name, update_user_pronunciation
- モデルに無い(モレ): symbol, update_at, update_user_name, update_user_pronunciation
- 重複して結び付く(ダブリ): 

## テストの実行(履歴)
- プロパティ/symbol: 未実施
- プロパティ/quantity: 未実施
- プロパティ/release: 未実施
- モデル/共通列(モレ・ダブリ): 未実施
- モデル/画面の項目との一致(モレ・ダブリ): 未実施
- 機能/テーブル・行・セル: 未実施
- 機能/インプット(テキスト・チェックボックス・セレクトなど): 未実施
- 機能/ダイアログ: 未実施
- 機能/ローディング: 未実施
- 動作/クリック・タップ: 未実施
- 動作/スクロール・スライド: 未実施
- 動作/フォーカス: 未実施
- その他: 未実施

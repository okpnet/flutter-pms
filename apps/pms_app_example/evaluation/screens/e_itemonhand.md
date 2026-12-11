# 品目の在庫(台帳・編集)(/e/itemonhand)

- 機能: item
- 画面のコード: IN

## モデルのプロパティ(物理名 / 論理名 / 画面に定義 / 画面に必要)
- packages/model_providers/item_model/lib/src/graphql/item_on_hand_page/item_on_hand_page_read.graphql
	- itemId [定義:無 必要:無]
	- onHandQuantity [定義:有 必要:有]
	- heldQuantity [定義:無 必要:無]
	- availableQuantity [定義:無 必要:無]
	- visiterCount [定義:有 必要:有]
	- heldVisiterCount [定義:無 必要:無]
	- externalQuantity [定義:無 必要:無]
	- externalVisiterCount [定義:無 必要:無]

## 共通列
- 必要: 
- 含む: 
- モレ: 
- ダブリ: 

## 画面の項目
- 表示: item, on_hand_quantity, unit, update_at, update_user_name, update_user_pronunciation, visiter_count
- モデルに無い(モレ): item, unit, update_at, update_user_name, update_user_pronunciation
- 重複して結び付く(ダブリ): 

## テストの実行(履歴)
- プロパティ/onHandQuantity: 未実施
- プロパティ/visiterCount: 未実施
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

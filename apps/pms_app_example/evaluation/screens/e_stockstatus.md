# 在庫状況(台帳・編集)(/e/stockstatus)

- 機能: work_record
- 画面のコード: WS

## モデルのプロパティ(物理名 / 論理名 / 画面に定義 / 画面に必要)
- packages/model_providers/work_record_model/lib/src/graphql/shelf_inventory_status_page/shelf_inventory_status_page_read.graphql
	- transVisiterId [定義:無 必要:無]
	- parentTransVisiterId [定義:無 必要:無]
	- rootVisiterId [定義:無 必要:無]
	- transContainerId [定義:無 必要:無]
	- mstrLocationId [定義:無 必要:無]
	- release [定義:無 必要:無]
	- quantity [定義:無 必要:無]
	- receiptQuantity [定義:無 必要:無]
	- issueQuantity [定義:無 必要:無]
	- adjustmentQuantity [定義:無 必要:無]
	- lineCount [定義:無 必要:無]
	- splitCount [定義:無 必要:無]
	- openComplaintCount [定義:無 必要:無]
	- transPurchaseRecIds [定義:無 必要:無]
	- purchaseRecCount [定義:無 必要:無]
	- transWorkRecordIds [定義:無 必要:無]
	- workRecordCount [定義:無 必要:無]
	- consumedWorkRecordIds [定義:無 必要:無]
	- consumedWorkRecordCount [定義:無 必要:無]
	- transConveyIds [定義:無 必要:無]
	- conveyCount [定義:無 必要:無]
	- lastConveyAt [定義:無 必要:無]

## 共通列
- 必要: symbol
- 含む: 
- モレ: symbol
- ダブリ: 

## 画面の項目
- 表示: avail, container, item, location, qty, reserved, safety, update_at, update_user_name, update_user_pronunciation
- モデルに無い(モレ): avail, container, item, location, qty, reserved, safety, update_at, update_user_name, update_user_pronunciation
- 重複して結び付く(ダブリ): 

## テストの実行(履歴)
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

# cancelopen(台帳・編集)(/e/cancelopen)

- 機能: plan_change
- 画面のコード: 

## モデルのプロパティ(物理名 / 論理名 / 画面に定義 / 画面に必要)
- packages/model_providers/plan_change_model/lib/src/graphql/cancel_open_item_page/cancel_open_item_page_read.graphql
	- openItemId [定義:無 必要:無]
	- symbol [定義:無 必要:有] (共通列)
	- isInventoryRequest / 未解除の引当予約 [定義:有 必要:有]
	- isWorkInProcess / 仕掛品(停止・打ち切りの生産計画のロット) [定義:有 必要:有]
	- isHold / 押さえたままの品 [定義:有 必要:有]
	- isShippingOrder / 未出荷の出荷オーダー [定義:有 必要:有]
	- isOutsourceOrder / 未キャンセルの外注発注 [定義:有 必要:有]
	- isSupplyAtSupplier / 外注先にある支給材 [定義:有 必要:有]
	- isCustomerSupply / 顧客支給材の未返却 [定義:有 必要:有]
	- causeCancel / 原因: 全部キャンセル済み [定義:有 必要:有]
	- causeStop / 原因: 停止(再開できる) [定義:有 必要:有]
	- causeDiscontinue / 原因: 生産計画の打ち切り [定義:有 必要:有]
	- itemId [定義:無 必要:無]
	- item [定義:無 必要:無]
		- mstrItemId / 品目ID [定義:無 必要:無]
		- code / 品目コード [定義:無 必要:無]
		- symbol / リニアシンボル [定義:無 必要:有] (共通列)
		- labels [定義:無 必要:無]
			- sharedAppellationsId / 呼称セットID [定義:無 必要:無]
			- sharedDictionaryBySharedDictionaryNameId [定義:無 必要:無]
				- sharedDictionaryId / 共有辞書ID [定義:無 必要:無]
				- value [定義:無 必要:無]
					- nodes [定義:無 必要:無]
						- dictionaryValue / 値 [定義:無 必要:無]
	- quantity / 処置が要る数量(今の数量・未出荷の数量・受入残) [定義:有 必要:有]
	- transOrderDetailId [定義:無 必要:無]
	- transPurchaseDetailId [定義:無 必要:無]
	- transOperationsPlanId [定義:無 必要:無]
	- transInventoryRequestId [定義:無 必要:無]
	- transVisiterId [定義:無 必要:無]
	- transShippingOrderDetailId [定義:無 必要:無]
	- transSupplyDetailId [定義:無 必要:無]
	- transContainerId [定義:無 必要:無]
	- stakeholderId [定義:無 必要:無]
	- causeTransPlanChangeId / 原因の計画変更(処置の関数の起点に渡す) [定義:無 必要:無]
	- since / 原因の日時(原因の計画変更の日時) [定義:有 必要:有]

## 共通列
- 必要: symbol
- 含む: symbol
- モレ: 
- ダブリ: 

## 画面の項目
- 表示: cause_cancel, cause_discontinue, cause_stop, is_customer_supply, is_hold, is_inventory_request, is_outsource_order, is_shipping_order, is_supply_at_supplier, is_work_in_process, item, quantity, since, symbol, update_at, update_user_name, update_user_pronunciation
- モデルに無い(モレ): item, symbol, update_at, update_user_name, update_user_pronunciation
- 重複して結び付く(ダブリ): 

## テストの実行(履歴)
- プロパティ/symbol: 未実施
- プロパティ/isInventoryRequest: 未実施
- プロパティ/isWorkInProcess: 未実施
- プロパティ/isHold: 未実施
- プロパティ/isShippingOrder: 未実施
- プロパティ/isOutsourceOrder: 未実施
- プロパティ/isSupplyAtSupplier: 未実施
- プロパティ/isCustomerSupply: 未実施
- プロパティ/causeCancel: 未実施
- プロパティ/causeStop: 未実施
- プロパティ/causeDiscontinue: 未実施
- プロパティ/item.symbol: 未実施
- プロパティ/quantity: 未実施
- プロパティ/since: 未実施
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

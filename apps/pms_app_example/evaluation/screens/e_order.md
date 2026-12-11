# 受注(台帳・編集)(/e/order)

- 機能: sales
- 画面のコード: SO

## モデルのプロパティ(物理名 / 論理名 / 画面に定義 / 画面に必要)
- packages/model_providers/sales_model/lib/src/graphql/order_page/order_page_read.graphql
	- transOrderId / 受注ID [定義:無 必要:無]
	- orderNumber / 注文番号 [定義:有 必要:有]
	- customerOrderNumber / 顧客発注番号 [定義:有 必要:有]
	- stakeholderHistoryId / 顧客履歴ID [定義:無 必要:無]
	- stakeholderId / 顧客ID [定義:有 必要:有]
	- stakeholderContactHistoryId / 顧客窓口履歴ID [定義:無 必要:無]
	- stakeholderContactId / 顧客窓口ID [定義:無 必要:無]
	- controlCode1 / 管理コード1 [定義:無 必要:無]
	- controlCode2 / 管理コード2 [定義:無 必要:無]
	- controlCode3 / 管理コード3 [定義:無 必要:無]
	- orderProcessingDate / 受注日 [定義:有 必要:有]
	- deliveryDate / 納期 [定義:有 必要:有]
	- deadline / 完了期限 [定義:有 必要:有]
	- symbol / リニアシンボル [定義:無 必要:有] (共通列)
	- remarks / 備考 [定義:有 必要:有] (共通列)
	- shipping_order_count [定義:無 必要:無]
		- transOrderId [定義:無 必要:無]
	- order_risk_count [定義:無 必要:無]
		- transOrderId [定義:無 必要:無]
	- order_detail_count [定義:無 必要:無]
		- transOrderId [定義:無 必要:無]
	- complaint_order_count [定義:無 必要:無]
		- transOrderId [定義:無 必要:無]
	- updateAt / 更新日時 [定義:有 必要:有] (共通列)
	- remove / 削除 [定義:無 必要:無] (共通列)
	- update_user [定義:有 必要:無] (共通列)
		- historyId / 履歴ID [定義:無 必要:無]
		- infoStaffId / 担当者ID [定義:無 必要:無]
		- infoCompanyId / 会社ID [定義:無 必要:無]
		- code / 担当者コード [定義:無 必要:無]
		- name [定義:有 必要:無]
			- sharedAppellationsId / 呼称セットID [定義:無 必要:無]
			- sharedDictionaryBySharedDictionaryNameId [定義:有 必要:無]
				- sharedDictionaryId / 共有辞書ID [定義:無 必要:無]
				- value [定義:無 必要:有]
					- nodes [定義:無 必要:無]
						- dictionaryValue / 値 [定義:有 必要:無]
			- sharedDictionaryBySharedDictionaryPronunciationId [定義:有 必要:無]
				- sharedDictionaryId / 共有辞書ID [定義:無 必要:無]
				- value [定義:無 必要:有]
					- nodes [定義:無 必要:無]
						- dictionaryValue / 値 [定義:有 必要:無]
			- sharedDictionaryBySharedDictionaryNicknameId [定義:無 必要:無]
				- sharedDictionaryId / 共有辞書ID [定義:無 必要:無]
				- value [定義:無 必要:無]
					- nodes [定義:無 必要:無]
						- dictionaryValue / 値 [定義:無 必要:無]
		- sex / 性別 [定義:無 必要:無]
		- phone / 電話 [定義:無 必要:無]
		- symbol / リニアシンボル [定義:無 必要:有] (共通列)
		- privatePhone / 緊急電話 [定義:無 必要:無]

## 共通列
- 必要: historyInfoStaffByUpdateUser, remarks, remove, symbol, updateAt
- 含む: historyInfoStaffByUpdateUser, remarks, remove, symbol, updateAt
- モレ: 
- ダブリ: 

## 画面の項目
- 表示: customer_order_number, deadline, delivery_date, order_number, order_processing_date, remarks, stakeholder_id, update_at, update_user_name, update_user_pronunciation
- モデルに無い(モレ): 
- 重複して結び付く(ダブリ): 

## テストの実行(履歴)
- プロパティ/orderNumber: 未実施
- プロパティ/customerOrderNumber: 未実施
- プロパティ/stakeholderId: 未実施
- プロパティ/orderProcessingDate: 未実施
- プロパティ/deliveryDate: 未実施
- プロパティ/deadline: 未実施
- プロパティ/symbol: 未実施
- プロパティ/remarks: 未実施
- プロパティ/updateAt: 未実施
- プロパティ/update_user.name.sharedDictionaryBySharedDictionaryNameId.value.nodes.dictionaryValue: 未実施
- プロパティ/update_user.name.sharedDictionaryBySharedDictionaryPronunciationId.value.nodes.dictionaryValue: 未実施
- プロパティ/update_user.symbol: 未実施
- モデル/共通列(モレ・ダブリ): 未実施
- モデル/画面の項目との一致(モレ・ダブリ): 未実施
- 機能/テーブル・行・セル: 未実施
- 機能/インプット(テキスト・チェックボックス・セレクトなど): 未実施
- 機能/ダイアログ: 未実施
- 機能/ローディング: 未実施
- 動作/クリック・タップ: 未実施
- 動作/スクロール・スライド: 未実施
- 動作/フォーカス: 未実施
- その他: C
	- 2026-12-11T21:55:57.639902 C

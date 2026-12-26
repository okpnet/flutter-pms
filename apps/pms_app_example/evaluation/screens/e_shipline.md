# 出荷指示(台帳・編集)(/e/shipline)

- 機能: sales
- 画面のコード: SH

## モデルのプロパティ(物理名 / 論理名 / 画面に定義 / 画面に必要)
- packages/model_providers/sales_model/lib/src/graphql/shipping_order_detail_page/shipping_order_detail_page_read.graphql
	- transShippingOrderDetailId / 出荷オーダー明細ID [定義:無 必要:無]
	- transShippingOrderId / 出荷ID [定義:無 必要:無]
	- transOrderDetailId / 受注明細ID [定義:無 必要:無]
	- estimatedShippingDate / 個別出荷予定日 [定義:無 必要:無]
	- estimatedArrivalDate / 個別到着予定日 [定義:無 必要:無]
	- shippingQuantity / 出荷数量 [定義:無 必要:無]
	- symbol / リニアシンボル [定義:無 必要:有] (共通列)
	- remarks / 備考 [定義:有 必要:有] (共通列)
	- order_detail [定義:無 必要:無]
		- transOrderDetailId / 受注明細ID [定義:無 必要:無]
		- skip [定義:無 必要:無]
			- transOrderDetailId [定義:無 必要:無]
			- hasSkip / スキップして実績を登録した作業指示があるか(出荷の警告) [定義:無 必要:無]
			- skipPlanCount / スキップして実績を登録した作業指示の数 [定義:無 必要:無]
			- skippedSymbols / 実績が無いまま飛ばされた工程の作業指示のシンボル [定義:無 必要:無]
	- shipping_order_detail_record_count [定義:無 必要:無]
		- transShippingOrderDetailId [定義:無 必要:無]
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
- 表示: arrival, date, orderdetail, qty, remarks, update_at, update_user_name, update_user_pronunciation
- モデルに無い(モレ): arrival, date, orderdetail, qty
- 重複して結び付く(ダブリ): 

## テストの実行(履歴)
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
- その他: 未実施

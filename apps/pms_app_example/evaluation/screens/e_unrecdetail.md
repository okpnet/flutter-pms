# 非計上明細(台帳・編集)(/e/unrecdetail)

- 機能: purchasing
- 画面のコード: PN

## モデルのプロパティ(物理名 / 論理名 / 画面に定義 / 画面に必要)
- packages/model_providers/purchasing_model/lib/src/graphql/unrecognized_detail_page/unrecognized_detail_page_read.graphql
	- transUnrecognizedDetailId / 非計上明細ID [定義:無 必要:無]
	- transUnrecognizedId / 非計上ID [定義:無 必要:無]
	- quantity / 数量 [定義:有 必要:有]
	- unitPrice / 単価 [定義:有 必要:有]
	- priceAdjustment / 価格調整 [定義:有 必要:有]
	- fixedPrice / 確定単価 [定義:有 必要:有]
	- materialSupply / 資材支給区分 [定義:有 必要:有]
	- paidSupply / 有償支給区分 [定義:有 必要:有]
	- deadline / 個別納期 [定義:有 必要:有]
	- itemHistoryId / 履歴ID [定義:無 必要:無]
	- itemId / 品目ID [定義:有 必要:有]
	- symbol / リニアシンボル [定義:無 必要:有] (共通列)
	- remarks / 備考 [定義:有 必要:有] (共通列)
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
- 表示: deadline, fixed_price, item_id, material_supply, paid_supply, price_adjustment, quantity, remarks, unit_price, update_at, update_user_name, update_user_pronunciation
- モデルに無い(モレ): 
- 重複して結び付く(ダブリ): 

## テストの実行(履歴)
- プロパティ/quantity: 未実施
- プロパティ/unitPrice: 未実施
- プロパティ/priceAdjustment: 未実施
- プロパティ/fixedPrice: 未実施
- プロパティ/materialSupply: 未実施
- プロパティ/paidSupply: 未実施
- プロパティ/deadline: 未実施
- プロパティ/itemId: 未実施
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

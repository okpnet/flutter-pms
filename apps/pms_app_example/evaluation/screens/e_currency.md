# 通貨(台帳・編集)(/e/currency)

- 機能: system
- 画面のコード: YC

## モデルのプロパティ(物理名 / 論理名 / 画面に定義 / 画面に必要)
- packages/model_providers/system_model/lib/src/graphql/currency_page/currency_page_read.graphql
	- mstrCurrencyId / 通貨ID [定義:無 必要:無]
	- code / 通貨コード(ISO 4217) [定義:有 必要:有]
	- labels [定義:有 必要:有]
		- sharedAppellationsId / 呼称セットID [定義:無 必要:無]
		- sharedDictionaryBySharedDictionaryNameId [定義:有 必要:有]
			- sharedDictionaryId / 共有辞書ID [定義:無 必要:無]
			- value [定義:無 必要:無]
				- nodes [定義:無 必要:無]
					- dictionaryValue / 値 [定義:有 必要:有]
		- sharedDictionaryBySharedDictionaryPronunciationId [定義:有 必要:有]
			- sharedDictionaryId / 共有辞書ID [定義:無 必要:無]
			- value [定義:無 必要:無]
				- nodes [定義:無 必要:無]
					- dictionaryValue / 値 [定義:有 必要:有]
		- sharedDictionaryBySharedDictionaryNicknameId [定義:有 必要:有]
			- sharedDictionaryId / 共有辞書ID [定義:無 必要:無]
			- value [定義:無 必要:無]
				- nodes [定義:無 必要:無]
					- dictionaryValue / 値 [定義:有 必要:有]
	- currencySymbol / 通貨記号 [定義:有 必要:有]
	- minorUnit / 小数の桁数 [定義:有 必要:有]
	- rateAuto / レートの自動取得の対象 [定義:有 必要:有]
	- latest [定義:有 必要:有]
		- mstrCurrencyId / 通貨ID [定義:無 必要:無]
		- isBase / 基準通貨 [定義:有 必要:有]
		- rate / 最新のレート(基準通貨は 1) [定義:有 必要:有]
		- rateDate / 最新のレートの適用開始日 [定義:有 必要:有]
	- symbol / リニアシンボル [定義:無 必要:有] (共通列)
	- remarks / 備考 [定義:有 必要:有] (共通列)
	- updateAt / 更新日時 [定義:無 必要:無] (共通列)
	- remove / 削除 [定義:無 必要:無] (共通列)
	- update_user [定義:無 必要:無] (共通列)
		- historyId / 履歴ID [定義:無 必要:無]
		- infoStaffId / 担当者ID [定義:無 必要:無]
		- infoCompanyId / 会社ID [定義:無 必要:無]
		- code / 担当者コード [定義:無 必要:無]
		- name [定義:無 必要:無]
			- sharedAppellationsId / 呼称セットID [定義:無 必要:無]
			- sharedDictionaryBySharedDictionaryNameId [定義:無 必要:無]
				- sharedDictionaryId / 共有辞書ID [定義:無 必要:無]
				- value [定義:無 必要:有]
					- nodes [定義:無 必要:無]
						- dictionaryValue / 値 [定義:無 必要:無]
			- sharedDictionaryBySharedDictionaryPronunciationId [定義:無 必要:無]
				- sharedDictionaryId / 共有辞書ID [定義:無 必要:無]
				- value [定義:無 必要:有]
					- nodes [定義:無 必要:無]
						- dictionaryValue / 値 [定義:無 必要:無]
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
- 必要: historyInfoStaffByUpdateUser, remarks, remove, revision, symbol, updateAt
- 含む: historyInfoStaffByUpdateUser, remarks, remove, symbol, updateAt
- モレ: revision
- ダブリ: 

## 画面の項目
- 表示: code, currency_symbol, is_base, latest_rate, latest_rate_date, minor_unit, name, nickname, pronunciation, rate_auto, remarks
- モデルに無い(モレ): 
- 重複して結び付く(ダブリ): 

## テストの実行(履歴)
- プロパティ/code: 未実施
- プロパティ/labels.sharedDictionaryBySharedDictionaryNameId.value.nodes.dictionaryValue: 未実施
- プロパティ/labels.sharedDictionaryBySharedDictionaryPronunciationId.value.nodes.dictionaryValue: 未実施
- プロパティ/labels.sharedDictionaryBySharedDictionaryNicknameId.value.nodes.dictionaryValue: 未実施
- プロパティ/currencySymbol: 未実施
- プロパティ/minorUnit: 未実施
- プロパティ/rateAuto: 未実施
- プロパティ/latest.isBase: 未実施
- プロパティ/latest.rate: 未実施
- プロパティ/latest.rateDate: 未実施
- プロパティ/symbol: 未実施
- プロパティ/remarks: 未実施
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

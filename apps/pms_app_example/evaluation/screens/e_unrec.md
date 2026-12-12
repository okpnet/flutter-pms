# 非計上(台帳・編集)(/e/unrec)

- 機能: purchasing
- 画面のコード: PU

## モデルのプロパティ(物理名 / 論理名 / 画面に定義 / 画面に必要)
- packages/model_providers/purchasing_model/lib/src/graphql/unrecognized_page/unrecognized_page_read.graphql
	- transUnrecognizedId / 非計上ID [定義:無 必要:無]
	- controlCode1 / 管理コード1 [定義:無 必要:有]
	- controlCode2 / 管理コード2 [定義:無 必要:有]
	- controlCode3 / 管理コード3 [定義:無 必要:有]
	- decisionDate / 決定日 [定義:有 必要:有]
	- deadline / 納期 [定義:有 必要:有]
	- expectedCompletionDate / 完了予定日 [定義:有 必要:有]
	- plannedShippingDate / 出荷予定日 [定義:有 必要:有]
	- symbol / リニアシンボル [定義:無 必要:有] (共通列)
	- remarks / 備考 [定義:有 必要:有] (共通列)
	- unrecognized_detail_count [定義:無 必要:無]
		- transUnrecognizedId [定義:無 必要:無]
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
- 表示: deadline, decision_date, expected_completion_date, planned_shipping_date, remarks, symbol, update_at, update_user_name, update_user_pronunciation
- モデルに無い(モレ): symbol
- 重複して結び付く(ダブリ): 

## テストの実行(履歴)
- プロパティ/controlCode1: 未実施
- プロパティ/controlCode2: 未実施
- プロパティ/controlCode3: 未実施
- プロパティ/decisionDate: 未実施
- プロパティ/deadline: 未実施
- プロパティ/expectedCompletionDate: 未実施
- プロパティ/plannedShippingDate: 未実施
- プロパティ/symbol: 未実施
- プロパティ/remarks: 未実施
- プロパティ/updateAt: 未実施
- プロパティ/update_user.name.sharedDictionaryBySharedDictionaryNameId.value.nodes.dictionaryValue: 未実施
- プロパティ/update_user.name.sharedDictionaryBySharedDictionaryPronunciationId.value.nodes.dictionaryValue: 未実施
- プロパティ/update_user.symbol: 未実施
- モデル/共通列(モレ・ダブリ): 未実施
- モデル/画面の項目との一致(モレ・ダブリ): 未実施
- 機能/テーブル・行・セル: NC
	- 2026-12-11T22:35:53.813226 NC [不足] 品目がない
	- 2026-12-12T11:25:22.372595 NC [不足・改善] 不足:注文、注文番号など基本情報がない。明細もわからない。 改善:テーブルで発注をテーブルinテーブルで明細を表示。これは営業の注文も同じく展開する。
- 機能/インプット(テキスト・チェックボックス・セレクトなど): 未実施
- 機能/ダイアログ: 未実施
- 機能/ローディング: 未実施
- 動作/クリック・タップ: 未実施
- 動作/スクロール・スライド: 未実施
- 動作/フォーカス: 未実施
- その他: 未実施

# settlementkind(台帳・編集)(/e/settlementkind)

- 機能: plan_change
- 画面のコード: 

## モデルのプロパティ(物理名 / 論理名 / 画面に定義 / 画面に必要)
- packages/model_providers/plan_change_model/lib/src/graphql/plan_change_settlement_kind_page/plan_change_settlement_kind_page_read.graphql
	- mstrSettlementKindId / 決済区分ID [定義:無 必要:無]
	- code / 決済区分コード [定義:有 必要:有]
	- symbol / リニアシンボル [定義:無 必要:有] (共通列)
	- delivery / 品物引渡有効 [定義:有 必要:有]
	- labels [定義:有 必要:有]
		- sharedAppellationsId / 呼称セットID [定義:無 必要:無]
		- sharedDictionaryBySharedDictionaryNameId [定義:有 必要:有]
			- sharedDictionaryId / 共有辞書ID [定義:無 必要:無]
			- value [定義:無 必要:無]
				- nodes [定義:無 必要:無]
					- dictionaryValue / 値 [定義:有 必要:有]

## 共通列
- 必要: historyInfoStaffByUpdateUser, remarks, remove, revision, symbol, updateAt
- 含む: symbol
- モレ: historyInfoStaffByUpdateUser, remarks, remove, revision, updateAt
- ダブリ: 

## 画面の項目
- 表示: code, delivery, name, update_at, update_user_name, update_user_pronunciation
- モデルに無い(モレ): update_at, update_user_name, update_user_pronunciation
- 重複して結び付く(ダブリ): 

## テストの実行(履歴)
- プロパティ/code: 未実施
- プロパティ/symbol: 未実施
- プロパティ/delivery: 未実施
- プロパティ/labels.sharedDictionaryBySharedDictionaryNameId.value.nodes.dictionaryValue: 未実施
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

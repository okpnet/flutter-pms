# 承認の段(/organization/approval-steps)

- 機能: organization
- 画面のコード: OY

## モデルのプロパティ(物理名 / 論理名 / 画面に定義 / 画面に必要)
- packages/model_providers/organization_model/lib/src/graphql/approval_step_page/approval_step_page_read.graphql
	- mstrApprovalPatternDetailId / 承認経路ID [定義:無 必要:無]
	- mstrApprovalPatternId / 承認パターンID [定義:無 必要:無]
	- mstrApprovalId / 承認ID [定義:無 必要:無]
	- approval [定義:無 必要:無]
		- mstrApprovalId / 承認ID [定義:無 必要:無]
		- infoDepartmentId / 組織情報ID [定義:無 必要:無]
		- infoPositionId / 役割ID [定義:無 必要:無]
		- priority / 順位 [定義:無 必要:無]
		- labels [定義:無 必要:無]
			- sharedAppellationsId / 呼称セットID [定義:無 必要:無]
			- sharedDictionaryBySharedDictionaryNameId [定義:無 必要:無]
				- sharedDictionaryId / 共有辞書ID [定義:無 必要:無]
				- value [定義:無 必要:無]
					- nodes [定義:無 必要:無]
						- dictionaryValue / 値 [定義:無 必要:無]
		- remarks / 備考 [定義:無 必要:無] (共通列)
	- remarks / 備考 [定義:無 必要:無] (共通列)

## 共通列
- 必要: historyInfoStaffByUpdateUser, remarks, remove, revision, symbol, updateAt
- 含む: remarks
- モレ: historyInfoStaffByUpdateUser, remove, revision, symbol, updateAt
- ダブリ: 

## 画面の項目
- 表示: 
- モデルに無い(モレ): 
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

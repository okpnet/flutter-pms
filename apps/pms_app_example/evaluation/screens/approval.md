# 承認一覧(/approval)

- 機能: approval
- 画面のコード: 

## モデルのプロパティ(物理名 / 論理名 / 画面に定義 / 画面に必要)
- packages/model_providers/document_approval_model/lib/src/graphql/approval_pending_page/approval_pending_page_read.graphql
	- transPreapprovalId / 承認前ID(承認の段 1 つ) [定義:無 必要:無]
	- transApprovalPatternId / 承認実行パターンID [定義:無 必要:無]
	- mstrApprovalId / 承認ID(承認の段) [定義:無 必要:無]
	- approval [定義:無 必要:無]
		- mstrApprovalId / 承認ID [定義:無 必要:無]
		- priority / 順位 [定義:無 必要:無]
		- symbol / リニアシンボル [定義:無 必要:有] (共通列)
		- labels [定義:無 必要:無]
			- sharedAppellationsId / 呼称セットID [定義:無 必要:無]
			- sharedDictionaryBySharedDictionaryNameId [定義:無 必要:無]
				- sharedDictionaryId / 共有辞書ID [定義:無 必要:無]
				- value [定義:無 必要:無]
					- nodes [定義:無 必要:無]
						- dictionaryValue / 値 [定義:無 必要:無]
	- approvalPriority / 承認の順位(小さい順に承認する。同じ順位は並行) [定義:無 必要:無]
	- period / 承認の期限 [定義:無 必要:無]
	- isDocument / 対象が文書 [定義:無 必要:無]
	- isComplaint / 対象が異常 [定義:無 必要:無]
	- isDisposal / 対象が異常の処置 [定義:無 必要:無]
	- isRecurrencePrevention / 対象が再発防止 [定義:無 必要:無]
	- isOrder / 対象が受注 [定義:無 必要:無]
	- isPurchase / 対象が発注 [定義:無 必要:無]
	- isUnrecognized / 対象が非計上発注 [定義:無 必要:無]
	- isShippingOrder / 対象が出荷オーダー(出荷予定) [定義:無 必要:無]
	- mstrDocumentId / 対象の文書ID [定義:無 必要:無]
	- transComplaintId / 対象の異常ID [定義:無 必要:無]
	- transDisposalId / 対象の処置ID [定義:無 必要:無]
	- transRecurrencePreventionId / 対象の再発防止ID [定義:無 必要:無]
	- transOrderId / 対象の受注ID [定義:無 必要:無]
	- transPurchaseId / 対象の発注ID [定義:無 必要:無]
	- transUnrecognizedId / 対象の非計上ID [定義:無 必要:無]
	- transShippingOrderId / 対象の出荷オーダーID [定義:無 必要:無]
	- targetSymbol / 対象のリニアシンボル [定義:無 必要:無]
	- applicantStaffId / 申請者(対象の登録者)の担当者ID [定義:無 必要:無]
	- applicant [定義:無 必要:無]
		- infoStaffId / 担当者ID [定義:無 必要:無]
		- code / 担当者コード [定義:無 必要:無]
		- symbol / リニアシンボル [定義:無 必要:有] (共通列)
		- labels [定義:無 必要:無]
			- sharedAppellationsId / 呼称セットID [定義:無 必要:無]
			- sharedDictionaryBySharedDictionaryNameId [定義:無 必要:無]
				- sharedDictionaryId / 共有辞書ID [定義:無 必要:無]
				- value [定義:無 必要:無]
					- nodes [定義:無 必要:無]
						- dictionaryValue / 値 [定義:無 必要:無]
	- appliedAt / 申請日時(対象の登録の日時) [定義:無 必要:無]
	- approver / ログイン中の担当者がこの段の承認の該当者 [定義:無 必要:無]
	- actionable / 承認できる状態(順位が小さい段がすべて承認済み) [定義:無 必要:無]

## 共通列
- 必要: 
- 含む: 
- モレ: 
- ダブリ: 

## 画面の項目
- 表示: 
- モデルに無い(モレ): 
- 重複して結び付く(ダブリ): 

## テストの実行(履歴)
- プロパティ/approval.symbol: 未実施
- プロパティ/applicant.symbol: 未実施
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

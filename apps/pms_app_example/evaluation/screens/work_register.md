# 実績登録(/wr)

- 機能: work_record
- 画面のコード: 

## モデルのプロパティ(物理名 / 論理名 / 画面に定義 / 画面に必要)
- packages/model_providers/work_record_model/lib/src/graphql/register_work_plan_page/register_work_plan_page_read.graphql
	- transWorkPlanId / 生産計画詳細ID [定義:無 必要:無]
	- transOperationsPlanId / 生産計画ID [定義:無 必要:無]
	- symbol / リニアシンボル [定義:無 必要:有] (共通列)
	- sequence / 工程順 [定義:無 必要:無]
	- startAt / 開始予定 [定義:無 必要:無]
	- completionAt / 完了予定 [定義:無 必要:無]
	- task [定義:無 必要:無]
		- mstrTaskId / 工程ID [定義:無 必要:無]
		- labels [定義:無 必要:無]
			- sharedAppellationsId / 呼称セットID [定義:無 必要:無]
			- sharedDictionaryBySharedDictionaryNameId [定義:無 必要:無]
				- sharedDictionaryId / 共有辞書ID [定義:無 必要:無]
				- value [定義:無 必要:無]
					- nodes [定義:無 必要:無]
						- dictionaryValue / 値 [定義:無 必要:無]
	- register [定義:無 必要:無]
		- nodes [定義:無 必要:無]
			- targetId [定義:無 必要:無]
			- quantity [定義:無 必要:無]
			- doneQuantity [定義:無 必要:無]
			- remainingQuantity [定義:無 必要:無]
			- inProgress [定義:無 必要:無]
			- registrable [定義:無 必要:無]
			- stopped [定義:無 必要:無]
			- closed [定義:無 必要:無]

## 共通列
- 必要: historyInfoStaffByUpdateUser, remarks, remove, symbol, updateAt
- 含む: symbol
- モレ: historyInfoStaffByUpdateUser, remarks, remove, updateAt
- ダブリ: 

## 画面の項目
- 表示: 
- モデルに無い(モレ): 
- 重複して結び付く(ダブリ): 

## テストの実行(履歴)
- プロパティ/symbol: 未実施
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

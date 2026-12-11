# 帳票(/report)

- 機能: report
- 画面のコード: GR

## モデルのプロパティ(物理名 / 論理名 / 画面に定義 / 画面に必要)
- packages/model_providers/report_model/lib/src/graphql/report_for_screen_page/report_for_screen_page_read.graphql
	- mstrReportId / レポートID [定義:無 必要:無]
	- symbol / リニアシンボル [定義:無 必要:有] (共通列)
	- code / コード [定義:無 必要:無]
	- isDefault / 標準(画面ごとに 1 件まで) [定義:無 必要:無]
	- isRecord / レコードレポート(1 件を出す。false はリストレポート) [定義:無 必要:無]
	- revision / レビジョン [定義:無 必要:無] (共通列)
	- infoAccessPathId / アクセスパスID [定義:無 必要:無]
	- usecasePath / 画面のパス(アクセスパス) [定義:無 必要:無]
	- labels [定義:無 必要:無]
		- sharedAppellationsId / 呼称セットID [定義:無 必要:無]
		- sharedDictionaryBySharedDictionaryNameId [定義:無 必要:無]
			- sharedDictionaryId / 共有辞書ID [定義:無 必要:無]
			- value [定義:無 必要:無]
				- nodes [定義:無 必要:無]
					- dictionaryValue / 値 [定義:無 必要:無]
	- transFileId / ファイルID [定義:無 必要:無]
	- fileName / ファイル名 [定義:無 必要:無]
	- fileMediaType / ファイルの種類 [定義:無 必要:無]
	- hasFile / ファイルがある [定義:無 必要:無]
	- remarks / 備考 [定義:無 必要:無] (共通列)
	- updateAt / 更新日時 [定義:無 必要:有] (共通列)

## 共通列
- 必要: remarks, revision, symbol, updateAt
- 含む: remarks, revision, symbol, updateAt
- モレ: 
- ダブリ: 

## 画面の項目
- 表示: 
- モデルに無い(モレ): 
- 重複して結び付く(ダブリ): 

## テストの実行(履歴)
- プロパティ/symbol: 未実施
- プロパティ/updateAt: 未実施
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

# 作業実績の選択(台帳・編集)(/e/workrecpick)

- 機能: work_record
- 画面のコード: WP

## モデルのプロパティ(物理名 / 論理名 / 画面に定義 / 画面に必要)
- packages/model_providers/work_record_model/lib/src/graphql/work_record_pick_page/work_record_pick_page_read.graphql
	- transWorkRecordId / 作業実績ID [定義:無 必要:無]
	- symbol / リニアシンボル [定義:無 必要:有] (共通列)
	- nthTime / 回数 [定義:有 必要:有]
	- startAt / 開始 [定義:有 必要:有]
	- qty / 作業数量 [定義:有 必要:有]

## 共通列
- 必要: historyInfoStaffByUpdateUser, remarks, remove, symbol, updateAt
- 含む: symbol
- モレ: historyInfoStaffByUpdateUser, remarks, remove, updateAt
- ダブリ: 

## 画面の項目
- 表示: nth_time, qty, start_at, symbol, update_at, update_user_name, update_user_pronunciation
- モデルに無い(モレ): symbol, update_at, update_user_name, update_user_pronunciation
- 重複して結び付く(ダブリ): 

## テストの実行(履歴)
- プロパティ/symbol: 未実施
- プロパティ/nthTime: 未実施
- プロパティ/startAt: 未実施
- プロパティ/qty: 未実施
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

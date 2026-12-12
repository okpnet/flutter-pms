# 品目仕入先(台帳・編集)(/e/itemsupplier)

- 機能: item
- 画面のコード: IS

## モデルのプロパティ(物理名 / 論理名 / 画面に定義 / 画面に必要)
- packages/model_providers/item_model/lib/src/graphql/item_supplier_page/item_supplier_page_read.graphql
	- mstrItemSupplierId / 品目仕入先ID [定義:無 必要:無]
	- mstrItemId / 品目 [定義:無 必要:無]
	- mstrStakeholderId / 仕入先 [定義:無 必要:無]
	- priority / 優先順位 [定義:無 必要:無]
	- supplierItemCode / 仕入先品番 [定義:無 必要:無]
	- qualityInspectionTime / 標準検品時間 [定義:無 必要:無]
		- seconds [定義:無 必要:無]
		- minutes [定義:無 必要:無]
		- hours [定義:無 必要:無]
		- days [定義:無 必要:無]
		- months [定義:無 必要:無]
		- years [定義:無 必要:無]
	- deliveryTime / デリバリータイム [定義:無 必要:無]
		- seconds [定義:無 必要:無]
		- minutes [定義:無 必要:無]
		- hours [定義:無 必要:無]
		- days [定義:無 必要:無]
		- months [定義:無 必要:無]
		- years [定義:無 必要:無]
	- minimumLotSize / 最小発注ロット [定義:無 必要:無]
	- cost / 単価 [定義:有 必要:有]
	- askingPrice / 言い値区分 [定義:無 必要:無]
	- revision / レビジョン [定義:無 必要:無] (共通列)
	- symbol / リニアシンボル [定義:無 必要:有] (共通列)
	- remarks / 備考 [定義:無 必要:無] (共通列)
	- updateAt / 更新日時 [定義:有 必要:有] (共通列)
	- remove / 削除 [定義:無 必要:無] (共通列)

## 共通列
- 必要: historyInfoStaffByUpdateUser, remarks, remove, revision, symbol, updateAt
- 含む: remarks, remove, revision, symbol, updateAt
- モレ: historyInfoStaffByUpdateUser
- ダブリ: 

## 画面の項目
- 表示: asking, cost, cost_base, days, lot, rate_provisional, supplier, update_at, update_user_name, update_user_pronunciation
- モデルに無い(モレ): asking, cost_base, days, lot, rate_provisional, supplier, update_user_name, update_user_pronunciation
- 重複して結び付く(ダブリ): 

## テストの実行(履歴)
- プロパティ/cost: 未実施
- プロパティ/symbol: 未実施
- プロパティ/updateAt: 未実施
- モデル/共通列(モレ・ダブリ): 未実施
- モデル/画面の項目との一致(モレ・ダブリ): 未実施
- 機能/テーブル・行・セル: NC
	- 2026-12-12T21:59:24.924195 NC [相違] テーブルライブラリのテーブルinテーブル(子テーブル)で明細を表現してください。タイルではなく、テーブルライブラリのテーブルを使用してください。
- 機能/インプット(テキスト・チェックボックス・セレクトなど): 未実施
- 機能/ダイアログ: 未実施
- 機能/ローディング: 未実施
- 動作/クリック・タップ: 未実施
- 動作/スクロール・スライド: 未実施
- 動作/フォーカス: 未実施
- その他: NC
	- 2026-12-12T11:23:19.144959 NC [モレ・相違・不足・改善] 画面が無い

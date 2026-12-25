-- 20261225_0004 返品の履歴のビュー v_return_history
-- 返品明細(trans_return_detail)に、伝票(trans_return)の返品日・相手先・区分と、区分の向き(receive)をつなぐ。
-- 画面(返品の履歴の台帳)が、返品日の並べ替え・ページ分け・絞り込みを DB で行うため(明細は返品日を持たない)。
-- 流し方: 管理者のロールで流したあと、script/09_grant_test.sql を流す(所有者・権限)。
SET search_path TO tests, public;

CREATE OR REPLACE VIEW tests.v_return_history AS
SELECT
    d.trans_return_detail_id
    , d.trans_return_id
    , r.code
    , r.return_at
    , r.return_kind_id
    , k.receive
    , r.stakeholder_id
    , r.trans_order_id
    , r.trans_purchase_id
    , d.item_id
    , d.quantity
    , d.replacement
    , r.reason
    , d.symbol
FROM tests.trans_return_detail AS d
INNER JOIN tests.trans_return AS r
    ON r.trans_return_id = d.trans_return_id AND r.remove IS FALSE
INNER JOIN tests.mstr_return_kind AS k
    ON k.mstr_return_kind_id = r.return_kind_id
WHERE d.remove IS FALSE;

COMMENT ON VIEW tests.v_return_history IS '@primaryKey trans_return_detail_id
@foreignKey (trans_return_detail_id) references trans_return_detail (trans_return_detail_id)
@foreignKey (trans_return_id) references trans_return (trans_return_id)
@foreignKey (return_kind_id) references mstr_return_kind (mstr_return_kind_id)
@foreignKey (stakeholder_id) references mstr_stakeholder (mstr_stakeholder_id)
@foreignKey (item_id) references mstr_item (mstr_item_id)
返品の履歴。1 行 = 返品明細(取り消していない伝票・明細だけ)。receive は返品区分の向き(true = 顧客からの返品、false = 仕入先・外注先への返品)。';

-- 20261225_0006 品目の検索用の文字(item_search_text)を、受注明細の残・発注明細の残のビューへ足す
-- 受注明細・発注明細の台帳が 500 件を超えるとき、検索窓の文字を DB で探す(IQueryableEntityRepository)。
-- 列は最後に足すだけ(CREATE OR REPLACE VIEW。元の列・コメント・権限は変わらない)。0005 の関数 item_search_text を使う。
-- 流し方: 管理者のロールで流したあと、script/09_grant_test.sql を流す。
SET search_path TO tests, public;

CREATE OR REPLACE VIEW tests.v_order_detail_balance AS
-- 受注明細の残 (MRP の需要の数え方)  claude/131
-- remaining_quantity : 数量 − キャンセル数量 − 出荷済み ＋ 代品ありの返品
-- open_quantity      : 停止中は 0 (MRP は停止中の受注明細を凍結する)
-- cancel_closed      : キャンセル数量 > 0 かつ 残 0 (全部キャンセル済み)
-- settlement_amount  : 途中精算の合計 (受注金額に加える。精算1件 = 請求書1行)
-- 返品は入出庫判定区分マスタの receive = true (顧客からの返品) だけを数える
SELECT
    od.trans_order_detail_id
    , od.symbol
    , od.trans_order_id
    , od.item_id
    , od.stop
    , od.customer_property
    , od.quantity
    , od.cancel_quantity
    , COALESCE(sh.q, 0) AS shipped_quantity
    , COALESCE(rt.q, 0) AS returned_quantity
    , COALESCE(rt.q_rep, 0) AS replacement_quantity
    , GREATEST(od.quantity - od.cancel_quantity - COALESCE(sh.q, 0) + COALESCE(rt.q_rep, 0), 0) AS remaining_quantity
    , CASE WHEN od.stop THEN 0
           ELSE GREATEST(od.quantity - od.cancel_quantity - COALESCE(sh.q, 0) + COALESCE(rt.q_rep, 0), 0) END AS open_quantity
    , (od.cancel_quantity > 0
       AND od.quantity - od.cancel_quantity - COALESCE(sh.q, 0) + COALESCE(rt.q_rep, 0) <= 0) AS cancel_closed
    , COALESCE(st.amount, 0) AS settlement_amount
    , tests.item_search_text(od.item_id) AS item_search_text
FROM tests.trans_order_detail AS od
LEFT JOIN LATERAL (
    SELECT SUM(r.shipping_quantity) AS q
    FROM tests.trans_shipping_order_detail AS sd
    INNER JOIN tests.trans_shipping_order_detail_record AS r
        ON r.trans_shipping_order_detail_id = sd.trans_shipping_order_detail_id AND r.remove IS FALSE
    WHERE sd.trans_order_detail_id = od.trans_order_detail_id AND sd.remove IS FALSE
) AS sh ON TRUE
LEFT JOIN LATERAL (
    SELECT SUM(d.quantity) AS q, SUM(d.quantity) FILTER (WHERE d.replacement) AS q_rep
    FROM tests.trans_return_detail AS d
    INNER JOIN tests.trans_return AS h ON h.trans_return_id = d.trans_return_id AND h.remove IS FALSE
    INNER JOIN tests.mstr_return_kind AS k ON k.mstr_return_kind_id = h.return_kind_id AND k.receive IS TRUE
    WHERE d.trans_order_detail_id = od.trans_order_detail_id AND d.remove IS FALSE
) AS rt ON TRUE
LEFT JOIN LATERAL (
    SELECT SUM(s.amount) AS amount FROM tests.trans_order_detail_settlement AS s
    WHERE s.trans_order_detail_id = od.trans_order_detail_id AND s.remove IS FALSE
) AS st ON TRUE
WHERE od.remove IS FALSE;

COMMENT ON COLUMN tests.v_order_detail_balance.item_search_text IS '品目の検索用の文字(品目コード・全言語の名称・読み。部分一致の検索だけに使う)';

CREATE OR REPLACE VIEW tests.v_purchase_detail_balance AS
-- 発注明細の残 (MRP の供給の数え方)  claude/131
-- remaining_quantity : 数量 − キャンセル数量 − 受入済み ＋ 代品ありの返品(仕入先・外注先への返品)
-- open_quantity      : 停止中は 0
-- is_outsource       : 外注加工 (生産計画明細から参照される発注明細)。品目の供給ではない
-- 返品は入出庫判定区分マスタの receive = false (仕入先・外注先への返品) だけを数える
SELECT
    pd.trans_purchase_detail_id
    , pd.symbol
    , pd.trans_purchase_id
    , pd.item_id
    , pd.stop
    , pd.material_supply
    , pd.paid_supply
    , EXISTS (SELECT 1 FROM tests.trans_work_plan AS wp
              WHERE wp.trans_purchase_detail_id = pd.trans_purchase_detail_id AND wp.remove IS FALSE) AS is_outsource
    , COALESCE(pd.quantity, 0) AS quantity
    , pd.cancel_quantity
    , COALESCE(rc.q, 0) AS received_quantity
    , COALESCE(rt.q, 0) AS returned_quantity
    , COALESCE(rt.q_rep, 0) AS replacement_quantity
    , GREATEST(COALESCE(pd.quantity, 0) - pd.cancel_quantity - COALESCE(rc.q, 0) + COALESCE(rt.q_rep, 0), 0) AS remaining_quantity
    , CASE WHEN pd.stop THEN 0
           ELSE GREATEST(COALESCE(pd.quantity, 0) - pd.cancel_quantity - COALESCE(rc.q, 0) + COALESCE(rt.q_rep, 0), 0) END AS open_quantity
    , (pd.cancel_quantity > 0
       AND COALESCE(pd.quantity, 0) - pd.cancel_quantity - COALESCE(rc.q, 0) + COALESCE(rt.q_rep, 0) <= 0) AS cancel_closed
    , tests.item_search_text(pd.item_id) AS item_search_text
FROM tests.trans_purchase_detail AS pd
LEFT JOIN LATERAL (
    SELECT SUM(r.quantity) AS q FROM tests.trans_purchase_rec AS r
    WHERE r.trans_purchase_detail_id = pd.trans_purchase_detail_id AND r.remove IS FALSE
) AS rc ON TRUE
LEFT JOIN LATERAL (
    SELECT SUM(d.quantity) AS q, SUM(d.quantity) FILTER (WHERE d.replacement) AS q_rep
    FROM tests.trans_return_detail AS d
    INNER JOIN tests.trans_return AS h ON h.trans_return_id = d.trans_return_id AND h.remove IS FALSE
    INNER JOIN tests.mstr_return_kind AS k ON k.mstr_return_kind_id = h.return_kind_id AND k.receive IS FALSE
    WHERE d.trans_purchase_detail_id = pd.trans_purchase_detail_id AND d.remove IS FALSE
) AS rt ON TRUE
WHERE pd.remove IS FALSE;

COMMENT ON COLUMN tests.v_purchase_detail_balance.item_search_text IS '品目の検索用の文字(品目コード・全言語の名称・読み。部分一致の検索だけに使う)';

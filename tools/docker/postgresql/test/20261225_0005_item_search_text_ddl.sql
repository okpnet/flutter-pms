-- 20261225_0005 品目の検索用の文字(item_search_text)を、出荷実績の金額・支給明細の残・ロットの評価のビューへ足す
-- 台帳が 500 件を超えるとき、検索窓の文字を DB で探す(IQueryableEntityRepository)。名称は言語ごとに辞書に持つため、
-- 品目コード・全言語の名称・読みを空白でつないだ文字を、ビューの最後の列 item_search_text に出す(部分一致の検索だけに使う。表示の名称には使わない)。
-- 列は最後に足すだけ(CREATE OR REPLACE VIEW。元の列・コメント・権限は変わらない)。
-- 流し方: 管理者のロールで流したあと、script/09_grant_test.sql を流す(新しい関数の所有者・権限)。
SET search_path TO tests, public;

CREATE OR REPLACE FUNCTION tests.item_search_text(p_item_id uuid) RETURNS text AS $$
BEGIN
    RETURN (
        SELECT concat_ws(' ', i.code,
            (SELECT string_agg(dv.dictionary_value, ' ' ORDER BY dv.dictionary_value)
               FROM tests.shared_appellations AS a
               INNER JOIN tests.shared_dictionary_value AS dv
                   ON dv.shared_dictionary_id IN (a.shared_dictionary_name_id, a.shared_dictionary_pronunciation_id) AND dv.remove IS FALSE
              WHERE a.shared_appellations_id = i.names))
          FROM tests.mstr_item AS i
         WHERE i.mstr_item_id = p_item_id
    );
END
$$ LANGUAGE plpgsql STABLE;

COMMENT ON FUNCTION tests.item_search_text(uuid) IS '@omit
品目の検索用の文字(品目コード・全言語の名称・読みを空白でつないだもの)。ビューの item_search_text 列に使う';

CREATE OR REPLACE VIEW tests.v_shipping_record_amount AS
SELECT
    r.trans_shipping_order_detail_record_id
    , o.stakeholder_id AS customer_id
    , od.trans_order_detail_id
    , od.item_id
    , r.shipping_date
    , r.shipping_quantity
    , h.mstr_currency_id
    , cu.code AS currency_code
    , cu.currency_symbol
    , tests.acceptance_date(h.acceptance_day, r.shipping_date::date) AS rate_date
    , ROUND(COALESCE(r.shipping_quantity, 0) * COALESCE(od.fixed_price, od.unit_price, 0) + COALESCE(od.price_adjustment, 0) * COALESCE(COALESCE(r.shipping_quantity, 0) / NULLIF(od.quantity, 0), 0), 2) AS amount
    , tests.currency_rate_at(h.mstr_currency_id, tests.acceptance_date(h.acceptance_day, r.shipping_date::date)) AS rate
    , tests.currency_rate_provisional(h.mstr_currency_id, tests.acceptance_date(h.acceptance_day, r.shipping_date::date)) AS provisional
    , tests.currency_to_base(ROUND(COALESCE(r.shipping_quantity, 0) * COALESCE(od.fixed_price, od.unit_price, 0) + COALESCE(od.price_adjustment, 0) * COALESCE(COALESCE(r.shipping_quantity, 0) / NULLIF(od.quantity, 0), 0), 2), h.mstr_currency_id, tests.acceptance_date(h.acceptance_day, r.shipping_date::date)) AS amount_base
    , r.symbol
    , tests.item_search_text(od.item_id) AS item_search_text
FROM tests.trans_shipping_order_detail_record AS r
INNER JOIN tests.trans_shipping_order_detail AS sd ON sd.trans_shipping_order_detail_id = r.trans_shipping_order_detail_id
INNER JOIN tests.trans_order_detail AS od ON od.trans_order_detail_id = sd.trans_order_detail_id
INNER JOIN tests.trans_order AS o ON o.trans_order_id = od.trans_order_id
INNER JOIN tests.history_mstr_stakeholder AS h ON h.history_id = o.stakeholder_history_id AND h.mstr_stakeholder_id = o.stakeholder_id
INNER JOIN tests.mstr_currency AS cu ON cu.mstr_currency_id = h.mstr_currency_id
WHERE r.remove IS FALSE;

COMMENT ON COLUMN tests.v_shipping_record_amount.item_search_text IS '品目の検索用の文字(品目コード・全言語の名称・読み。部分一致の検索だけに使う)';

CREATE OR REPLACE VIEW tests.v_supply_detail_balance AS
-- 支給明細の残  claude/131
-- remaining_quantity : receive = true (受ける支給) は 予定 − 受け入れたロットの数量 (MRP の支給予定)
--                      receive = false (渡す・返す・譲渡) は 予定 − つないだ数量
-- current_quantity   : つないだロット(+ の行)の今の数量
--                      受ける支給 → 自社にまだある顧客支給材 / 発注先へ渡した支給 → 発注先にまだある数量
-- paid_supply        : 有償支給 (発注先の所有にする支給)。false は無償
-- paid_by_switch     : 無償から切り替えた有償 (発注先の責任による再生産。起因の異常あり)
-- paid_amount        : 有償支給の請求額 = 数量 × 単価 (支給明細1件 = 請求書1行)
SELECT
    sd.trans_supply_detail_id
    , sd.symbol
    , sd.trans_supply_id
    , s.stakeholder_id
    , s.receive
    , s.counterpart_owns
    , s.company_owns
    , (s.counterpart_owns AND s.trans_purchase_id IS NOT NULL) AS paid_supply
    , (s.counterpart_owns AND s.trans_purchase_id IS NOT NULL AND s.trans_complaint_id IS NOT NULL) AS paid_by_switch
    , sd.unit_price
    , CASE WHEN s.counterpart_owns AND s.trans_purchase_id IS NOT NULL
           THEN ROUND(sd.quantity * COALESCE(sd.unit_price, 0), 2) END AS paid_amount
    , sd.item_id
    , sd.trans_order_detail_id
    , sd.trans_purchase_detail_id
    , sd.trans_resource_plan_id
    , sd.scheduled_at
    , sd.quantity
    , COALESCE(x.lot_quantity, 0) AS linked_lot_quantity
    , COALESCE(x.issue_quantity, 0) AS linked_issue_quantity
    , GREATEST(sd.quantity - CASE WHEN s.receive THEN COALESCE(x.lot_quantity, 0)
                                  ELSE COALESCE(x.lot_quantity, 0) + COALESCE(x.issue_quantity, 0) END, 0) AS remaining_quantity
    , COALESCE(x.current_quantity, 0) AS current_quantity
    , tests.item_search_text(sd.item_id) AS item_search_text
FROM tests.trans_supply_detail AS sd
INNER JOIN tests.trans_supply AS s ON s.trans_supply_id = sd.trans_supply_id AND s.remove IS FALSE
LEFT JOIN LATERAL (
    SELECT
        SUM(v.quantity) FILTER (WHERE v.quantity > 0 AND v.adjustment IS NOT TRUE) AS lot_quantity
        , SUM(-v.quantity) FILTER (WHERE v.quantity < 0) AS issue_quantity
        , SUM(l.quantity) AS current_quantity
    FROM tests.trans_supply_visiter AS sv
    INNER JOIN tests.trans_visiter AS v ON v.trans_visiter_id = sv.trans_visiter_id AND v.remove IS FALSE
    LEFT JOIN tests.v_visiter_lot AS l ON l.trans_visiter_id = v.trans_visiter_id
    WHERE sv.trans_supply_detail_id = sd.trans_supply_detail_id AND sv.remove IS FALSE
) AS x ON TRUE
WHERE sd.remove IS FALSE;

COMMENT ON COLUMN tests.v_supply_detail_balance.item_search_text IS '品目の検索用の文字(品目コード・全言語の名称・読み。部分一致の検索だけに使う)';

CREATE OR REPLACE VIEW tests.v_visiter_valuation AS
SELECT
    vi.trans_visiter_id
    , vi.symbol
    , vi.item_id
    , uc.item_code
    , vi.quantity
    , vi.held
    , (ow.owner_stakeholder_id IS NOT NULL) AS external_owned
    , (ow.owner_stakeholder_id IS NULL AND COALESCE(sp.company_owns, FALSE)) AS transferred
    , (ow.owner_stakeholder_id IS NULL) AS evaluated
    , uc.unit_cost
    , CASE
        WHEN ow.owner_stakeholder_id IS NOT NULL THEN NULL
        WHEN COALESCE(sp.company_owns, FALSE) THEN 0
        ELSE uc.unit_cost
      END::numeric(14,2) AS unit_value
    , (vi.quantity * CASE
        WHEN ow.owner_stakeholder_id IS NOT NULL THEN 0
        WHEN COALESCE(sp.company_owns, FALSE) THEN 0
        ELSE COALESCE(uc.unit_cost, 0)
      END)::numeric(14,2) AS amount
    , tests.item_search_text(vi.item_id) AS item_search_text
FROM tests.v_mrp_visiter_item AS vi
LEFT JOIN tests.v_item_unit_cost AS uc ON uc.item_id = vi.item_id
LEFT JOIN tests.trans_visiter_owner AS ow
    ON ow.trans_visiter_id = vi.trans_visiter_id AND ow.remove IS FALSE
LEFT JOIN tests.trans_supply_detail AS sd
    ON sd.trans_supply_detail_id = ow.trans_supply_detail_id
LEFT JOIN tests.trans_supply AS sp
    ON sp.trans_supply_id = sd.trans_supply_id
WHERE vi.finished AND vi.item_count = 1 AND vi.item_id IS NOT NULL AND vi.quantity > 0;

COMMENT ON COLUMN tests.v_visiter_valuation.item_search_text IS '品目の検索用の文字(品目コード・全言語の名称・読み。部分一致の検索だけに使う)';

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
    , tests.item_search_text(d.item_id) AS item_search_text
FROM tests.trans_return_detail AS d
INNER JOIN tests.trans_return AS r
    ON r.trans_return_id = d.trans_return_id AND r.remove IS FALSE
INNER JOIN tests.mstr_return_kind AS k
    ON k.mstr_return_kind_id = r.return_kind_id
WHERE d.remove IS FALSE;

COMMENT ON COLUMN tests.v_return_history.item_search_text IS '品目の検索用の文字(品目コード・全言語の名称・読み。部分一致の検索だけに使う)';

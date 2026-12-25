-- 20261225_0007 外注工程の受入で入庫したロットの品目を引く(v_mrp_visiter_item)
-- 外注工程(作業計画に結び付く発注明細)の受入ロットは、これまで品目が空で、在庫(v_item_on_hand)に出なかった。
-- 受入の経路に「作業計画 → 生産計画 → 資材計画の品目」を足す。最後の工程なら完成品(finished)、途中の工程なら仕掛品。
-- 列・コメント・権限は変わらない(CREATE OR REPLACE VIEW。分岐を足すだけ)。
-- 流し方: 管理者のロールで流す(ビューの所有者は変わらない。新しい関数は無い)。
SET search_path TO tests, public;

CREATE OR REPLACE VIEW tests.v_mrp_visiter_item AS
WITH og AS (
    -- 品目は、自分または一番近い分割元の入庫のつなぎ(受入実績・作業実績・支給・返品)で決める
    SELECT lg.trans_visiter_id, lg.depth, pd.item_id, TRUE AS finished
    FROM tests.v_visiter_lineage AS lg
    INNER JOIN tests.trans_purchase_rec_visiter AS prv
        ON prv.trans_visiter_id = lg.ancestor_visiter_id AND prv.remove IS FALSE
    INNER JOIN tests.trans_purchase_rec AS r
        ON r.trans_purchase_rec_id = prv.trans_purchase_rec_id AND r.remove IS FALSE
    INNER JOIN tests.trans_purchase_detail AS pd
        ON pd.trans_purchase_detail_id = r.trans_purchase_detail_id
    WHERE NOT EXISTS (SELECT 1 FROM tests.trans_work_plan AS w
                      WHERE w.trans_purchase_detail_id = pd.trans_purchase_detail_id AND w.remove IS FALSE)
    UNION ALL
    -- 外注工程の受入 (作業計画に結び付く発注明細)。品目は、作業計画 → 生産計画 → 資材計画の品目。最後の工程なら完成品
    SELECT lg.trans_visiter_id, lg.depth, rp.item_id,
           COALESCE(wp.sequence, 1) >= (SELECT MAX(COALESCE(w2.sequence, 1)) FROM tests.trans_work_plan AS w2
                                        WHERE w2.trans_operations_plan_id = wp.trans_operations_plan_id AND w2.remove IS FALSE)
    FROM tests.v_visiter_lineage AS lg
    INNER JOIN tests.trans_purchase_rec_visiter AS prv
        ON prv.trans_visiter_id = lg.ancestor_visiter_id AND prv.remove IS FALSE
    INNER JOIN tests.trans_purchase_rec AS r
        ON r.trans_purchase_rec_id = prv.trans_purchase_rec_id AND r.remove IS FALSE
    INNER JOIN tests.trans_work_plan AS wp
        ON wp.trans_purchase_detail_id = r.trans_purchase_detail_id AND wp.remove IS FALSE
    INNER JOIN tests.trans_operations_plan AS op ON op.trans_operations_plan_id = wp.trans_operations_plan_id
    INNER JOIN tests.trans_resource_plan AS rp ON rp.trans_resource_plan_id = op.trans_resource_plan_id
    UNION ALL
    SELECT lg.trans_visiter_id, lg.depth, rp.item_id,
           COALESCE(wp.sequence, 1) >= (SELECT MAX(COALESCE(w2.sequence, 1)) FROM tests.trans_work_plan AS w2
                                        WHERE w2.trans_operations_plan_id = wp.trans_operations_plan_id AND w2.remove IS FALSE)
    FROM tests.v_visiter_lineage AS lg
    INNER JOIN tests.trans_work_record_visiter AS wrv
        ON wrv.trans_visiter_id = lg.ancestor_visiter_id AND wrv.remove IS FALSE
    INNER JOIN tests.trans_work_record AS wr
        ON wr.trans_work_record_id = wrv.trans_work_record_id AND wr.remove IS FALSE
    INNER JOIN tests.trans_work_plan AS wp ON wp.trans_work_plan_id = wr.trans_work_plan_id
    INNER JOIN tests.trans_operations_plan AS op ON op.trans_operations_plan_id = wp.trans_operations_plan_id
    INNER JOIN tests.trans_resource_plan AS rp ON rp.trans_resource_plan_id = op.trans_resource_plan_id
    UNION ALL
    -- 支給で入庫した在庫 (顧客支給材・発注先からの戻り)。入庫の行(分割元の無い + の行)だけ  claude/131
    SELECT lg.trans_visiter_id, lg.depth, sd.item_id, TRUE
    FROM tests.v_visiter_lineage AS lg
    INNER JOIN tests.trans_supply_visiter AS sv
        ON sv.trans_visiter_id = lg.ancestor_visiter_id AND sv.remove IS FALSE
    INNER JOIN tests.trans_visiter AS av
        ON av.trans_visiter_id = sv.trans_visiter_id AND av.quantity > 0 AND av.parent_trans_visiter_id IS NULL
    INNER JOIN tests.trans_supply_detail AS sd
        ON sd.trans_supply_detail_id = sv.trans_supply_detail_id AND sd.remove IS FALSE
    UNION ALL
    -- 返品で入庫した在庫 (顧客からの返品)。入庫の行だけ  claude/131
    SELECT lg.trans_visiter_id, lg.depth, rd.item_id, TRUE
    FROM tests.v_visiter_lineage AS lg
    INNER JOIN tests.trans_return_visiter AS rv
        ON rv.trans_visiter_id = lg.ancestor_visiter_id AND rv.remove IS FALSE
    INNER JOIN tests.trans_visiter AS av
        ON av.trans_visiter_id = rv.trans_visiter_id AND av.quantity > 0 AND av.parent_trans_visiter_id IS NULL
    INNER JOIN tests.trans_return_detail AS rd
        ON rd.trans_return_detail_id = rv.trans_return_detail_id AND rd.remove IS FALSE
), nearest AS (
    SELECT og.*, MIN(og.depth) OVER (PARTITION BY og.trans_visiter_id) AS min_depth
    FROM og
)
SELECT
    l.trans_visiter_id
    , l.symbol
    , MIN(n.item_id::text)::uuid AS item_id
    , COUNT(DISTINCT n.item_id)::integer AS item_count
    , COALESCE(BOOL_OR(n.finished), FALSE) AS finished
    , l.quantity
    , l.release
    , l.open_complaint_count
    , (l.release IS NOT TRUE OR l.open_complaint_count > 0) AS held
FROM tests.v_visiter_lot AS l
INNER JOIN tests.trans_container AS c
    ON c.trans_container_id = l.trans_container_id AND c.remove IS FALSE
LEFT JOIN nearest AS n
    ON n.trans_visiter_id = l.trans_visiter_id AND n.depth = n.min_depth
GROUP BY l.trans_visiter_id, l.symbol, l.quantity, l.release, l.open_complaint_count;

-- 20261226_0003 スキップの警告のビュー(v_work_plan_skip・v_order_detail_skip)
-- 前の工程(同じ生産計画で工程順が小さい)に実績が無いまま、後の工程に実績を登録したとき、警告を出すための判定。
-- 登録は止めない(警告だけ)。前の工程に実績が付けば、警告は消える。最後の工程まで続く。出荷(受注明細)にも、有無を出す。
-- 新しいビューを足すだけ(既存のビュー・関数は変えない)。流し方: 管理者のロールで流したあと、script/09_grant_test.sql を流す。
-- PostGraphile の再起動が要る(新しいビュー)。
SET search_path TO tests, public;

CREATE VIEW tests.v_work_plan_skip AS
WITH rec AS (
    -- 実績があるか: 作業実績(有効)、外注の工程は発注明細の受入実績(有効)
    SELECT wp.trans_work_plan_id
         , (EXISTS (SELECT 1 FROM tests.trans_work_record AS wr
                    WHERE wr.trans_work_plan_id = wp.trans_work_plan_id AND wr.remove IS FALSE)
            OR (wp.trans_purchase_detail_id IS NOT NULL
                AND EXISTS (SELECT 1 FROM tests.trans_purchase_rec AS pr
                            WHERE pr.trans_purchase_detail_id = wp.trans_purchase_detail_id AND pr.remove IS FALSE))) AS has_record
    FROM tests.trans_work_plan AS wp
    WHERE wp.remove IS FALSE
)
SELECT
    wp.trans_work_plan_id
    , wp.symbol
    , wp.trans_operations_plan_id
    , r.trans_order_detail_id
    , rec.has_record
    -- 前の工程(同じ生産計画で工程順が小さい)に、実績が無いものがあるか。実績が付くまで、最後の工程まで続く
    , (s.skipped_count > 0) AS skipped_before
    , s.skipped_count
    , s.skipped_symbols
    -- スキップして実績を登録したか(この作業指示に実績があり、前の工程に実績が無い)
    , (s.skipped_count > 0 AND rec.has_record) AS skip_registered
FROM tests.trans_work_plan AS wp
INNER JOIN tests.v_work_plan_registrable AS r ON r.trans_work_plan_id = wp.trans_work_plan_id
INNER JOIN rec ON rec.trans_work_plan_id = wp.trans_work_plan_id
CROSS JOIN LATERAL (
    SELECT COUNT(*)::integer AS skipped_count
         , string_agg(p.symbol, ' / ' ORDER BY COALESCE(p.sequence, 1), p.symbol) AS skipped_symbols
    FROM tests.trans_work_plan AS p
    INNER JOIN rec AS pr ON pr.trans_work_plan_id = p.trans_work_plan_id
    WHERE p.trans_operations_plan_id = wp.trans_operations_plan_id
      AND p.remove IS FALSE
      AND p.trans_work_plan_id <> wp.trans_work_plan_id
      AND COALESCE(p.sequence, 1) < COALESCE(wp.sequence, 1)
      AND NOT pr.has_record
) AS s
WHERE wp.remove IS FALSE;

COMMENT ON VIEW tests.v_work_plan_skip IS '@primaryKey trans_work_plan_id
@unique symbol
@foreignKey (trans_work_plan_id) references trans_work_plan (trans_work_plan_id)
@foreignKey (trans_operations_plan_id) references trans_operations_plan (trans_operations_plan_id)
@foreignKey (trans_order_detail_id) references trans_order_detail (trans_order_detail_id)
作業指示ごとの、前の工程の実績が無いか(スキップの警告)。警告だけで、実績の登録は止めない';
COMMENT ON COLUMN tests.v_work_plan_skip.has_record IS '実績があるか(作業実績または外注の受入実績)';
COMMENT ON COLUMN tests.v_work_plan_skip.skipped_before IS '前の工程に実績が無いか(スキップの警告)';
COMMENT ON COLUMN tests.v_work_plan_skip.skipped_count IS '実績が無い前の工程の数';
COMMENT ON COLUMN tests.v_work_plan_skip.skipped_symbols IS '実績が無い前の工程の作業指示のシンボル(工程順)';
COMMENT ON COLUMN tests.v_work_plan_skip.skip_registered IS 'スキップして実績を登録したか';

CREATE VIEW tests.v_order_detail_skip AS
SELECT
    od.trans_order_detail_id
    , od.symbol
    , COALESCE(a.skip_plan_count, 0) AS skip_plan_count
    , (COALESCE(a.skip_plan_count, 0) > 0) AS has_skip
    , a.skipped_symbols
FROM tests.trans_order_detail AS od
LEFT JOIN LATERAL (
    SELECT COUNT(*)::integer AS skip_plan_count
         , (SELECT string_agg(DISTINCT x, ' / ' ORDER BY x)
              FROM tests.v_work_plan_skip AS k2
              CROSS JOIN LATERAL unnest(string_to_array(k2.skipped_symbols, ' / ')) AS x
             WHERE k2.trans_order_detail_id = od.trans_order_detail_id AND k2.skip_registered) AS skipped_symbols
    FROM tests.v_work_plan_skip AS k
    WHERE k.trans_order_detail_id = od.trans_order_detail_id AND k.skip_registered
) AS a ON TRUE
WHERE od.remove IS FALSE;

COMMENT ON VIEW tests.v_order_detail_skip IS '@primaryKey trans_order_detail_id
@unique symbol
@foreignKey (trans_order_detail_id) references trans_order_detail (trans_order_detail_id)
受注明細ごとの、スキップして実績を登録した作業指示の有無(出荷の警告)。警告だけで、出荷は止めない';
COMMENT ON COLUMN tests.v_order_detail_skip.skip_plan_count IS 'スキップして実績を登録した作業指示の数';
COMMENT ON COLUMN tests.v_order_detail_skip.has_skip IS 'スキップして実績を登録した作業指示があるか(出荷の警告)';
COMMENT ON COLUMN tests.v_order_detail_skip.skipped_symbols IS '実績が無いまま飛ばされた工程の作業指示のシンボル';

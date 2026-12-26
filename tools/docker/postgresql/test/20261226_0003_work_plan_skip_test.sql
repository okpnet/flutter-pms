-- 20261226_0003 スキップの警告のビュー(v_work_plan_skip・v_order_detail_skip)の SQL テスト(S1〜S4)
-- 実行: 06 → 07_dummy → 09 で作った DB に対して。ROLLBACK するのでデータは変わらない。
--   psql -v ON_ERROR_STOP=1 -d postgres -f 20261226_0003_work_plan_skip_test.sql
-- S1 最初の工程(前の工程が無い作業指示)は、警告が出ない
-- S2 skipped_before は、同じ生産計画の前の工程に実績が無いものがあるかと一致する
-- S3 実績の無い前の工程があるまま実績を登録すると、skip_registered が真になり、受注明細の has_skip も真になる
-- S4 前の工程すべてに実績が付くと、警告は消える
\getenv db_test_svr DB_TEST_SVR
\connect :"db_test_svr"
SET search_path TO tests, public;
BEGIN;
DO $$
DECLARE
    v_n integer; v_wp uuid; v_od uuid; v_op uuid; v_seq smallint; v_row tests.v_work_plan_skip; v_st uuid; v_sh uuid; v_prev record;
BEGIN
    -- S1
    SELECT count(*) INTO v_n FROM tests.v_work_plan_skip AS k
     INNER JOIN tests.trans_work_plan AS wp ON wp.trans_work_plan_id = k.trans_work_plan_id
     WHERE k.skipped_before AND NOT EXISTS (SELECT 1 FROM tests.trans_work_plan AS p
                                            WHERE p.trans_operations_plan_id = wp.trans_operations_plan_id AND p.remove IS FALSE
                                              AND COALESCE(p.sequence, 1) < COALESCE(wp.sequence, 1));
    ASSERT v_n = 0, 'S1 前の工程が無いのに警告が出る: ' || v_n;
    -- S2
    SELECT count(*) INTO v_n FROM tests.v_work_plan_skip AS k
     INNER JOIN tests.trans_work_plan AS wp ON wp.trans_work_plan_id = k.trans_work_plan_id
     WHERE k.skipped_before IS DISTINCT FROM EXISTS (
         SELECT 1 FROM tests.trans_work_plan AS p
          WHERE p.trans_operations_plan_id = wp.trans_operations_plan_id AND p.remove IS FALSE
            AND COALESCE(p.sequence, 1) < COALESCE(wp.sequence, 1)
            AND NOT EXISTS (SELECT 1 FROM tests.trans_work_record AS wr WHERE wr.trans_work_plan_id = p.trans_work_plan_id AND wr.remove IS FALSE)
            AND NOT (p.trans_purchase_detail_id IS NOT NULL AND EXISTS (SELECT 1 FROM tests.trans_purchase_rec AS pr WHERE pr.trans_purchase_detail_id = p.trans_purchase_detail_id AND pr.remove IS FALSE)));
    ASSERT v_n = 0, 'S2 skipped_before が前の工程の実績の有無と合わない: ' || v_n;

    -- S3: 前の工程に実績が無く、自分にも実績が無い作業指示で、実績を登録する
    SELECT k.trans_work_plan_id, k.trans_order_detail_id INTO v_wp, v_od
      FROM tests.v_work_plan_skip AS k WHERE k.skipped_before AND NOT k.has_record AND k.trans_order_detail_id IS NOT NULL
      ORDER BY k.symbol LIMIT 1;
    IF v_wp IS NULL THEN
        RAISE NOTICE 'ダミーに、前の工程が未実施の作業指示が無いため S3・S4 は対象なし';
        RETURN;
    END IF;
    SELECT h.history_id, h.info_staff_id INTO v_sh, v_st FROM tests.history_info_staff AS h ORDER BY h.revision DESC LIMIT 1;
    ASSERT v_st IS NOT NULL, 'ダミーに担当者が無い';
    INSERT INTO tests.trans_work_record (trans_work_plan_id, nth_time, start_at, stop_at, qty, staff_history_id, staff_id)
    VALUES (v_wp, 1, now(), now(), 1, v_sh, v_st);
    SELECT * INTO v_row FROM tests.v_work_plan_skip WHERE trans_work_plan_id = v_wp;
    ASSERT v_row.skip_registered AND v_row.has_record, 'S3 skip_registered が真にならない';
    ASSERT (SELECT has_skip FROM tests.v_order_detail_skip WHERE trans_order_detail_id = v_od), 'S3 受注明細の has_skip が真にならない';
    ASSERT (SELECT skipped_symbols FROM tests.v_order_detail_skip WHERE trans_order_detail_id = v_od) LIKE '%' || split_part(v_row.skipped_symbols, ' / ', 1) || '%',
           'S3 受注明細の skipped_symbols に、飛ばされた工程が出ない';

    -- S4: 前の工程すべてに実績を付ける
    SELECT trans_operations_plan_id INTO v_op FROM tests.trans_work_plan WHERE trans_work_plan_id = v_wp;
    FOR v_prev IN SELECT p.trans_work_plan_id FROM tests.trans_work_plan AS p
                   INNER JOIN tests.v_work_plan_skip AS k ON k.trans_work_plan_id = p.trans_work_plan_id
                   WHERE p.trans_operations_plan_id = v_op AND p.remove IS FALSE AND NOT k.has_record AND p.trans_work_plan_id <> v_wp
                     AND COALESCE(p.sequence, 1) < (SELECT COALESCE(sequence, 1) FROM tests.trans_work_plan WHERE trans_work_plan_id = v_wp)
    LOOP
        INSERT INTO tests.trans_work_record (trans_work_plan_id, nth_time, start_at, stop_at, qty, staff_history_id, staff_id)
        VALUES (v_prev.trans_work_plan_id, 1, now(), now(), 1, v_sh, v_st);
    END LOOP;
    SELECT * INTO v_row FROM tests.v_work_plan_skip WHERE trans_work_plan_id = v_wp;
    ASSERT NOT v_row.skipped_before AND NOT v_row.skip_registered, 'S4 前の工程に実績が付いても警告が消えない';
END $$;
ROLLBACK;

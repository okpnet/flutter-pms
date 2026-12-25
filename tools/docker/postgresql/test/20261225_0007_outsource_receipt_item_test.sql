-- 20261225_0007 外注工程の受入ロットの品目(v_mrp_visiter_item)の SQL テスト(R1〜R3)
-- 実行: 06 → 07_dummy → 09 で作った DB に対して。読み取りだけ(データは変えない)。
--   psql -v ON_ERROR_STOP=1 -d postgres -f 20261225_0007_outsource_receipt_item_test.sql
-- R1 作業計画に結び付く発注明細の受入ロットは、品目が引け(1 つだけ)、作業計画の資材計画の品目と一致する
-- R2 その品目は、最後の工程のときだけ finished(完成品)になる
-- R3 どのロットも、品目が複数に割れない(item_count <= 1)
\getenv db_test_svr DB_TEST_SVR
\connect :"db_test_svr"
SET search_path TO tests, public;

DO $$
DECLARE
    v_n integer; v_bad integer;
BEGIN
    -- R1
    SELECT count(*) INTO v_n
      FROM tests.trans_purchase_rec_visiter AS prv
      INNER JOIN tests.trans_purchase_rec AS r ON r.trans_purchase_rec_id = prv.trans_purchase_rec_id AND r.remove IS FALSE
      INNER JOIN tests.trans_work_plan AS wp ON wp.trans_purchase_detail_id = r.trans_purchase_detail_id AND wp.remove IS FALSE
     WHERE prv.remove IS FALSE;
    IF v_n = 0 THEN
        RAISE NOTICE 'ダミーに外注工程の受入が無いため R1・R2 は対象なし';
    ELSE
        SELECT count(*) INTO v_bad
          FROM tests.trans_purchase_rec_visiter AS prv
          INNER JOIN tests.trans_purchase_rec AS r ON r.trans_purchase_rec_id = prv.trans_purchase_rec_id AND r.remove IS FALSE
          INNER JOIN tests.trans_work_plan AS wp ON wp.trans_purchase_detail_id = r.trans_purchase_detail_id AND wp.remove IS FALSE
          INNER JOIN tests.trans_operations_plan AS op ON op.trans_operations_plan_id = wp.trans_operations_plan_id
          INNER JOIN tests.trans_resource_plan AS rp ON rp.trans_resource_plan_id = op.trans_resource_plan_id
          INNER JOIN tests.v_mrp_visiter_item AS vi ON vi.trans_visiter_id = prv.trans_visiter_id
         WHERE prv.remove IS FALSE
           AND (vi.item_id IS DISTINCT FROM rp.item_id
                -- R2
                OR vi.finished IS DISTINCT FROM (COALESCE(wp.sequence, 1) >= (SELECT MAX(COALESCE(w2.sequence, 1)) FROM tests.trans_work_plan AS w2
                                                  WHERE w2.trans_operations_plan_id = wp.trans_operations_plan_id AND w2.remove IS FALSE)));
        ASSERT v_bad = 0, 'R1・R2 外注の受入ロットの品目・完成品の判定が合わない: ' || v_bad;
    END IF;
    -- R3
    SELECT count(*) INTO v_bad FROM tests.v_mrp_visiter_item WHERE item_count > 1;
    ASSERT v_bad = 0, 'R3 品目が複数に割れたロットがある: ' || v_bad;
END $$;

-- 20261209_0005 生産指示の新規登録の関数 production_order_register の SQL テスト。
-- 決定: issue/202612.md#20261202_0002 の B(生産指示の新規登録。案 A。打ち切り後の再計画も、この関数で受注明細に付け直す)
-- 実行: 06 → 07_dummy → 09 で作った DB に対して。1 つのトランザクションで行い、最後に ROLLBACK する。
--   psql -v ON_ERROR_STOP=1 -d postgres -f 20261209_0005_production_order_register_test.sql
-- P1 受注明細に付けて登録: 最上位の資材計画・生産計画・作業指示(渡した順に 1,2,…)ができ、品目は受注明細の品目。版は 1
-- P2 受注明細に直接つながる最新の資材計画(v_order_detail_plan)が、新しいものに替わる(前のものは残る)
-- P3 非計上明細に付けて登録できる
-- P4 需要の元が無い・両方・数量が 0 以下は OPR02(元の無い資材計画は安全在庫の枠と区別できない)
-- P5 受注明細・非計上明細・作業が無いは OPR01。全部キャンセル済みの受注明細は OPR03
-- P6 p_from_pattern = true で、品目の工程パターン(品目の工程の作業)が、順・標準時間つきの作業指示になる。作業の指定と同時は OPR02。パターンの無い品目は作業指示なし
-- P7 07_dummy の生産指示(見込み生産 FC-001 = P100。パターンから作成済み)が、パターンどおりに入っている
\getenv db_test_svr DB_TEST_SVR
\connect :"db_test_svr"
SET search_path TO tests, public;

BEGIN;

DO $$
DECLARE
    v_staff uuid; v_od uuid; v_od_item uuid; v_ud uuid; v_ud_item uuid;
    v_t1 uuid; v_t2 uuid;
    v_op tests.trans_operations_plan; v_rp tests.trans_resource_plan; v_cnt integer; v_before uuid; v_after uuid;
    v_done boolean; v_state text;
    v_pat_cnt integer; v_pat uuid[]; v_got uuid[]; v_pat_iv interval[]; v_got_iv interval[]; v_pitem uuid; v_pud uuid;
BEGIN
    SELECT s.info_staff_id INTO v_staff FROM tests.info_staff AS s WHERE s.remove IS FALSE ORDER BY s.update_at LIMIT 1;
    IF v_staff IS NULL THEN RAISE EXCEPTION '準備 担当者が無い(07_dummy)'; END IF;
    SELECT t.mstr_task_id INTO v_t1 FROM tests.mstr_task AS t WHERE t.remove IS FALSE ORDER BY t.code LIMIT 1;
    SELECT t.mstr_task_id INTO v_t2 FROM tests.mstr_task AS t WHERE t.remove IS FALSE ORDER BY t.code DESC LIMIT 1;
    IF v_t1 IS NULL THEN RAISE EXCEPTION '準備 作業が無い(07_dummy)'; END IF;
    -- 全部キャンセルでない受注明細(資材計画の有無は問わない。無ければ P2 は前の計画の確認を省く)
    SELECT od.trans_order_detail_id, od.item_id INTO v_od, v_od_item
      FROM tests.trans_order_detail AS od
            JOIN tests.v_order_detail_balance AS b ON b.trans_order_detail_id = od.trans_order_detail_id AND NOT b.cancel_closed
     WHERE od.remove IS FALSE ORDER BY od.symbol LIMIT 1;
    IF v_od IS NULL THEN RAISE EXCEPTION '準備 受注明細が無い(07_dummy)'; END IF;
    SELECT ud.trans_unrecognized_detail_id, ud.item_id INTO v_ud, v_ud_item
      FROM tests.trans_unrecognized_detail AS ud WHERE ud.remove IS FALSE ORDER BY ud.symbol LIMIT 1;
    IF v_ud IS NULL THEN RAISE EXCEPTION '準備 非計上明細が無い(07_dummy)'; END IF;

    -- P1 + P2
    SELECT pl.trans_resource_plan_id INTO v_before FROM tests.v_order_detail_plan AS pl WHERE pl.trans_order_detail_id = v_od;
    v_op := tests.production_order_register(5, p_order_detail_id := v_od, p_task_ids := ARRAY[v_t1, v_t2], p_staff_id := v_staff);
    SELECT * INTO v_rp FROM tests.trans_resource_plan WHERE trans_resource_plan_id = v_op.trans_resource_plan_id;
    IF v_rp.trans_order_detail_id IS DISTINCT FROM v_od OR v_rp.parent_trans_operations_plan_id IS NOT NULL THEN
        RAISE EXCEPTION 'P1 資材計画が最上位で受注明細につながっていない';
    END IF;
    IF v_rp.item_id <> v_od_item THEN RAISE EXCEPTION 'P1 品目が受注明細の品目でない'; END IF;
    IF COALESCE(v_rp.symbol, '') = '' OR COALESCE(v_op.symbol, '') = '' THEN RAISE EXCEPTION 'P1 symbol が付いていない'; END IF;
    IF v_op.quantity <> 5 OR v_rp.quantity <> 5 OR COALESCE(v_op.revision, 1) <> 1 THEN
        RAISE EXCEPTION 'P1 数量・版が違う(数量 % / 版 %)', v_op.quantity, v_op.revision;
    END IF;
    SELECT COUNT(*) INTO v_cnt FROM tests.trans_work_plan WHERE trans_operations_plan_id = v_op.trans_operations_plan_id AND remove IS FALSE;
    IF v_cnt <> 2 THEN RAISE EXCEPTION 'P1 作業指示が 2 件でない(%)', v_cnt; END IF;
    IF (SELECT array_agg(sequence ORDER BY sequence) FROM tests.trans_work_plan WHERE trans_operations_plan_id = v_op.trans_operations_plan_id) <> ARRAY[1, 2] THEN
        RAISE EXCEPTION 'P1 工程順が 1,2 でない';
    END IF;
    SELECT pl.trans_resource_plan_id INTO v_after FROM tests.v_order_detail_plan AS pl WHERE pl.trans_order_detail_id = v_od;
    IF v_after IS DISTINCT FROM v_rp.trans_resource_plan_id THEN
        RAISE EXCEPTION 'P2 受注明細の最新の資材計画が、新しいものに替わっていない';
    END IF;
    IF v_before IS NOT NULL AND NOT EXISTS (SELECT 1 FROM tests.trans_resource_plan WHERE trans_resource_plan_id = v_before AND remove IS FALSE) THEN
        RAISE EXCEPTION 'P2 前の資材計画が残っていない';
    END IF;
    RAISE NOTICE 'P1 P2 OK';

    -- P3
    v_op := tests.production_order_register(3, p_unrecognized_detail_id := v_ud, p_staff_id := v_staff);
    SELECT * INTO v_rp FROM tests.trans_resource_plan WHERE trans_resource_plan_id = v_op.trans_resource_plan_id;
    IF v_rp.trans_unrecognized_detail_id IS DISTINCT FROM v_ud OR v_rp.item_id <> v_ud_item THEN
        RAISE EXCEPTION 'P3 非計上明細・品目が違う';
    END IF;
    RAISE NOTICE 'P3 OK';

    -- P6 品目の工程パターンがある非計上明細(無ければ、パターンのある品目で非計上明細を足す)
    SELECT ud.trans_unrecognized_detail_id, ud.item_id INTO v_pud, v_pitem
      FROM tests.trans_unrecognized_detail AS ud
     WHERE ud.remove IS FALSE AND EXISTS (
           SELECT 1 FROM tests.mstr_item_operation_task AS iot
             JOIN tests.mstr_operation_task AS ot ON ot.mstr_operation_task_id = iot.mstr_operation_task_id AND ot.remove IS FALSE
             JOIN tests.mstr_task AS t ON t.mstr_task_id = ot.mstr_task_id AND t.remove IS FALSE
            WHERE iot.mstr_item_id = ud.item_id AND iot.remove IS FALSE)
     ORDER BY ud.symbol LIMIT 1;
    IF v_pud IS NULL THEN RAISE EXCEPTION '準備 工程パターンのある品目の非計上明細が無い(07_dummy)'; END IF;
    SELECT array_agg(x.mstr_task_id ORDER BY x.isq, x.osq, x.sym), array_agg(x.default_interval ORDER BY x.isq, x.osq, x.sym)
      INTO v_pat, v_pat_iv
      FROM (SELECT ot.mstr_task_id, iot.default_interval, iot.sequence AS isq, ot.sequence AS osq, iot.symbol AS sym
              FROM tests.mstr_item_operation_task AS iot
              JOIN tests.mstr_operation_task AS ot ON ot.mstr_operation_task_id = iot.mstr_operation_task_id AND ot.remove IS FALSE
              JOIN tests.mstr_task AS t ON t.mstr_task_id = ot.mstr_task_id AND t.remove IS FALSE
             WHERE iot.mstr_item_id = v_pitem AND iot.remove IS FALSE) AS x;
    v_pat_cnt := array_length(v_pat, 1);
    v_op := tests.production_order_register(4, p_unrecognized_detail_id := v_pud, p_from_pattern := true, p_staff_id := v_staff);
    SELECT array_agg(w.mstr_task_id ORDER BY w.sequence), array_agg(w.interval_plan ORDER BY w.sequence) INTO v_got, v_got_iv
      FROM tests.trans_work_plan AS w WHERE w.trans_operations_plan_id = v_op.trans_operations_plan_id AND w.remove IS FALSE;
    IF v_got IS DISTINCT FROM v_pat THEN RAISE EXCEPTION 'P6 作業指示の作業・順がパターンと違う'; END IF;
    IF v_got_iv IS DISTINCT FROM v_pat_iv THEN RAISE EXCEPTION 'P6 作業指示の標準時間がパターンと違う'; END IF;
    IF (SELECT array_agg(sequence ORDER BY sequence) FROM tests.trans_work_plan
         WHERE trans_operations_plan_id = v_op.trans_operations_plan_id) <> (SELECT array_agg(g) FROM generate_series(1, v_pat_cnt) AS g) THEN
        RAISE EXCEPTION 'P6 工程順が 1 から連番でない';
    END IF;
    v_done := false;
    BEGIN PERFORM tests.production_order_register(1, p_unrecognized_detail_id := v_pud, p_from_pattern := true, p_task_ids := ARRAY[v_t1], p_staff_id := v_staff);
    EXCEPTION WHEN OTHERS THEN GET STACKED DIAGNOSTICS v_state = RETURNED_SQLSTATE; v_done := (v_state = 'OPR02'); END;
    IF NOT v_done THEN RAISE EXCEPTION 'P6 作業とパターンの同時指定が OPR02 でない'; END IF;
    -- パターンの無い品目は、作業指示なしで登録できる(後から work_plan_add で足せる)
    SELECT ud.trans_unrecognized_detail_id INTO v_pud
      FROM tests.trans_unrecognized_detail AS ud
     WHERE ud.remove IS FALSE AND NOT EXISTS (
           SELECT 1 FROM tests.mstr_item_operation_task AS iot
             JOIN tests.mstr_operation_task AS ot ON ot.mstr_operation_task_id = iot.mstr_operation_task_id AND ot.remove IS FALSE
            WHERE iot.mstr_item_id = ud.item_id AND iot.remove IS FALSE)
     LIMIT 1;
    IF v_pud IS NOT NULL THEN
        v_op := tests.production_order_register(1, p_unrecognized_detail_id := v_pud, p_from_pattern := true, p_staff_id := v_staff);
        IF EXISTS (SELECT 1 FROM tests.trans_work_plan WHERE trans_operations_plan_id = v_op.trans_operations_plan_id) THEN
            RAISE EXCEPTION 'P6 パターンの無い品目に作業指示ができている';
        END IF;
    END IF;
    RAISE NOTICE 'P6 OK';

    -- P7 07_dummy の生産指示(FC-001 = P100)
    SELECT COUNT(*) INTO v_cnt
      FROM tests.trans_operations_plan AS o
      JOIN tests.trans_resource_plan AS r ON r.trans_resource_plan_id = o.trans_resource_plan_id
      JOIN tests.trans_unrecognized_detail AS d ON d.trans_unrecognized_detail_id = r.trans_unrecognized_detail_id
      JOIN tests.trans_unrecognized AS u ON u.trans_unrecognized_id = d.trans_unrecognized_id AND u.control_code_1 = 'FC-001'
     WHERE o.quantity = 10 AND o.remove IS FALSE
       AND (SELECT COUNT(*) FROM tests.trans_work_plan AS w WHERE w.trans_operations_plan_id = o.trans_operations_plan_id AND w.remove IS FALSE) = 2;
    IF v_cnt < 1 THEN RAISE EXCEPTION 'P7 ダミーの生産指示(FC-001・作業指示 2 件)が無い'; END IF;
    RAISE NOTICE 'P7 OK';

    -- P4
    v_done := false;
    BEGIN PERFORM tests.production_order_register(1, p_staff_id := v_staff);
    EXCEPTION WHEN OTHERS THEN GET STACKED DIAGNOSTICS v_state = RETURNED_SQLSTATE; v_done := (v_state = 'OPR02'); END;
    IF NOT v_done THEN RAISE EXCEPTION 'P4 需要の元が無いのに OPR02 でない'; END IF;
    v_done := false;
    BEGIN PERFORM tests.production_order_register(1, p_order_detail_id := v_od, p_unrecognized_detail_id := v_ud, p_staff_id := v_staff);
    EXCEPTION WHEN OTHERS THEN GET STACKED DIAGNOSTICS v_state = RETURNED_SQLSTATE; v_done := (v_state = 'OPR02'); END;
    IF NOT v_done THEN RAISE EXCEPTION 'P4 両方指定なのに OPR02 でない'; END IF;
    v_done := false;
    BEGIN PERFORM tests.production_order_register(0, p_order_detail_id := v_od, p_staff_id := v_staff);
    EXCEPTION WHEN OTHERS THEN GET STACKED DIAGNOSTICS v_state = RETURNED_SQLSTATE; v_done := (v_state = 'OPR02'); END;
    IF NOT v_done THEN RAISE EXCEPTION 'P4 数量 0 なのに OPR02 でない'; END IF;
    RAISE NOTICE 'P4 OK';

    -- P5
    v_done := false;
    BEGIN PERFORM tests.production_order_register(1, p_order_detail_id := gen_random_uuid(), p_staff_id := v_staff);
    EXCEPTION WHEN OTHERS THEN GET STACKED DIAGNOSTICS v_state = RETURNED_SQLSTATE; v_done := (v_state = 'OPR01'); END;
    IF NOT v_done THEN RAISE EXCEPTION 'P5 受注明細が無いのに OPR01 でない'; END IF;
    v_done := false;
    BEGIN PERFORM tests.production_order_register(1, p_unrecognized_detail_id := gen_random_uuid(), p_staff_id := v_staff);
    EXCEPTION WHEN OTHERS THEN GET STACKED DIAGNOSTICS v_state = RETURNED_SQLSTATE; v_done := (v_state = 'OPR01'); END;
    IF NOT v_done THEN RAISE EXCEPTION 'P5 非計上明細が無いのに OPR01 でない'; END IF;
    v_done := false;
    BEGIN PERFORM tests.production_order_register(1, p_order_detail_id := v_od, p_task_ids := ARRAY[gen_random_uuid()], p_staff_id := v_staff);
    EXCEPTION WHEN OTHERS THEN GET STACKED DIAGNOSTICS v_state = RETURNED_SQLSTATE; v_done := (v_state = 'OPR01'); END;
    IF NOT v_done THEN RAISE EXCEPTION 'P5 作業が無いのに OPR01 でない'; END IF;
    -- 全部キャンセル(このトランザクションの中だけで、キャンセル数量を数量まで上げる)
    UPDATE tests.trans_order_detail SET cancel_quantity = quantity WHERE trans_order_detail_id = v_od;
    v_done := false;
    BEGIN PERFORM tests.production_order_register(1, p_order_detail_id := v_od, p_staff_id := v_staff);
    EXCEPTION WHEN OTHERS THEN GET STACKED DIAGNOSTICS v_state = RETURNED_SQLSTATE; v_done := (v_state = 'OPR03'); END;
    IF NOT v_done THEN RAISE EXCEPTION 'P5 全部キャンセル済みなのに OPR03 でない'; END IF;
    RAISE NOTICE 'P5 OK';
END
$$;

ROLLBACK;

-- 20261228_0003 v_plan_change_unreflected の root_trans_order_detail_id(最上位の受注明細)と、範囲指定の再 MRP の確定の SQL テスト(U1〜U6)
-- 指示: issue/202612.md#20261227_0001(再 MRP ②)。DDL: 20261228_0003_plan_change_root_order_detail_ddl.sql
-- 実行: 06 → 07_dummy → 09 で作った DB に対して。トランザクション内で行い、最後に ROLLBACK する(DB は変わらない)。
-- U1 受注明細のキャンセル: root = その受注明細(既存の trans_order_detail_id と同じ)。root_symbol = その受注明細のシンボル
-- U2 発注明細の納期の変更(資材計画に紐づく): root = その資材計画をたどった最上位の受注明細。trans_order_detail_id は NULL のまま
-- U3 生産計画の停止(下位の生産計画): root = 最上位の受注明細
-- U4 資材計画に紐づかない発注明細の変更: root = NULL(たどれない)
-- U5 範囲を指定した再 MRP の確定は、その受注明細の下の変更(発注明細・生産計画を含む)だけ反映済みにし、範囲外の変更は未反映のまま
-- U6 範囲なしの再 MRP の確定は、未反映をすべて反映済みにする(これまでどおり)
\getenv db_test_svr DB_TEST_SVR
\connect :"db_test_svr"
SET search_path TO tests, public;

BEGIN;
DO $$
DECLARE
    v_staff uuid; v_ids uuid[]; v_run tests.trans_mrp_run; v_od uuid; v_od2 uuid; v_pd uuid; v_pd2 uuid; v_op uuid; v_root uuid; v_n integer;
    v_pc_od uuid; v_pc_pd uuid; v_pc_op uuid; v_pc_other uuid; v_pd_free uuid;
BEGIN
    SELECT s.info_staff_id INTO v_staff FROM info_staff AS s WHERE upper(s.code) = 'ADMIN' AND s.remove IS FALSE LIMIT 1;
    IF v_staff IS NULL THEN RAISE EXCEPTION '前提のダミー(担当者 ADMIN)が無い'; END IF;
    PERFORM set_config('jwt.claims.staff_id', v_staff::text, true);
    SELECT array_agg(trans_order_detail_id) INTO v_ids FROM v_sim_open_order WHERE open_quantity > 0;
    v_run := mrp_run(1::smallint, v_staff, v_ids, true);
    v_run := mrp_commit(v_run.trans_mrp_run_id, v_staff, true);

    -- 受注明細 2 つ(木を持つもの)。v_od の下の発注明細・下位の生産計画を使う
    SELECT od.trans_order_detail_id INTO v_od FROM trans_order_detail AS od
    WHERE od.remove IS FALSE AND od.quantity >= 4 AND od.trans_order_detail_id = ANY (v_ids)
      AND EXISTS (SELECT 1 FROM trans_resource_plan rp WHERE rp.trans_order_detail_id = od.trans_order_detail_id AND rp.remove IS FALSE)
    ORDER BY od.quantity DESC LIMIT 1;
    SELECT od.trans_order_detail_id INTO v_od2 FROM trans_order_detail AS od
    WHERE od.remove IS FALSE AND od.quantity >= 2 AND od.trans_order_detail_id = ANY (v_ids) AND od.trans_order_detail_id <> v_od
    ORDER BY od.quantity DESC LIMIT 1;
    -- v_od の木の発注明細(下位の資材計画に紐づく)
    WITH RECURSIVE t AS (
        SELECT rp.trans_resource_plan_id AS id FROM trans_resource_plan AS rp WHERE rp.trans_order_detail_id = v_od AND rp.remove IS FALSE
        UNION ALL
        SELECT c.trans_resource_plan_id FROM t
        INNER JOIN trans_operations_plan AS op ON op.trans_resource_plan_id = t.id AND op.remove IS FALSE
        INNER JOIN trans_resource_plan AS c ON c.parent_trans_operations_plan_id = op.trans_operations_plan_id AND c.remove IS FALSE)
    SELECT pd.trans_purchase_detail_id INTO v_pd FROM t
    INNER JOIN trans_purchase_detail AS pd ON pd.trans_resource_plan_id = t.id AND pd.remove IS FALSE
    ORDER BY pd.period DESC LIMIT 1;
    -- v_od の木の下位の生産計画
    WITH RECURSIVE t AS (
        SELECT rp.trans_resource_plan_id AS id, 0 AS lvl FROM trans_resource_plan AS rp WHERE rp.trans_order_detail_id = v_od AND rp.remove IS FALSE
        UNION ALL
        SELECT c.trans_resource_plan_id, t.lvl + 1 FROM t
        INNER JOIN trans_operations_plan AS op ON op.trans_resource_plan_id = t.id AND op.remove IS FALSE
        INNER JOIN trans_resource_plan AS c ON c.parent_trans_operations_plan_id = op.trans_operations_plan_id AND c.remove IS FALSE)
    SELECT op.trans_operations_plan_id INTO v_op FROM t
    INNER JOIN trans_operations_plan AS op ON op.trans_resource_plan_id = t.id AND op.remove IS FALSE
    WHERE t.lvl >= 1 ORDER BY t.lvl DESC LIMIT 1;
    IF v_od IS NULL OR v_od2 IS NULL OR v_pd IS NULL OR v_op IS NULL THEN
        RAISE EXCEPTION '前提のダミーが足りない(od=% od2=% pd=% op=%)', v_od, v_od2, v_pd, v_op;
    END IF;
    -- 範囲外の変更: 別の受注明細(v_od2)のキャンセル
    PERFORM order_detail_cancel(v_od2, 1, NULL, 'U テスト(範囲外)', NULL, NULL, v_staff);
    SELECT trans_plan_change_id INTO v_pc_other FROM v_plan_change_unreflected WHERE trans_order_detail_id = v_od2;

    PERFORM order_detail_cancel(v_od, 1, NULL, 'U テスト', NULL, NULL, v_staff);
    PERFORM purchase_detail_change(v_pd, NULL, (SELECT period FROM trans_purchase_detail WHERE trans_purchase_detail_id = v_pd) + INTERVAL '10 days', NULL, 'U テスト', NULL, v_staff);
    PERFORM operations_plan_set_stop(v_op, TRUE, NULL, 'U テスト', NULL, v_staff);

    -- U1
    SELECT trans_plan_change_id, root_trans_order_detail_id INTO v_pc_od, v_root FROM v_plan_change_unreflected
    WHERE trans_order_detail_id = v_od AND trans_purchase_detail_id IS NULL AND trans_operations_plan_id IS NULL;
    IF v_root IS DISTINCT FROM v_od THEN RAISE EXCEPTION 'U1: root = %(受注明細 % のはず)', v_root, v_od; END IF;
    IF (SELECT root_symbol FROM v_plan_change_unreflected WHERE trans_plan_change_id = v_pc_od) IS DISTINCT FROM (SELECT symbol FROM trans_order_detail WHERE trans_order_detail_id = v_od) THEN
        RAISE EXCEPTION 'U1: root_symbol が受注明細のシンボルと違う';
    END IF;
    -- U2
    SELECT trans_plan_change_id, root_trans_order_detail_id INTO v_pc_pd, v_root FROM v_plan_change_unreflected WHERE trans_purchase_detail_id = v_pd;
    IF v_root IS DISTINCT FROM v_od THEN RAISE EXCEPTION 'U2: root = %(受注明細 % のはず)', v_root, v_od; END IF;
    IF (SELECT trans_order_detail_id FROM v_plan_change_unreflected WHERE trans_purchase_detail_id = v_pd) IS NOT NULL THEN
        RAISE EXCEPTION 'U2: 既存の trans_order_detail_id の意味が変わった';
    END IF;
    -- U3
    SELECT trans_plan_change_id, root_trans_order_detail_id INTO v_pc_op, v_root FROM v_plan_change_unreflected WHERE trans_operations_plan_id = v_op;
    IF v_root IS DISTINCT FROM v_od THEN RAISE EXCEPTION 'U3: root = %(受注明細 % のはず)', v_root, v_od; END IF;
    -- U4(資材計画に紐づかない発注明細。無ければ省略)
    SELECT pd.trans_purchase_detail_id INTO v_pd_free FROM trans_purchase_detail AS pd
    WHERE pd.remove IS FALSE AND pd.trans_resource_plan_id IS NULL AND pd.quantity > 0 LIMIT 1;
    IF v_pd_free IS NOT NULL THEN
        PERFORM purchase_detail_set_stop(v_pd_free, TRUE, NULL, 'U テスト', NULL, v_staff);
        SELECT root_trans_order_detail_id INTO v_root FROM v_plan_change_unreflected WHERE trans_purchase_detail_id = v_pd_free;
        IF v_root IS NOT NULL THEN RAISE EXCEPTION 'U4: 資材計画に紐づかない発注明細の root が NULL でない(%)', v_root; END IF;
    ELSE
        RAISE NOTICE 'U4: 資材計画に紐づかない発注明細がダミーに無いため省略';
    END IF;

    -- U5 範囲を指定した再 MRP(v_od だけ)を確定
    v_run := mrp_run(2::smallint, v_staff, ARRAY[v_od], true);
    v_run := mrp_commit(v_run.trans_mrp_run_id, v_staff, true);
    IF EXISTS (SELECT 1 FROM v_plan_change_unreflected WHERE trans_plan_change_id IN (v_pc_od, v_pc_pd, v_pc_op)) THEN
        RAISE EXCEPTION 'U5: 範囲の受注明細の下の変更(発注明細・生産計画を含む)が未反映のまま残った';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM v_plan_change_unreflected WHERE trans_plan_change_id = v_pc_other) THEN
        RAISE EXCEPTION 'U5: 範囲外の受注明細の変更まで反映済みになった';
    END IF;

    -- U6 範囲なしの再 MRP を確定
    v_run := mrp_run(2::smallint, v_staff, NULL, true);
    v_run := mrp_commit(v_run.trans_mrp_run_id, v_staff, true);
    SELECT COUNT(*) INTO v_n FROM v_plan_change_unreflected WHERE root_trans_order_detail_id IS NOT NULL;
    IF v_n <> 0 THEN RAISE EXCEPTION 'U6: 範囲なしの確定のあとも、未反映が % 件残る', v_n; END IF;
    RAISE NOTICE 'U1〜U6 成功';
END $$;
ROLLBACK;

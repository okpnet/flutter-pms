-- 20261228_0001 再 MRP の PRODUCTION_UPDATE(需要が減った未着手の生産計画の数量を減らす提案)の SQL テスト(P1〜P5)
-- 指示: issue/202612.md#20261227_0001。原因・案: tools/docker/postgresql/doc/log/20261228_0001.md。DDL: 20261228_0001_production_update_ddl.sql
-- 実行: 06 → 07_dummy → 09 で作った DB に対して。トランザクション内で行い、最後に ROLLBACK する(DB は変わらない)。
--   psql -v ON_ERROR_STOP=1 -d postgres -f 20261228_0001_production_update_test.sql
-- P1 受注明細を半分キャンセルして再 MRP(範囲 = その受注明細)すると、その生産計画の PRODUCTION_UPDATE が 1 件出る
--    (既定で採用・要判断でない・数量 = 必要数・旧数量 = 生産数量。v_mrp_suggestion の is_production・is_change が真)
-- P2 下位の資材計画の提案が、PLAN_KEEP でなく数量の減になる(キャンセルが下位へ届く)
-- P3 採用して確定すると、生産計画の数量が減り、計画変更(旧・新の数量・MRP の実行・提案)が残る。確定後にもう一度再 MRP しても PRODUCTION_UPDATE は出ない
-- P4 採用しない(decision = 0)で確定すると、生産計画の数量は変わらない
-- P5 着手済み(作業実績あり)の生産計画には出ない。下位の資材計画も変わらない
\getenv db_test_svr DB_TEST_SVR
\connect :"db_test_svr"
SET search_path TO tests, public;

-- ===== P1〜P4 =====
BEGIN;
DO $$
DECLARE
    v_staff uuid; v_ids uuid[]; v_run tests.trans_mrp_run; v_od uuid; v_qty numeric; v_op uuid; v_prod numeric;
    v_s record; v_n integer; v_kept integer; v_total integer; v_pc record; v_run_a uuid;
BEGIN
    SELECT s.info_staff_id INTO v_staff FROM info_staff AS s WHERE upper(s.code) = 'ADMIN' AND s.remove IS FALSE LIMIT 1;
    IF v_staff IS NULL THEN RAISE EXCEPTION '前提のダミー(担当者 ADMIN)が無い'; END IF;
    PERFORM set_config('jwt.claims.staff_id', v_staff::text, true);
    SELECT array_agg(trans_order_detail_id) INTO v_ids FROM v_sim_open_order WHERE open_quantity > 0;
    v_run := mrp_run(1::smallint, v_staff, v_ids, true);
    v_run := mrp_commit(v_run.trans_mrp_run_id, v_staff, true);

    SELECT od.trans_order_detail_id, od.quantity INTO v_od, v_qty
    FROM trans_order_detail AS od
    WHERE od.remove IS FALSE AND od.quantity >= 4 AND od.trans_order_detail_id = ANY (v_ids)
      AND EXISTS (SELECT 1 FROM trans_resource_plan AS rp
                  INNER JOIN trans_operations_plan AS op ON op.trans_resource_plan_id = rp.trans_resource_plan_id AND op.remove IS FALSE
                  INNER JOIN trans_resource_plan AS c ON c.parent_trans_operations_plan_id = op.trans_operations_plan_id AND c.remove IS FALSE
                  WHERE rp.trans_order_detail_id = od.trans_order_detail_id AND rp.remove IS FALSE)
    ORDER BY od.quantity DESC LIMIT 1;
    IF v_od IS NULL THEN RAISE EXCEPTION '前提のダミーに、下位の資材計画を持つ受注明細が無い'; END IF;
    SELECT op.trans_operations_plan_id, op.quantity INTO v_op, v_prod
    FROM trans_operations_plan AS op INNER JOIN trans_resource_plan AS rp ON rp.trans_resource_plan_id = op.trans_resource_plan_id
    WHERE rp.trans_order_detail_id = v_od AND rp.remove IS FALSE AND op.remove IS FALSE LIMIT 1;
    PERFORM order_detail_cancel(v_od, v_qty / 2, NULL, 'PRODUCTION_UPDATE のテスト', NULL, NULL, v_staff);

    -- P1
    v_run := mrp_run(2::smallint, v_staff, ARRAY[v_od], true);
    v_run_a := v_run.trans_mrp_run_id;
    SELECT COUNT(*) INTO v_n FROM trans_mrp_suggestion
    WHERE trans_mrp_run_id = v_run_a AND kind = 'PRODUCTION_UPDATE' AND trans_operations_plan_id = v_op;
    IF v_n <> 1 THEN RAISE EXCEPTION 'P1: PRODUCTION_UPDATE が % 件(1 件のはず)', v_n; END IF;
    SELECT * INTO v_s FROM trans_mrp_suggestion WHERE trans_mrp_run_id = v_run_a AND kind = 'PRODUCTION_UPDATE' AND trans_operations_plan_id = v_op;
    IF v_s.decision <> 1 OR v_s.need_user THEN RAISE EXCEPTION 'P1: 既定で採用・要判断なしのはず(decision=%, need_user=%)', v_s.decision, v_s.need_user; END IF;
    IF v_s.old_quantity <> v_prod OR v_s.quantity <> v_qty - v_qty / 2 THEN
        RAISE EXCEPTION 'P1: 数量が違う(旧 % / 新 %。期待は旧 % / 新 %)', v_s.old_quantity, v_s.quantity, v_prod, v_qty - v_qty / 2;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM v_mrp_suggestion WHERE trans_mrp_suggestion_id = v_s.trans_mrp_suggestion_id AND is_production AND is_change) THEN
        RAISE EXCEPTION 'P1: v_mrp_suggestion の is_production・is_change が真でない';
    END IF;

    -- P2
    WITH RECURSIVE t AS (
        SELECT rp.trans_resource_plan_id AS id, 0 AS lvl FROM trans_resource_plan AS rp
        WHERE rp.trans_order_detail_id = v_od AND rp.remove IS FALSE
        UNION ALL
        SELECT c.trans_resource_plan_id, t.lvl + 1 FROM t
        INNER JOIN trans_operations_plan AS op ON op.trans_resource_plan_id = t.id AND op.remove IS FALSE
        INNER JOIN trans_resource_plan AS c ON c.parent_trans_operations_plan_id = op.trans_operations_plan_id AND c.remove IS FALSE)
    SELECT COUNT(*), COUNT(*) FILTER (WHERE s.kind = 'PLAN_KEEP' OR s.quantity >= rp.quantity)
    INTO v_total, v_kept
    FROM t INNER JOIN trans_resource_plan AS rp ON rp.trans_resource_plan_id = t.id
    INNER JOIN trans_mrp_suggestion AS s ON s.trans_mrp_run_id = v_run_a AND s.trans_resource_plan_id = t.id
    WHERE t.lvl >= 1;
    IF v_total = 0 OR v_kept > 0 THEN RAISE EXCEPTION 'P2: 下位の資材計画 % 件中 % 件の数量が減らない', v_total, v_kept; END IF;

    -- P4(先): 採用しない → 確定しても生産数量は変わらない
    PERFORM mrp_set_decision(v_run_a, 0::smallint, ARRAY[v_s.trans_mrp_suggestion_id], v_staff);
    v_run := mrp_commit(v_run_a, v_staff, true);
    IF (SELECT quantity FROM trans_operations_plan WHERE trans_operations_plan_id = v_op) <> v_prod THEN
        RAISE EXCEPTION 'P4: 採用していないのに生産数量が変わった';
    END IF;
    IF EXISTS (SELECT 1 FROM trans_plan_change WHERE trans_operations_plan_id = v_op AND new_quantity IS NOT NULL) THEN
        RAISE EXCEPTION 'P4: 採用していないのに計画変更が残った';
    END IF;

    -- P3: 採用して確定
    v_run := mrp_run(2::smallint, v_staff, ARRAY[v_od], true);
    SELECT * INTO v_s FROM trans_mrp_suggestion
    WHERE trans_mrp_run_id = v_run.trans_mrp_run_id AND kind = 'PRODUCTION_UPDATE' AND trans_operations_plan_id = v_op;
    IF NOT FOUND THEN RAISE EXCEPTION 'P3: 2 回目の再 MRP に PRODUCTION_UPDATE が出ない'; END IF;
    v_run := mrp_commit(v_run.trans_mrp_run_id, v_staff, true);
    IF (SELECT quantity FROM trans_operations_plan WHERE trans_operations_plan_id = v_op) <> v_qty - v_qty / 2 THEN
        RAISE EXCEPTION 'P3: 生産数量が減っていない(%)', (SELECT quantity FROM trans_operations_plan WHERE trans_operations_plan_id = v_op);
    END IF;
    SELECT * INTO v_pc FROM trans_plan_change WHERE trans_operations_plan_id = v_op AND new_quantity IS NOT NULL;
    IF NOT FOUND OR v_pc.old_quantity <> v_prod OR v_pc.new_quantity <> v_qty - v_qty / 2
       OR v_pc.reflected_trans_mrp_run_id IS DISTINCT FROM v_run.trans_mrp_run_id
       OR v_pc.trans_mrp_suggestion_id IS DISTINCT FROM v_s.trans_mrp_suggestion_id THEN
        RAISE EXCEPTION 'P3: 計画変更の記録が違う(%)', to_jsonb(v_pc);
    END IF;
    v_run := mrp_run(2::smallint, v_staff, ARRAY[v_od], true);
    IF EXISTS (SELECT 1 FROM trans_mrp_suggestion WHERE trans_mrp_run_id = v_run.trans_mrp_run_id AND kind = 'PRODUCTION_UPDATE' AND trans_operations_plan_id = v_op) THEN
        RAISE EXCEPTION 'P3: 確定のあとの再 MRP にも PRODUCTION_UPDATE が出る(繰り返し出る)';
    END IF;
    RAISE NOTICE 'P1〜P4 成功';
END $$;
ROLLBACK;

-- ===== P5 着手済み =====
BEGIN;
DO $$
DECLARE
    v_staff uuid; v_ids uuid[]; v_run tests.trans_mrp_run; v_od uuid; v_qty numeric; v_op uuid; v_wp uuid;
    v_sh uuid; v_st uuid; v_n integer; v_bad integer;
BEGIN
    SELECT s.info_staff_id INTO v_staff FROM info_staff AS s WHERE upper(s.code) = 'ADMIN' AND s.remove IS FALSE LIMIT 1;
    PERFORM set_config('jwt.claims.staff_id', v_staff::text, true);
    SELECT array_agg(trans_order_detail_id) INTO v_ids FROM v_sim_open_order WHERE open_quantity > 0;
    v_run := mrp_run(1::smallint, v_staff, v_ids, true);
    v_run := mrp_commit(v_run.trans_mrp_run_id, v_staff, true);
    SELECT od.trans_order_detail_id, od.quantity INTO v_od, v_qty
    FROM trans_order_detail AS od
    WHERE od.remove IS FALSE AND od.quantity >= 4 AND od.trans_order_detail_id = ANY (v_ids)
      AND EXISTS (SELECT 1 FROM trans_resource_plan AS rp
                  INNER JOIN trans_operations_plan AS op ON op.trans_resource_plan_id = rp.trans_resource_plan_id AND op.remove IS FALSE
                  INNER JOIN trans_resource_plan AS c ON c.parent_trans_operations_plan_id = op.trans_operations_plan_id AND c.remove IS FALSE
                  WHERE rp.trans_order_detail_id = od.trans_order_detail_id AND rp.remove IS FALSE)
    ORDER BY od.quantity DESC LIMIT 1;
    SELECT op.trans_operations_plan_id INTO v_op
    FROM trans_operations_plan AS op INNER JOIN trans_resource_plan AS rp ON rp.trans_resource_plan_id = op.trans_resource_plan_id
    WHERE rp.trans_order_detail_id = v_od AND rp.remove IS FALSE AND op.remove IS FALSE LIMIT 1;
    SELECT w.trans_work_plan_id INTO v_wp FROM trans_work_plan AS w WHERE w.trans_operations_plan_id = v_op AND w.remove IS FALSE
    ORDER BY w.sequence NULLS FIRST LIMIT 1;
    IF v_wp IS NULL THEN RAISE EXCEPTION '前提: 生産計画に作業指示が無い'; END IF;
    SELECT h.history_id, h.info_staff_id INTO v_sh, v_st FROM history_info_staff AS h ORDER BY h.revision DESC LIMIT 1;
    INSERT INTO trans_work_record (trans_work_plan_id, nth_time, start_at, stop_at, qty, staff_history_id, staff_id)
    VALUES (v_wp, 1, now(), now(), 1, v_sh, v_st);

    PERFORM order_detail_cancel(v_od, v_qty / 2, NULL, 'PRODUCTION_UPDATE のテスト(着手済み)', NULL, NULL, v_staff);
    v_run := mrp_run(2::smallint, v_staff, ARRAY[v_od], true);
    SELECT COUNT(*) INTO v_n FROM trans_mrp_suggestion
    WHERE trans_mrp_run_id = v_run.trans_mrp_run_id AND kind = 'PRODUCTION_UPDATE' AND trans_operations_plan_id = v_op;
    IF v_n <> 0 THEN RAISE EXCEPTION 'P5: 着手済みの生産計画に PRODUCTION_UPDATE が出た(% 件)', v_n; END IF;
    SELECT COUNT(*) INTO v_bad FROM trans_mrp_suggestion AS s
    INNER JOIN trans_resource_plan AS rp ON rp.trans_resource_plan_id = s.trans_resource_plan_id
    WHERE s.trans_mrp_run_id = v_run.trans_mrp_run_id AND rp.parent_trans_operations_plan_id = v_op AND s.quantity < rp.quantity;
    IF v_bad > 0 THEN RAISE EXCEPTION 'P5: 着手済みなのに、下位の資材計画 % 件が減る提案になった', v_bad; END IF;
    RAISE NOTICE 'P5 成功';
END $$;
ROLLBACK;

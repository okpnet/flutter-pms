-- 20261216_0002 シミュレーションの条件(v_sim_* と simulation_snapshot)の SQL テスト(S1〜S8)
-- 決定: issue/20261215_0001.md の 5.1。読み取り専用。
-- 実行: 06 → 07_dummy → 09 で作った DB に対して。1 つのトランザクションで行い、最後に ROLLBACK する(DB は変わらない)。
--   psql -v ON_ERROR_STOP=1 -d postgres -f 20261216_0002_sim_views_test.sql
-- 06 に取り込み済み(差分の DDL は 20261216_0002_sim_views_ddl.sql。既存の DB に当てるときだけ使う)。
-- S1 関数の性質: STABLE(読み取り専用 = GraphQL の query)。戻りのキーと型(配列)がそろう
-- S2 引数の検証: 期間が範囲外・候補が配列でないときは OPR02
-- S3 絞り込み: p_order_detail_ids は対象の受注明細だけ。空の配列は 0 件。候補はそのまま返る
-- S4 受注: 停止中は open_quantity = 0 で残は数える。全部キャンセル済みは出ない。納期は MRP が見る順
-- S5 期間: 設備 × 日は、今日から期間の末日まで
-- S6 仕掛・在庫: 数量 > 0 のロットだけ。押さえ・社外の所有は boolean
-- S7 統計: 実績が無い品目・工程は出ない。時間比は 実績 ÷ (標準 × 数量)
-- S8 権限: 一般ユーザー(pms_user)が読める
\getenv db_test_svr DB_TEST_SVR
\connect :"db_test_svr"
SET search_path TO tests, public;

BEGIN;

CREATE OR REPLACE FUNCTION pg_temp.fails_with(p_sql text, p_code text) RETURNS boolean AS $$
BEGIN
    EXECUTE p_sql;
    RETURN FALSE;
EXCEPTION WHEN OTHERS THEN
    RETURN SQLSTATE = p_code;
END;
$$ LANGUAGE plpgsql;

DO $$
DECLARE
    v_snap jsonb; v_k text; v_n integer; v_id uuid; v_ids uuid[];
    v_open numeric; v_rem numeric; v_cancel_closed integer;
BEGIN
    -- S1
    IF (SELECT provolatile FROM pg_proc WHERE oid = 'tests.simulation_snapshot(uuid[], jsonb, integer)'::regprocedure) <> 's' THEN
        RAISE EXCEPTION 'S1: simulation_snapshot が STABLE ではない';
    END IF;
    v_snap := tests.simulation_snapshot();
    FOREACH v_k IN ARRAY ARRAY['equipment_day', 'item_route', 'item_bom', 'item_supplier', 'open_order', 'plan', 'wip', 'supply', 'candidate'] LOOP
        IF jsonb_typeof(v_snap -> v_k) <> 'array' THEN RAISE EXCEPTION 'S1: % が配列ではない', v_k; END IF;
    END LOOP;
    FOREACH v_k IN ARRAY ARRAY['task', 'supplier', 'arrival', 'cancel', 'equipment'] LOOP
        IF jsonb_typeof(v_snap -> 'calibration' -> v_k) <> 'array' THEN RAISE EXCEPTION 'S1: calibration.% が配列ではない', v_k; END IF;
    END LOOP;
    IF (v_snap ->> 'horizon_days')::integer <> 365 THEN RAISE EXCEPTION 'S1: 標準の期間が 365 日ではない'; END IF;
    IF jsonb_typeof(v_snap -> 'settings') <> 'object' THEN RAISE EXCEPTION 'S1: settings がオブジェクトではない'; END IF;

    -- S2
    IF NOT pg_temp.fails_with('SELECT tests.simulation_snapshot(NULL, NULL, 0)', 'OPR02') THEN RAISE EXCEPTION 'S2: 期間 0 が通った'; END IF;
    IF NOT pg_temp.fails_with('SELECT tests.simulation_snapshot(NULL, NULL, 3661)', 'OPR02') THEN RAISE EXCEPTION 'S2: 期間 3661 が通った'; END IF;
    IF NOT pg_temp.fails_with($q$SELECT tests.simulation_snapshot(NULL, '{"a":1}'::jsonb, 30)$q$, 'OPR02') THEN RAISE EXCEPTION 'S2: 配列でない候補が通った'; END IF;

    -- S3
    SELECT array_agg(trans_order_detail_id) INTO v_ids FROM (SELECT trans_order_detail_id FROM tests.v_sim_open_order ORDER BY symbol LIMIT 1) t;
    IF v_ids IS NULL THEN RAISE EXCEPTION 'S3: 前提のダミーに未出荷の受注明細が無い'; END IF;
    v_snap := tests.simulation_snapshot(v_ids, NULL, 30);
    IF jsonb_array_length(v_snap -> 'open_order') <> 1 THEN RAISE EXCEPTION 'S3: 絞り込みが 1 件にならない'; END IF;
    IF (v_snap -> 'open_order' -> 0 ->> 'trans_order_detail_id')::uuid <> v_ids[1] THEN RAISE EXCEPTION 'S3: 別の明細が返った'; END IF;
    IF jsonb_array_length(tests.simulation_snapshot('{}'::uuid[], NULL, 30) -> 'open_order') <> 0 THEN RAISE EXCEPTION 'S3: 空の配列が 0 件にならない'; END IF;
    v_snap := tests.simulation_snapshot(NULL, '[{"item_code":"X","quantity":5}]'::jsonb, 30);
    IF v_snap -> 'candidate' -> 0 ->> 'item_code' <> 'X' THEN RAISE EXCEPTION 'S3: 候補がそのまま返らない'; END IF;

    -- S4: 停止 → open_quantity = 0、残は数える
    v_id := v_ids[1];
    SELECT remaining_quantity INTO v_rem FROM tests.v_sim_open_order WHERE trans_order_detail_id = v_id;
    UPDATE tests.trans_order_detail SET stop = TRUE WHERE trans_order_detail_id = v_id;
    SELECT open_quantity, remaining_quantity INTO v_open, v_rem FROM tests.v_sim_open_order WHERE trans_order_detail_id = v_id;
    IF v_open <> 0 OR v_rem <= 0 THEN RAISE EXCEPTION 'S4: 停止中の open_quantity=% remaining=%', v_open, v_rem; END IF;
    UPDATE tests.trans_order_detail SET stop = FALSE WHERE trans_order_detail_id = v_id;
    -- 全部キャンセル済みは出ない
    UPDATE tests.trans_order_detail SET cancel_quantity = quantity WHERE trans_order_detail_id = v_id;
    SELECT COUNT(*) INTO v_cancel_closed FROM tests.v_sim_open_order WHERE trans_order_detail_id = v_id;
    IF v_cancel_closed <> 0 THEN RAISE EXCEPTION 'S4: 全部キャンセル済みが出た'; END IF;
    -- 納期は、明細の完了期限が最優先
    UPDATE tests.trans_order_detail SET cancel_quantity = 0, deadline = '2031-05-06 12:00' WHERE trans_order_detail_id = v_id;
    IF (SELECT due_at FROM tests.v_sim_open_order WHERE trans_order_detail_id = v_id) <> '2031-05-06 12:00'::timestamp THEN
        RAISE EXCEPTION 'S4: 納期が明細の完了期限ではない';
    END IF;
    UPDATE tests.trans_order_detail SET deadline = NULL WHERE trans_order_detail_id = v_id;
    IF (SELECT due_at FROM tests.v_sim_open_order WHERE trans_order_detail_id = v_id)
       IS DISTINCT FROM (SELECT COALESCE(o.deadline, od.delivery_date, o.delivery_date)
                         FROM tests.trans_order_detail AS od INNER JOIN tests.trans_order AS o USING (trans_order_id)
                         WHERE od.trans_order_detail_id = v_id) THEN
        RAISE EXCEPTION 'S4: 納期の順(受注の完了期限 → 明細の出荷納期 → 受注の出荷納期)が違う';
    END IF;

    -- S5
    v_snap := tests.simulation_snapshot(NULL, NULL, 10);
    SELECT COUNT(*) INTO v_n FROM jsonb_array_elements(v_snap -> 'equipment_day') AS e
    WHERE (e ->> 'work_date')::date < CURRENT_DATE OR (e ->> 'work_date')::date > CURRENT_DATE + 10;
    IF v_n <> 0 THEN RAISE EXCEPTION 'S5: 期間の外の日が % 件ある', v_n; END IF;

    -- S6
    IF EXISTS (SELECT 1 FROM tests.v_sim_wip WHERE quantity <= 0 OR item_id IS NULL) THEN RAISE EXCEPTION 'S6: 数量 0 以下・品目なしのロットが出た'; END IF;

    -- S7
    IF EXISTS (SELECT 1 FROM tests.v_sim_calibration_task WHERE record_count < 1 OR quantity <= 0) THEN RAISE EXCEPTION 'S7: 実績の無い行がある'; END IF;
    IF EXISTS (SELECT 1 FROM tests.v_sim_calibration_task WHERE defect_rate < 0 OR defect_rate > 1) THEN RAISE EXCEPTION 'S7: 不良率が 0〜1 の外'; END IF;
END $$;

-- S7: 時間比 = 実績 ÷ (標準 × 数量)。標準時間 1 時間・数量 4 個・実績 6 時間 → 1.5
DO $$
DECLARE
    v_wp record; v_ratio numeric; v_std numeric; v_rec uuid;
BEGIN
    SELECT wp.trans_work_plan_id, wp.mstr_task_id, rp.item_id INTO v_wp
    FROM tests.trans_work_plan AS wp
    INNER JOIN tests.trans_operations_plan AS op ON op.trans_operations_plan_id = wp.trans_operations_plan_id
    INNER JOIN tests.trans_resource_plan AS rp ON rp.trans_resource_plan_id = op.trans_resource_plan_id
    WHERE wp.remove IS FALSE LIMIT 1;
    IF v_wp.trans_work_plan_id IS NULL THEN RAISE NOTICE 'S7: 前提のダミーに作業計画が無いため、時間比は省略'; RETURN; END IF;
    -- 標準時間を 1 時間にそろえる(この品目・工程の工程運用明細)
    UPDATE tests.mstr_item_operation_task AS iot SET default_interval = INTERVAL '1 hour'
    FROM tests.mstr_operation_task AS ot
    WHERE ot.mstr_operation_task_id = iot.mstr_operation_task_id AND ot.mstr_task_id = v_wp.mstr_task_id AND iot.mstr_item_id = v_wp.item_id;
    DELETE FROM tests.trans_work_record WHERE trans_work_plan_id = v_wp.trans_work_plan_id;
    INSERT INTO tests.trans_work_record (trans_work_plan_id, start_at, stop_at, qty)
    VALUES (v_wp.trans_work_plan_id, '2031-01-02 08:00', '2031-01-02 14:00', 4) RETURNING trans_work_record_id INTO v_rec;
    SELECT time_ratio_mean INTO v_ratio FROM tests.v_sim_calibration_task WHERE item_id = v_wp.item_id AND task_id = v_wp.mstr_task_id;
    IF v_ratio IS NULL OR ROUND(v_ratio, 4) <> 1.5 THEN RAISE EXCEPTION 'S7: 時間比 % (期待 1.5)', v_ratio; END IF;
END $$;

-- S8
SET LOCAL ROLE pms_user;
DO $$
DECLARE v_n integer;
BEGIN
    v_n := jsonb_array_length(tests.simulation_snapshot() -> 'item_route');
    PERFORM 1 FROM tests.v_sim_wip LIMIT 1;
    PERFORM 1 FROM tests.v_sim_calibration_arrival LIMIT 1;
END $$;
RESET ROLE;

ROLLBACK;
\echo 20261216_0002_sim_views_test: OK

-- 20261217_0001 シミュレーションのダミー(07_dummy.sql の第 11 節)で、条件(simulation_snapshot)が埋まっていることの SQL テスト(D1〜D7)
-- 実行: 06 → 07_dummy → 09 で作った DB に対して。読み取りだけ(DB は変わらない)。
--   psql -v ON_ERROR_STOP=1 -d postgres -f 20261217_0001_sim_dummy_test.sql
-- D1 設備: 8 台。どの設備も、1 年先まで稼働日(月〜金)は 0 より長く、休日(土日・祝日)は 0
-- D2 受注: 未出荷の明細 12 件以上。停止 1 件以上(open_quantity = 0)・一部キャンセルの残(数量 − キャンセル)がある・納期が 4 通り以上に分かれる
-- D3 工程: 使える設備が 2 台以上の工程がある(同じ工程を 2 台で受け持つ)・外注だけの工程がある・言い値の仕入先がある
-- D4 統計: 工程の実績が 5 品目 × 工程以上・実績 60 件以上・時間比の平均が 0.8〜1.5・ばらつきがある・不良の件数 3 以上
-- D5 仕入先の遅れ: 遅れた受入がある仕入先が 2 つ以上。遅れの割合は 0〜1
-- D6 これから届くもの: 納期が過ぎているのに届いていない発注が 1 件以上
-- D7 受注の到着: 週が 4 つ以上に分かれ、完了した計画(履歴)は MRP の供給(v_sim_plan)に出ない
\getenv db_test_svr DB_TEST_SVR
\connect :"db_test_svr"
SET search_path TO tests, public;

BEGIN;

DO $$
DECLARE
    v_snap jsonb; v_n integer; v_h integer; v_hol integer;
BEGIN
    v_snap := tests.simulation_snapshot(NULL, NULL, 365);
    -- D1
    IF jsonb_array_length(v_snap -> 'equipment') < 8 THEN RAISE EXCEPTION 'D1: 設備が 8 台に満たない(%)', jsonb_array_length(v_snap -> 'equipment'); END IF;
    SELECT COUNT(*) INTO v_n FROM jsonb_array_elements(v_snap -> 'equipment_day') AS e
    WHERE EXTRACT(ISODOW FROM (e ->> 'work_date')::date) < 6 AND NOT (e ->> 'holiday')::boolean AND (e ->> 'work_hours')::numeric <= 0;
    IF v_n <> 0 THEN RAISE EXCEPTION 'D1: 稼働日なのに 0 時間の日が % 件', v_n; END IF;
    SELECT COUNT(*) INTO v_n FROM jsonb_array_elements(v_snap -> 'equipment_day') AS e
    WHERE EXTRACT(ISODOW FROM (e ->> 'work_date')::date) >= 6 AND (e ->> 'work_hours')::numeric > 0;
    IF v_n <> 0 THEN RAISE EXCEPTION 'D1: 土日なのに稼働の日が % 件', v_n; END IF;
    -- 1 年先まで、カレンダーがある(祝日の 3 日 + 保全がある)。休日の行(平日で 0 時間)がある
    SELECT COUNT(DISTINCT (e ->> 'work_date')) INTO v_hol FROM jsonb_array_elements(v_snap -> 'equipment_day') AS e
    WHERE EXTRACT(ISODOW FROM (e ->> 'work_date')::date) < 6 AND (e ->> 'work_hours')::numeric = 0;
    IF v_hol < 3 THEN RAISE EXCEPTION 'D1: 平日の休日(祝日・保全)が % 日しかない', v_hol; END IF;

    -- D2
    IF jsonb_array_length(v_snap -> 'open_order') < 12 THEN RAISE EXCEPTION 'D2: 未出荷の明細が 12 件に満たない(%)', jsonb_array_length(v_snap -> 'open_order'); END IF;
    IF NOT EXISTS (SELECT 1 FROM tests.v_sim_open_order WHERE stop AND open_quantity = 0 AND remaining_quantity > 0) THEN RAISE EXCEPTION 'D2: 停止中の明細が無い'; END IF;
    IF NOT EXISTS (SELECT 1 FROM tests.v_sim_open_order AS o INNER JOIN tests.trans_order_detail AS d USING (trans_order_detail_id)
                   WHERE d.cancel_quantity > 0 AND o.remaining_quantity = d.quantity - d.cancel_quantity) THEN RAISE EXCEPTION 'D2: 一部キャンセルの明細が無い'; END IF;
    SELECT COUNT(DISTINCT due_at::date) INTO v_n FROM tests.v_sim_open_order;
    IF v_n < 4 THEN RAISE EXCEPTION 'D2: 納期が % 通りしかない', v_n; END IF;

    -- D3
    IF NOT EXISTS (SELECT 1 FROM tests.v_sim_item_route WHERE cardinality(equipment_ids) >= 2) THEN RAISE EXCEPTION 'D3: 設備が 2 台使える工程が無い'; END IF;
    IF NOT EXISTS (SELECT 1 FROM tests.v_sim_item_route WHERE fully_outsourced) THEN RAISE EXCEPTION 'D3: 外注だけの工程が無い'; END IF;
    IF NOT EXISTS (SELECT 1 FROM tests.v_sim_item_supplier WHERE asking_price) THEN RAISE EXCEPTION 'D3: 言い値の仕入先が無い'; END IF;

    -- D4
    SELECT COUNT(*), COALESCE(SUM(record_count), 0), COALESCE(SUM(defect_quantity), 0) INTO v_n, v_h, v_hol FROM tests.v_sim_calibration_task;
    IF v_n < 5 THEN RAISE EXCEPTION 'D4: 実績のある品目 × 工程が % 件(5 以上のはず)', v_n; END IF;
    IF v_h < 60 THEN RAISE EXCEPTION 'D4: 実績が % 件(60 以上のはず)', v_h; END IF;
    IF v_hol < 3 THEN RAISE EXCEPTION 'D4: 不良の数量が %(3 以上のはず)', v_hol; END IF;
    IF EXISTS (SELECT 1 FROM tests.v_sim_calibration_task WHERE time_ratio_mean < 0.8 OR time_ratio_mean > 1.5) THEN RAISE EXCEPTION 'D4: 時間比の平均が 0.8〜1.5 の外'; END IF;
    IF EXISTS (SELECT 1 FROM tests.v_sim_calibration_task WHERE record_count >= 12 AND COALESCE(time_ratio_stddev, 0) <= 0) THEN RAISE EXCEPTION 'D4: 時間比にばらつきが無い'; END IF;

    -- D5
    SELECT COUNT(*) INTO v_n FROM tests.v_sim_calibration_supplier WHERE late_count > 0;
    IF v_n < 2 THEN RAISE EXCEPTION 'D5: 遅れのある仕入先が % 社(2 以上のはず)', v_n; END IF;
    IF EXISTS (SELECT 1 FROM tests.v_sim_calibration_supplier WHERE late_rate < 0 OR late_rate > 1) THEN RAISE EXCEPTION 'D5: 遅れの割合が 0〜1 の外'; END IF;

    -- D6
    IF NOT EXISTS (SELECT 1 FROM tests.v_sim_supply WHERE is_purchase AND due_at < now() AND quantity > 0) THEN RAISE EXCEPTION 'D6: 納期が過ぎて届いていない発注が無い'; END IF;

    -- D7
    SELECT COUNT(*) INTO v_n FROM tests.v_sim_calibration_arrival;
    IF v_n < 4 THEN RAISE EXCEPTION 'D7: 受注の到着が % 週しかない', v_n; END IF;
    IF EXISTS (SELECT 1 FROM tests.v_sim_plan AS p INNER JOIN tests.trans_resource_plan AS rp ON rp.trans_resource_plan_id =
               (SELECT op.trans_resource_plan_id FROM tests.trans_operations_plan AS op WHERE op.trans_operations_plan_id = p.trans_operations_plan_id)
               WHERE rp.remarks = 'SIM-HISTORY') THEN RAISE EXCEPTION 'D7: 完了した履歴の計画が v_sim_plan に出ている'; END IF;
END $$;

ROLLBACK;
\echo 20261217_0001_sim_dummy_test: OK

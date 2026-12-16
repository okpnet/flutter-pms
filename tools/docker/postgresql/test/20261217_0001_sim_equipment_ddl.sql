-- 20261217_0001 設備の稼働日の展開を直す(v_sim_equipment_day → v_sim_equipment と、simulation_snapshot の差し替え)の DDL(差分)
-- 理由: 稼働カレンダーは「設備の行 → 会社標準の行(設備なし) → 既定(月〜金 8 時間・08:00)」の順に引く(mrp_capacity・mrp_start_time)。
--   v_sim_equipment_day は設備の行だけを出していたため、会社標準の稼働日が設備に展開されなかった。
-- 直し方: ビューは設備(と使える工程)だけにし、設備 × 日は simulation_snapshot が、期間の日数分だけ MRP と同じ関数で展開する。
-- 既存の DB に当てるときだけ使う(取り込み後は 06 に入る)。
\getenv db_test_svr DB_TEST_SVR
\connect :"db_test_svr"
SET search_path TO tests, public;

DROP VIEW IF EXISTS tests.v_sim_equipment_day;

CREATE OR REPLACE VIEW tests.v_sim_equipment AS
SELECT
    e.mstr_equipment_id AS equipment_id
    , e.symbol
    , e.code AS equipment_code
    , ARRAY(
        SELECT DISTINCT tl.mstr_task_id
        FROM tests.mstr_equipment_available AS ea
        INNER JOIN tests.mstr_task_location AS tl
            ON tl.mstr_task_location_id = ea.mstr_task_location_id AND tl.remove IS FALSE
        WHERE ea.mstr_equipment_id = e.mstr_equipment_id AND ea.remove IS FALSE
        ORDER BY 1
      ) AS task_ids
FROM tests.mstr_equipment AS e
WHERE e.remove IS FALSE;

COMMENT ON VIEW tests.v_sim_equipment IS '@primaryKey equipment_id
@unique symbol
@foreignKey (equipment_id) references mstr_equipment (mstr_equipment_id)
シミュレーション用: 設備と、設備が使える工程(稼働日は simulation_snapshot が、稼働カレンダーから期間の日数分だけ展開する)';
COMMENT ON COLUMN tests.v_sim_equipment.equipment_id IS '設備ID';
COMMENT ON COLUMN tests.v_sim_equipment.equipment_code IS '設備コード';
COMMENT ON COLUMN tests.v_sim_equipment.task_ids IS '設備が使える工程(工程ID)';

CREATE OR REPLACE FUNCTION tests.simulation_snapshot(
    p_order_detail_ids uuid[] DEFAULT NULL,
    p_candidate jsonb DEFAULT NULL,
    p_horizon_days integer DEFAULT 365
) RETURNS jsonb AS $$
DECLARE
    v_h integer := COALESCE(p_horizon_days, 365);
BEGIN
    IF v_h < 1 OR v_h > 3660 THEN
        RAISE EXCEPTION '期間は 1〜3660 日で指定してください(%)', v_h USING ERRCODE = 'OPR02';
    END IF;
    IF p_candidate IS NOT NULL AND jsonb_typeof(p_candidate) <> 'array' THEN
        RAISE EXCEPTION '候補は配列で渡してください' USING ERRCODE = 'OPR02';
    END IF;
    RETURN jsonb_build_object(
        'generated_at', to_jsonb(now()),
        'horizon_days', v_h,
        'candidate', COALESCE(p_candidate, '[]'::jsonb),
        'settings', COALESCE((SELECT a.settings -> 'simulation' FROM tests.info_app AS a WHERE a.remove IS FALSE LIMIT 1), '{}'::jsonb),
        'equipment', COALESCE((SELECT jsonb_agg(to_jsonb(x) ORDER BY x.equipment_id) FROM tests.v_sim_equipment AS x), '[]'::jsonb),
        -- 設備 × 日: MRP と同じ引き方(設備の行 → 会社標準の行 → 月〜金 8 時間)。期間の外の日は出さない
        'equipment_day', COALESCE((
            SELECT jsonb_agg(jsonb_build_object(
                       'equipment_id', e.equipment_id,
                       'work_date', d.work_date,
                       'start_time', tests.mrp_start_time(e.equipment_id, d.work_date),
                       'work_hours', ROUND(tests.mrp_capacity(e.equipment_id, d.work_date), 2),
                       'holiday', tests.mrp_capacity(e.equipment_id, d.work_date) <= 0)
                   ORDER BY e.equipment_id, d.work_date)
            FROM tests.v_sim_equipment AS e
            CROSS JOIN LATERAL (SELECT g::date AS work_date FROM generate_series(CURRENT_DATE, CURRENT_DATE + v_h, INTERVAL '1 day') AS g) AS d), '[]'::jsonb),
        'item_route', COALESCE((SELECT jsonb_agg(to_jsonb(x) ORDER BY x.item_id, x.sequence) FROM tests.v_sim_item_route AS x), '[]'::jsonb),
        'item_bom', COALESCE((SELECT jsonb_agg(to_jsonb(x) ORDER BY x.parent_item_id, x.child_item_id) FROM tests.v_sim_item_bom AS x), '[]'::jsonb),
        'item_supplier', COALESCE((SELECT jsonb_agg(to_jsonb(x) ORDER BY x.item_id, x.priority) FROM tests.v_sim_item_supplier AS x), '[]'::jsonb),
        'open_order', COALESCE((SELECT jsonb_agg(to_jsonb(x) ORDER BY x.due_at, x.symbol)
            FROM tests.v_sim_open_order AS x
            WHERE p_order_detail_ids IS NULL OR x.trans_order_detail_id = ANY (p_order_detail_ids)), '[]'::jsonb),
        'plan', COALESCE((SELECT jsonb_agg(to_jsonb(x) ORDER BY x.trans_operations_plan_id, x.sequence) FROM tests.v_sim_plan AS x), '[]'::jsonb),
        'wip', COALESCE((SELECT jsonb_agg(to_jsonb(x) ORDER BY x.item_id, x.symbol) FROM tests.v_sim_wip AS x), '[]'::jsonb),
        'supply', COALESCE((SELECT jsonb_agg(to_jsonb(x) ORDER BY x.due_at, x.symbol) FROM tests.v_sim_supply AS x), '[]'::jsonb),
        'calibration', jsonb_build_object(
            'task', COALESCE((SELECT jsonb_agg(to_jsonb(x) ORDER BY x.item_id, x.task_id) FROM tests.v_sim_calibration_task AS x), '[]'::jsonb),
            'supplier', COALESCE((SELECT jsonb_agg(to_jsonb(x) ORDER BY x.supplier_id) FROM tests.v_sim_calibration_supplier AS x), '[]'::jsonb),
            'arrival', COALESCE((SELECT jsonb_agg(to_jsonb(x) ORDER BY x.week_start) FROM tests.v_sim_calibration_arrival AS x), '[]'::jsonb),
            'cancel', COALESCE((SELECT jsonb_agg(to_jsonb(x) ORDER BY x.customer_id) FROM tests.v_sim_calibration_cancel AS x), '[]'::jsonb),
            'equipment', COALESCE((SELECT jsonb_agg(to_jsonb(x) ORDER BY x.equipment_id) FROM tests.v_sim_calibration_equipment AS x), '[]'::jsonb)
        )
    );
END;
$$ LANGUAGE plpgsql STABLE;

COMMENT ON FUNCTION tests.simulation_snapshot(uuid[], jsonb, integer) IS 'シミュレーションの条件を 1 回で取り出す(読み取り専用)。p_order_detail_ids = 対象の受注明細(NULL は全部)。p_candidate = まだ登録していない候補の注文(配列)をそのまま返す。p_horizon_days = 期間(日。標準は 365)。設備 × 日は、MRP と同じ引き方(設備の行 → 会社標準の行 → 月〜金 8 時間)で、今日から期間の末日まで展開する。errcode OPR02 = 引数が不正';

-- 標準時間は、生産計画 1 件の全数量あたりの時間(MRP の mrp_task_hours。1 個あたりではない)。
-- 実績の時間比 = 実績の時間 ÷ (標準時間 × 実績の数量 ÷ 計画の数量)。計画の数量が無いときは、実績の数量 = 全数量とみなす。
COMMENT ON COLUMN tests.v_sim_item_route.standard_hours IS '標準時間(時間。生産計画 1 件の全数量あたり。MRP の mrp_task_hours と同じ)';

CREATE OR REPLACE VIEW tests.v_sim_calibration_task AS
WITH rec AS (
    SELECT
        rp.item_id
        , wp.mstr_task_id AS task_id
        , wr.trans_work_record_id
        , wr.qty
        , EXTRACT(EPOCH FROM (wr.stop_at - wr.start_at)) / 3600 AS actual_hours
        , tests.mrp_task_hours(rp.item_id, wp.mstr_task_id) * wr.qty / COALESCE(NULLIF(op.quantity, 0), wr.qty) AS std_hours
    FROM tests.trans_work_record AS wr
    INNER JOIN tests.trans_work_plan AS wp ON wp.trans_work_plan_id = wr.trans_work_plan_id
    INNER JOIN tests.trans_operations_plan AS op ON op.trans_operations_plan_id = wp.trans_operations_plan_id
    INNER JOIN tests.trans_resource_plan AS rp ON rp.trans_resource_plan_id = op.trans_resource_plan_id
    WHERE wr.remove IS FALSE AND COALESCE(wr.qty, 0) > 0 AND wr.stop_at > wr.start_at
), bad AS (
    SELECT cw.trans_work_record_id, SUM(cw.quantity) AS q
    FROM tests.trans_complaint_work AS cw
    INNER JOIN tests.trans_complaint AS c ON c.trans_complaint_id = cw.trans_complaint_id AND c.remove IS FALSE
    WHERE cw.remove IS FALSE
    GROUP BY cw.trans_work_record_id
)
SELECT
    r.item_id
    , r.task_id
    , i.symbol
    , COUNT(*)::integer AS record_count
    , SUM(r.qty) AS quantity
    , AVG(r.actual_hours / r.std_hours) FILTER (WHERE r.std_hours > 0) AS time_ratio_mean
    , STDDEV_SAMP(r.actual_hours / r.std_hours) FILTER (WHERE r.std_hours > 0) AS time_ratio_stddev
    , COALESCE(SUM(b.q), 0) AS defect_quantity
    , COALESCE(SUM(b.q), 0) / NULLIF(SUM(r.qty), 0) AS defect_rate
FROM rec AS r
INNER JOIN tests.mstr_item AS i ON i.mstr_item_id = r.item_id
LEFT JOIN bad AS b ON b.trans_work_record_id = r.trans_work_record_id
GROUP BY r.item_id, r.task_id, i.symbol;

COMMENT ON COLUMN tests.v_sim_calibration_task.time_ratio_mean IS '実績時間 ÷ 標準時間の平均(標準時間は、実績の数量ぶん = 標準 × 実績の数量 ÷ 計画の数量)';

DO $$
DECLARE v_owner text;
BEGIN
    SELECT pg_get_userbyid(c.relowner) INTO v_owner FROM pg_class AS c WHERE c.oid = 'tests.v_order_detail_balance'::regclass;
    EXECUTE format('ALTER VIEW tests.v_sim_equipment OWNER TO %I', v_owner);
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'pms_user') THEN GRANT SELECT ON tests.v_sim_equipment TO pms_user; END IF;
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'pms_admin') THEN GRANT ALL ON tests.v_sim_equipment TO pms_admin; END IF;
    EXECUTE format('ALTER FUNCTION tests.simulation_snapshot(uuid[], jsonb, integer) OWNER TO %I', v_owner);
END $$;

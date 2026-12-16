-- 20261217_0002 設定(info_app.settings)の simulation の節の SQL テスト(T1〜T4)
-- 実行: 06 → 07_dummy → 09 で作った DB に対して(06 に取り込んだあとは DDL は不要)。
-- 1 つのトランザクションで行い、最後に ROLLBACK する。
--   psql -v ON_ERROR_STOP=1 -d postgres -f 20261217_0002_sim_settings_test.sql
-- T1 既定の設定に simulation の節があり、既存の節(version・stamp・pdf)は残っている
-- T2 simulation の既定値(試行回数・信頼水準・根拠のない仮定は無効)
-- T3 履歴の表(history_info_app)の既定値にも同じ節がある
-- T4 一般ユーザー(pms_user のメンバーで pms_admin でない)は変更できない(ADM01)。管理者は変更できる
\getenv db_test_svr DB_TEST_SVR
\connect :"db_test_svr"
SET search_path TO tests, public;

BEGIN;

DO $$
DECLARE
    v_s jsonb; v_h jsonb; v_id uuid;
BEGIN
    SELECT settings INTO v_s FROM tests.info_app WHERE remove IS FALSE LIMIT 1;
    IF v_s IS NULL THEN RAISE EXCEPTION 'T1: 前提の info_app の行が無い'; END IF;
    IF NOT (v_s ? 'simulation' AND v_s ? 'version' AND v_s ? 'stamp' AND v_s ? 'pdf') THEN
        RAISE EXCEPTION 'T1: 節が足りない(%)', (SELECT array_agg(k) FROM jsonb_object_keys(v_s) AS k);
    END IF;
    -- T2
    IF (v_s #>> '{simulation,trials}')::int <> 200
       OR (v_s #>> '{simulation,answerConfidence}')::numeric <> 0.9
       OR (v_s #>> '{simulation,maxSteps}')::int <> 400
       OR (v_s #>> '{simulation,useCalibration}')::boolean IS NOT TRUE
       OR (v_s #>> '{simulation,useFutureOrders}')::boolean IS NOT TRUE
       OR (v_s #>> '{simulation,equipmentFailure}')::boolean IS NOT FALSE
       OR (v_s #>> '{simulation,overtime}')::boolean IS NOT FALSE
       OR jsonb_typeof(v_s #> '{simulation,workers}') <> 'null' THEN
        RAISE EXCEPTION 'T2: 既定値が違う(%)', v_s -> 'simulation';
    END IF;
    -- T3: 履歴の表の既定値(列の既定の式を評価する)
    EXECUTE (SELECT 'SELECT ' || pg_get_expr(d.adbin, d.adrelid)
             FROM pg_attrdef d JOIN pg_attribute a ON a.attrelid = d.adrelid AND a.attnum = d.adnum
             WHERE d.adrelid = 'tests.history_info_app'::regclass AND a.attname = 'settings') INTO v_h;
    IF NOT (v_h ? 'simulation') OR v_h -> 'simulation' <> v_s -> 'simulation' THEN
        RAISE EXCEPTION 'T3: 履歴の既定値に節が無い・違う(%)', v_h -> 'simulation';
    END IF;
END $$;

-- T4
DO $$
DECLARE
    v_id uuid; v_ok boolean := FALSE;
BEGIN
    IF (SELECT count(*) FROM pg_roles WHERE rolname IN ('pms_user', 'pms_admin')) <> 2 THEN
        RAISE NOTICE 'T4 を省く: ロール pms_user・pms_admin が無い';
        RETURN;
    END IF;
    SELECT info_app_id INTO v_id FROM tests.info_app WHERE remove IS FALSE LIMIT 1;
    BEGIN
        CREATE ROLE tmp_sim_user NOLOGIN IN ROLE pms_user;
        CREATE ROLE tmp_sim_admin NOLOGIN IN ROLE pms_admin;
    EXCEPTION WHEN insufficient_privilege THEN
        RAISE NOTICE 'T4 を省く: ロールを作る権限が無い';
        RETURN;
    END;
    SET LOCAL ROLE tmp_sim_user;
    BEGIN
        UPDATE tests.info_app SET settings = jsonb_set(settings, '{simulation,trials}', '500') WHERE info_app_id = v_id;
    EXCEPTION WHEN OTHERS THEN
        IF SQLSTATE = 'ADM01' THEN v_ok := TRUE; ELSE RAISE; END IF;
    END;
    RESET ROLE;
    IF NOT v_ok THEN RAISE EXCEPTION 'T4: 一般ユーザーが変更できた(ADM01 にならない)'; END IF;
    SET LOCAL ROLE tmp_sim_admin;
    UPDATE tests.info_app SET settings = jsonb_set(settings, '{simulation,trials}', '500') WHERE info_app_id = v_id;
    RESET ROLE;
    IF (SELECT (settings #>> '{simulation,trials}')::int FROM tests.info_app WHERE info_app_id = v_id) <> 500 THEN
        RAISE EXCEPTION 'T4: 管理者の変更が反映されない';
    END IF;
END $$;

ROLLBACK;

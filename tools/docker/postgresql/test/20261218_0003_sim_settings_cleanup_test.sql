-- 20261218_0003 設定(info_app.settings)の simulation の節の整理の SQL テスト(T1〜T2)
-- 実行: 06 → 07_dummy → 09 で作った DB に対して。1 つのトランザクションで行い、最後に ROLLBACK する。
--   psql -v ON_ERROR_STOP=1 -d postgres -f 20261218_0003_sim_settings_cleanup_test.sql
-- T1 既定値に古いキー(trials・answerConfidence・maxSteps・overtime)が無く、履歴の既定値と一致する
-- T2 古いキーを外す UPDATE(DDL と同じ文)は、他のキー・他の節を残す
\getenv db_test_svr DB_TEST_SVR
\connect :"db_test_svr"
SET search_path TO tests, public;

BEGIN;

DO $$
DECLARE
    v_d jsonb; v_h jsonb;
BEGIN
    EXECUTE (SELECT 'SELECT ' || pg_get_expr(d.adbin, d.adrelid)
             FROM pg_attrdef d JOIN pg_attribute a ON a.attrelid = d.adrelid AND a.attnum = d.adnum
             WHERE d.adrelid = 'tests.info_app'::regclass AND a.attname = 'settings') INTO v_d;
    EXECUTE (SELECT 'SELECT ' || pg_get_expr(d.adbin, d.adrelid)
             FROM pg_attrdef d JOIN pg_attribute a ON a.attrelid = d.adrelid AND a.attnum = d.adnum
             WHERE d.adrelid = 'tests.history_info_app'::regclass AND a.attname = 'settings') INTO v_h;
    IF (v_d -> 'simulation') ?| ARRAY['trials', 'answerConfidence', 'maxSteps', 'overtime'] THEN
        RAISE EXCEPTION 'T1: 既定値に古いキーが残っている(%)', v_d -> 'simulation';
    END IF;
    IF v_d -> 'simulation' <> v_h -> 'simulation' THEN
        RAISE EXCEPTION 'T1: 履歴の既定値と違う';
    END IF;
END $$;

DO $$
DECLARE
    v_id uuid; v_s jsonb;
BEGIN
    SELECT info_app_id INTO v_id FROM tests.info_app WHERE remove IS FALSE LIMIT 1;
    IF v_id IS NULL THEN RAISE EXCEPTION 'T2: 前提の info_app の行が無い'; END IF;
    -- 管理者として更新する(トリガーが一般ユーザーを止めるため、ロールは変えずに行を直接作り替える)
    SET LOCAL session_replication_role = replica;
    UPDATE tests.info_app SET settings = settings || jsonb_build_object('simulation',
        '{"trials":200,"answerConfidence":0.9,"maxSteps":400,"overtime":false,"useCalibration":true,"useFutureOrders":true,"setupHours":0.5}'::jsonb)
    WHERE info_app_id = v_id;
    UPDATE tests.info_app SET settings = jsonb_set(settings, '{simulation}', (settings -> 'simulation') - 'trials' - 'answerConfidence' - 'maxSteps' - 'overtime')
    WHERE remove IS FALSE AND jsonb_typeof(settings -> 'simulation') = 'object';
    SELECT settings INTO v_s FROM tests.info_app WHERE info_app_id = v_id;
    IF (v_s -> 'simulation') ?| ARRAY['trials', 'answerConfidence', 'maxSteps', 'overtime'] THEN
        RAISE EXCEPTION 'T2: 古いキーが残っている(%)', v_s -> 'simulation';
    END IF;
    IF (v_s #>> '{simulation,setupHours}')::numeric <> 0.5 OR (v_s #>> '{simulation,useFutureOrders}')::boolean IS NOT TRUE
       OR NOT (v_s ? 'version' AND v_s ? 'stamp' AND v_s ? 'pdf') THEN
        RAISE EXCEPTION 'T2: 他のキー・節が変わった(%)', v_s;
    END IF;
END $$;

ROLLBACK;

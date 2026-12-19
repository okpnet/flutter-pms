-- 20261216_0003 シミュレーションの結果の保存(sim_run・sim_candidate・sim_mrp_result・sim_save)の SQL テスト(R1〜R7)
-- 決定: issue/202612.md#20261215_0001 の 5.3・B.4(運用の表と切り離す)。
-- 実行: 06 → 07_dummy → 09 で作った DB に対して。1 つのトランザクションで行い、最後に ROLLBACK する(DB は変わらない)。
--   psql -v ON_ERROR_STOP=1 -d postgres -f 20261216_0003_sim_save_test.sql
-- R1 保存: 実行・候補・MRP の結果が 1 回で入る。担当者・履歴 ID・シンボル・期間・試行・種・回答納期・要約が入る
-- R2 候補なし・MRP の結果なしでも保存できる(標準の試行 1・期間 365)
-- R3 エラー: OPR00 担当者が無い / OPR02 条件・結果がオブジェクトでない・期間・試行が不正・候補の品目が無い・数量 0
-- R4 CHECK: 期間 0・数量 0 は直接の登録でも止まる
-- R5 切り離し: sim_* は運用の表への外部キーを持たない(sim_* の中だけ)
-- R6 失敗したら何も残らない(候補の不正で、実行も入らない)
-- R7 一般ユーザー(pms_user)が保存・読める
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
    v_staff uuid; v_item uuid; v_snap jsonb; v_run tests.sim_run; v_n integer; v_before integer; v_fk integer;
BEGIN
    SELECT s.info_staff_id INTO v_staff FROM tests.info_staff AS s WHERE upper(s.code) = 'ADMIN' AND s.remove IS FALSE LIMIT 1;
    SELECT i.mstr_item_id INTO v_item FROM tests.mstr_item AS i WHERE i.remove IS FALSE LIMIT 1;
    IF v_staff IS NULL OR v_item IS NULL THEN RAISE EXCEPTION '前提のダミー(担当者 ADMIN・品目)が無い'; END IF;
    PERFORM set_config('jwt.claims.staff_id', v_staff::text, true);

    -- R1
    v_snap := tests.simulation_snapshot(NULL, jsonb_build_array(
        jsonb_build_object('item_id', v_item, 'quantity', 5, 'express', true, 'desired_due', '2031-03-01 00:00'),
        jsonb_build_object('item_id', v_item, 'quantity', 2)), 90);
    v_run := tests.sim_save(v_snap, '{"trials":200,"seed":42,"answer_due":"2031-03-20 00:00","summary":{"p90":"2031-03-20"}}'::jsonb,
        TRUE, '検証', NULL, '{"suggestions":[]}'::jsonb, gen_random_uuid());
    IF v_run.staff_id <> v_staff OR v_run.staff_history_id IS NULL THEN RAISE EXCEPTION 'R1: 担当者が入らない'; END IF;
    IF COALESCE(v_run.symbol, '') = '' THEN RAISE EXCEPTION 'R1: シンボルが付かない'; END IF;
    IF v_run.horizon_days <> 90 OR v_run.trials <> 200 OR v_run.seed <> 42 OR NOT v_run.mrp_preview THEN RAISE EXCEPTION 'R1: 期間・試行・種・MRP の事前検証が入らない'; END IF;
    IF v_run.answer_due <> '2031-03-20'::timestamp OR v_run.summary ->> 'p90' <> '2031-03-20' OR v_run.trans_mrp_run_id IS NULL THEN RAISE EXCEPTION 'R1: 回答納期・要約・MRP の実行 ID が入らない'; END IF;
    IF v_run.snapshot -> 'open_order' IS NULL THEN RAISE EXCEPTION 'R1: 条件の写しが入らない'; END IF;
    SELECT COUNT(*) INTO v_n FROM tests.sim_candidate WHERE sim_run_id = v_run.sim_run_id;
    IF v_n <> 2 THEN RAISE EXCEPTION 'R1: 候補が % 件(期待 2)', v_n; END IF;
    IF NOT EXISTS (SELECT 1 FROM tests.sim_candidate WHERE sim_run_id = v_run.sim_run_id AND express AND quantity = 5 AND desired_due = '2031-03-01') THEN
        RAISE EXCEPTION 'R1: 候補の特急・数量・希望の納期が入らない';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM tests.sim_mrp_result WHERE sim_run_id = v_run.sim_run_id AND result ? 'suggestions') THEN RAISE EXCEPTION 'R1: MRP の結果が入らない'; END IF;

    -- R2
    v_run := tests.sim_save('{}'::jsonb, '{}'::jsonb);
    IF v_run.horizon_days <> 365 OR v_run.trials <> 1 OR v_run.mrp_preview THEN RAISE EXCEPTION 'R2: 標準値が入らない'; END IF;
    IF EXISTS (SELECT 1 FROM tests.sim_candidate WHERE sim_run_id = v_run.sim_run_id)
       OR EXISTS (SELECT 1 FROM tests.sim_mrp_result WHERE sim_run_id = v_run.sim_run_id) THEN RAISE EXCEPTION 'R2: 候補・MRP の結果が入った'; END IF;

    -- R3
    IF NOT pg_temp.fails_with(format('SELECT tests.sim_save(%L::jsonb, %L::jsonb, false, NULL, %L)', '{}', '{}', gen_random_uuid()), 'OPR00') THEN RAISE EXCEPTION 'R3: 担当者が無いのは OPR00'; END IF;
    IF NOT pg_temp.fails_with($q$SELECT tests.sim_save(NULL, '{}'::jsonb)$q$, 'OPR02') THEN RAISE EXCEPTION 'R3: 条件が NULL'; END IF;
    IF NOT pg_temp.fails_with($q$SELECT tests.sim_save('[]'::jsonb, '{}'::jsonb)$q$, 'OPR02') THEN RAISE EXCEPTION 'R3: 条件が配列'; END IF;
    IF NOT pg_temp.fails_with($q$SELECT tests.sim_save('{}'::jsonb, NULL)$q$, 'OPR02') THEN RAISE EXCEPTION 'R3: 結果が NULL'; END IF;
    IF NOT pg_temp.fails_with($q$SELECT tests.sim_save('{"horizon_days":0}'::jsonb, '{}'::jsonb)$q$, 'OPR02') THEN RAISE EXCEPTION 'R3: 期間 0'; END IF;
    IF NOT pg_temp.fails_with($q$SELECT tests.sim_save('{}'::jsonb, '{"trials":0}'::jsonb)$q$, 'OPR02') THEN RAISE EXCEPTION 'R3: 試行 0'; END IF;
    IF NOT pg_temp.fails_with($q$SELECT tests.sim_save('{"candidate":{"a":1}}'::jsonb, '{}'::jsonb)$q$, 'OPR02') THEN RAISE EXCEPTION 'R3: 候補が配列でない'; END IF;
    IF NOT pg_temp.fails_with($q$SELECT tests.sim_save('{"candidate":[{"quantity":1}]}'::jsonb, '{}'::jsonb)$q$, 'OPR02') THEN RAISE EXCEPTION 'R3: 候補の品目が無い'; END IF;
    IF NOT pg_temp.fails_with(format('SELECT tests.sim_save(%L::jsonb, %L::jsonb)', jsonb_build_object('candidate', jsonb_build_array(jsonb_build_object('item_id', v_item, 'quantity', 0))), '{}'), 'OPR02') THEN RAISE EXCEPTION 'R3: 候補の数量 0'; END IF;

    -- R4
    IF NOT pg_temp.fails_with(format('UPDATE tests.sim_run SET horizon_days = 0 WHERE sim_run_id = %L', v_run.sim_run_id), '23514') THEN RAISE EXCEPTION 'R4: 期間 0 が通った'; END IF;
    IF NOT pg_temp.fails_with(format('UPDATE tests.sim_candidate SET quantity = 0 WHERE sim_run_id = (SELECT sim_run_id FROM tests.sim_candidate LIMIT 1)'), '23514') THEN RAISE EXCEPTION 'R4: 数量 0 が通った'; END IF;

    -- R5: sim_* の外へ向く外部キーが無い
    SELECT COUNT(*) INTO v_fk FROM pg_constraint AS c
    WHERE c.contype = 'f' AND c.conrelid::regclass::text IN ('tests.sim_run', 'tests.sim_candidate', 'tests.sim_mrp_result')
      AND c.confrelid::regclass::text NOT IN ('tests.sim_run');
    IF v_fk <> 0 THEN RAISE EXCEPTION 'R5: sim_* が運用の表への外部キーを持つ(% 件)', v_fk; END IF;

    -- R6: 候補が不正なら、実行も残らない
    SELECT COUNT(*) INTO v_before FROM tests.sim_run;
    BEGIN
        PERFORM tests.sim_save(jsonb_build_object('candidate', jsonb_build_array(jsonb_build_object('item_id', v_item, 'quantity', 1), jsonb_build_object('quantity', 1))), '{}'::jsonb);
    EXCEPTION WHEN OTHERS THEN NULL;
    END;
    IF (SELECT COUNT(*) FROM tests.sim_run) <> v_before THEN RAISE EXCEPTION 'R6: 失敗したのに実行が残った'; END IF;
END $$;

-- R7
DO $$
DECLARE v_staff uuid; v_run tests.sim_run;
BEGIN
    SELECT s.info_staff_id INTO v_staff FROM tests.info_staff AS s WHERE upper(s.code) = 'ADMIN' AND s.remove IS FALSE LIMIT 1;
    PERFORM set_config('jwt.claims.staff_id', v_staff::text, true);
END $$;
SET LOCAL ROLE pms_user;
DO $$
DECLARE v_run tests.sim_run;
BEGIN
    v_run := tests.sim_save('{}'::jsonb, '{}'::jsonb);
    IF NOT EXISTS (SELECT 1 FROM tests.sim_run WHERE sim_run_id = v_run.sim_run_id) THEN RAISE EXCEPTION 'R7: 読めない'; END IF;
END $$;
RESET ROLE;

ROLLBACK;
\echo 20261216_0003_sim_save_test: OK

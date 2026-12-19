-- 20261216_0004 MRP の事前検証 sim_mrp_preview の SQL テスト(M1〜M8。巻き戻しの確認)
-- 決定: issue/202612.md#20261215_0001 の B.2 の実装前の確認(巻き戻した後に何も残らないこと)。
-- 実行: 06 → 07_dummy → 09 で作った DB に対して。1 つのトランザクションで行い、最後に ROLLBACK する(DB は変わらない)。
--   psql -v ON_ERROR_STOP=1 -d postgres -f 20261216_0004_sim_mrp_preview_test.sql
-- M1 結果: run・suggestion・pegging・load が jsonb で返り、rolled_back = true
-- M2 巻き戻し: スキーマ全部の表の件数が、実行の前後で同じ(MRP の実行・提案・ペギング・負荷・通知・採番を含む)
-- M3 採番: 採番の表(shared_symbol_counter)の中身と、シーケンスの値が変わらない(欠番が出ない)
-- M4 未確定の実行: 既にある未確定の MRP の実行が、事前検証で失効にならない(mrp_run が行う失効も巻き戻る)
-- M5 排他: 事前検証のあと、この接続が持つ排他ロック(アドバイザリロック)が残らない(mrp_run の排他は副トランザクションの巻き戻しで外れる)
-- M6 同じ結果: 事前検証の結果の提案の件数が、同じ条件の実際の mrp_run と同じ
-- M7 エラー: OPR00 担当者が無い / OPR02 対象が空の配列
-- (排他を別の接続が持っているときに OPR03 で返ることは、2 つの接続が要るため、この試験では確かめない。手動の確認は issue/202612.md#20261215_0001 の追補 5)
-- M8 一般ユーザー(pms_user)が実行できる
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

-- スキーマ全部の表の件数
CREATE OR REPLACE FUNCTION pg_temp.table_counts() RETURNS jsonb AS $$
DECLARE t text; n bigint; r jsonb := '{}'::jsonb;
BEGIN
    FOR t IN SELECT tablename FROM pg_tables WHERE schemaname = 'tests' ORDER BY 1 LOOP
        EXECUTE format('SELECT count(*) FROM tests.%I', t) INTO n;
        r := r || jsonb_build_object(t, n);
    END LOOP;
    RETURN r;
END;
$$ LANGUAGE plpgsql;

CREATE TEMP TABLE m_state (k text PRIMARY KEY, v jsonb);

DO $$
DECLARE
    v_staff uuid; v_ids uuid[]; v_before jsonb; v_after jsonb; v_res jsonb; v_run tests.trans_mrp_run; v_pending uuid;
    v_counter_before text; v_counter_after text; v_seq_before text; v_seq_after text; v_n integer; v_real integer; v_k text;
BEGIN
    SELECT s.info_staff_id INTO v_staff FROM tests.info_staff AS s WHERE upper(s.code) = 'ADMIN' AND s.remove IS FALSE LIMIT 1;
    IF v_staff IS NULL THEN RAISE EXCEPTION '前提のダミー(担当者 ADMIN)が無い'; END IF;
    PERFORM set_config('jwt.claims.staff_id', v_staff::text, true);
    SELECT array_agg(trans_order_detail_id) INTO v_ids FROM tests.v_sim_open_order WHERE open_quantity > 0;
    IF v_ids IS NULL THEN RAISE EXCEPTION '前提のダミーに未出荷の受注明細が無い'; END IF;

    -- M5(先に確かめる。この後の mrp_run の排他ロックは、この接続のトランザクションが終わるまで残るため)
    PERFORM tests.sim_mrp_preview(v_ids, v_staff);
    SELECT COUNT(*) INTO v_n FROM pg_locks WHERE locktype = 'advisory' AND pid = pg_backend_pid();
    IF v_n <> 0 THEN RAISE EXCEPTION 'M5: 排他ロックが % 件残っている', v_n; END IF;

    -- 既にある未確定の実行(M4 用)
    v_run := tests.mrp_run(2::smallint, v_staff, v_ids);
    v_pending := v_run.trans_mrp_run_id;
    IF (SELECT status FROM tests.trans_mrp_run WHERE trans_mrp_run_id = v_pending) <> 0 THEN RAISE NOTICE 'M4: 前提の実行が status 0 ではない(%)', (SELECT status FROM tests.trans_mrp_run WHERE trans_mrp_run_id = v_pending); END IF;

    v_before := pg_temp.table_counts();
    SELECT md5(COALESCE(string_agg(c::text, '|' ORDER BY c::text), '')) INTO v_counter_before FROM tests.shared_symbol_counter AS c;
    SELECT md5(COALESCE(string_agg(schemaname || '.' || sequencename || '=' || COALESCE(last_value::text, 'null'), '|' ORDER BY sequencename), ''))
      INTO v_seq_before FROM pg_sequences WHERE schemaname = 'tests';

    -- M1
    v_res := tests.sim_mrp_preview(v_ids, v_staff);
    FOREACH v_k IN ARRAY ARRAY['suggestion', 'pegging', 'load'] LOOP
        IF jsonb_typeof(v_res -> v_k) <> 'array' THEN RAISE EXCEPTION 'M1: % が配列ではない', v_k; END IF;
    END LOOP;
    IF (v_res ->> 'rolled_back')::boolean IS NOT TRUE OR v_res -> 'run' ->> 'trans_mrp_run_id' IS NULL THEN RAISE EXCEPTION 'M1: run・rolled_back が無い'; END IF;
    IF jsonb_array_length(v_res -> 'suggestion') = 0 THEN RAISE EXCEPTION 'M1: 提案が 0 件(前提のダミーでは MRP の提案が出るはず)'; END IF;
    INSERT INTO m_state VALUES ('res', v_res);

    -- M2
    v_after := pg_temp.table_counts();
    IF v_before <> v_after THEN
        SELECT string_agg(k || ' ' || (v_before ->> k) || '→' || (v_after ->> k), ', ') INTO v_k
        FROM jsonb_object_keys(v_after) AS k WHERE v_before ->> k IS DISTINCT FROM v_after ->> k;
        RAISE EXCEPTION 'M2: 巻き戻したのに件数が変わった: %', v_k;
    END IF;
    -- M3
    SELECT md5(COALESCE(string_agg(c::text, '|' ORDER BY c::text), '')) INTO v_counter_after FROM tests.shared_symbol_counter AS c;
    SELECT md5(COALESCE(string_agg(schemaname || '.' || sequencename || '=' || COALESCE(last_value::text, 'null'), '|' ORDER BY sequencename), ''))
      INTO v_seq_after FROM pg_sequences WHERE schemaname = 'tests';
    IF v_counter_before <> v_counter_after THEN RAISE EXCEPTION 'M3: 採番の表が変わった(欠番)'; END IF;
    IF v_seq_before <> v_seq_after THEN RAISE EXCEPTION 'M3: シーケンスの値が変わった'; END IF;
    -- M4
    IF (SELECT status FROM tests.trans_mrp_run WHERE trans_mrp_run_id = v_pending) IS DISTINCT FROM v_run.status THEN
        RAISE EXCEPTION 'M4: 既にある未確定の実行の状態が変わった';
    END IF;

    -- M6: 実際の mrp_run(同じ条件)と、提案の件数が同じ
    v_run := tests.mrp_run(2::smallint, v_staff, v_ids);
    SELECT COUNT(*) INTO v_real FROM tests.trans_mrp_suggestion WHERE trans_mrp_run_id = v_run.trans_mrp_run_id;
    IF v_real <> jsonb_array_length(v_res -> 'suggestion') THEN
        RAISE EXCEPTION 'M6: 事前検証の提案 % 件 ≠ 実際の mrp_run の提案 % 件', jsonb_array_length(v_res -> 'suggestion'), v_real;
    END IF;

    -- M7
    IF NOT pg_temp.fails_with(format('SELECT tests.sim_mrp_preview(NULL, %L)', gen_random_uuid()), 'OPR00') THEN RAISE EXCEPTION 'M7: 担当者が無いのは OPR00'; END IF;
    IF NOT pg_temp.fails_with($q$SELECT tests.sim_mrp_preview('{}'::uuid[])$q$, 'OPR02') THEN RAISE EXCEPTION 'M7: 空の配列は OPR02'; END IF;
    IF NOT pg_temp.fails_with($q$SELECT tests.sim_mrp_preview(NULL, NULL, false, 0)$q$, 'OPR02') THEN RAISE EXCEPTION 'M7: 待ち時間 0 は OPR02'; END IF;
    IF current_setting('lock_timeout') <> '0' THEN RAISE EXCEPTION 'M7: lock_timeout が元に戻らない(%)', current_setting('lock_timeout'); END IF;
END $$;

-- M8(同じ接続で先に作られた MRP の一時表は、別のユーザーに切り替える前に消す。実際の接続は 1 人のユーザーのため起きない)
DROP TABLE IF EXISTS _mrp_item, _mrp_scope, _mrp_dem, _mrp_sup, _mrp_resv, _mrp_claim, _mrp_peg, _mrp_day;
SET LOCAL ROLE pms_user;
DO $$
BEGIN
    IF jsonb_typeof(tests.sim_mrp_preview((SELECT array_agg(trans_order_detail_id) FROM tests.v_sim_open_order WHERE open_quantity > 0)) -> 'suggestion') <> 'array' THEN
        RAISE EXCEPTION 'M8: 一般ユーザーで実行できない';
    END IF;
END $$;
RESET ROLE;

ROLLBACK;
\echo 20261216_0004_sim_mrp_preview_test: OK

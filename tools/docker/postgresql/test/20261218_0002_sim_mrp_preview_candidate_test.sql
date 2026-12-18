-- 20261218_0002 MRP の事前検証 sim_mrp_preview の第 2 段階(登録前の候補)の SQL テスト(P1〜P7)
-- 実行: 06 → 07_dummy → 09 で作った DB に対して。1 つのトランザクションで行い、最後に ROLLBACK する。
--   psql -v ON_ERROR_STOP=1 -d postgres -f 20261218_0002_sim_mrp_preview_candidate_test.sql
-- P1 候補を含む事前検証: candidate_detail が候補の数だけ返り、提案が候補の受注明細に対して出る。スキーマ全部の表の件数・採番が、実行の前後で同じ
-- P2 承認・通知の巻き戻し: 受注の承認パターンがあるとき、受注の登録は承認(承認前・通知)を作る(前提の確認)が、事前検証のあとは残らない(全表の件数)
-- P3 候補の影響: 候補を足すと、足さないときより提案が増える(同じ対象の受注明細の再 MRP と比べる)
-- P4 エラー: 空の配列・必須の欠け・数量 0 は OPR02、顧客が無いのは OPR00、品目が無いのは OPR01。失敗しても受注が増えない
-- P5 候補なし: candidate_detail は空の配列(これまでの動き)
-- P6 対象が NULL(全受注)と候補: 全受注の MRP に候補が含まれる
-- P7 一般ユーザー(pms_user)が、候補つきで実行できる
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

CREATE OR REPLACE FUNCTION pg_temp.nm2(p_ja varchar) RETURNS uuid AS $$
DECLARE d uuid; a uuid;
BEGIN
    INSERT INTO tests.shared_dictionary (remarks) VALUES (NULL) RETURNING shared_dictionary_id INTO d;
    INSERT INTO tests.shared_dictionary_value (shared_dictionary_id, shared_language_code_id, dictionary_value)
    SELECT d, l.shared_language_code_id, p_ja FROM tests.shared_language_code AS l WHERE l.code = 'ja' AND l.remove IS FALSE;
    INSERT INTO tests.shared_appellations (shared_dictionary_name_id) VALUES (d) RETURNING shared_appellations_id INTO a;
    RETURN a;
END $$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION pg_temp.state_hash() RETURNS text AS $$
    SELECT md5(COALESCE((SELECT string_agg(c::text, '|' ORDER BY c::text) FROM tests.shared_symbol_counter AS c), '')
        || COALESCE((SELECT string_agg(schemaname || '.' || sequencename || '=' || COALESCE(last_value::text, 'null'), '|' ORDER BY sequencename)
                     FROM pg_sequences WHERE schemaname = 'tests'), ''));
$$ LANGUAGE sql;

DO $$
DECLARE
    v_staff uuid; v_ids uuid[]; v_stake uuid; v_item uuid; v_item2 uuid; v_cands jsonb; v_res jsonb; v_res0 jsonb;
    v_before jsonb; v_after jsonb; v_h_before text; v_h_after text; v_k text; v_n integer; v_n0 integer; v_pos uuid; v_ap uuid; v_pat uuid;
    v_ann0 bigint; v_ann1 bigint; v_cd uuid[]; v_ord uuid;
BEGIN
    SELECT s.info_staff_id INTO v_staff FROM tests.info_staff AS s WHERE upper(s.code) = 'ADMIN' AND s.remove IS FALSE LIMIT 1;
    IF v_staff IS NULL THEN RAISE EXCEPTION '前提のダミー(担当者 ADMIN)が無い'; END IF;
    PERFORM set_config('jwt.claims.staff_id', v_staff::text, true);
    SELECT array_agg(trans_order_detail_id) INTO v_ids FROM tests.v_sim_open_order WHERE open_quantity > 0;
    SELECT i.item_id INTO v_item FROM tests.v_sim_item_route AS i GROUP BY i.item_id ORDER BY i.item_id LIMIT 1;
    SELECT i.item_id INTO v_item2 FROM tests.v_sim_item_route AS i WHERE i.item_id <> v_item GROUP BY i.item_id ORDER BY i.item_id LIMIT 1;
    SELECT o.stakeholder_id INTO v_stake FROM tests.trans_order AS o WHERE o.remove IS FALSE AND o.stakeholder_id IS NOT NULL LIMIT 1;
    IF v_ids IS NULL OR v_item IS NULL OR v_item2 IS NULL OR v_stake IS NULL THEN RAISE EXCEPTION '前提のダミーが足りない'; END IF;
    v_cands := jsonb_build_array(
        jsonb_build_object('stakeholder_id', v_stake, 'item_id', v_item, 'quantity', 40, 'deadline', '2027-02-01 00:00', 'unit_price', 1000),
        jsonb_build_object('stakeholder_id', v_stake, 'item_id', v_item2, 'quantity', 25, 'deadline', '2027-02-15 00:00'));

    -- ---- P1 ----
    v_before := pg_temp.table_counts(); v_h_before := pg_temp.state_hash();
    v_res := tests.sim_mrp_preview(v_ids, v_staff, FALSE, 10, v_cands);
    v_after := pg_temp.table_counts(); v_h_after := pg_temp.state_hash();
    IF jsonb_array_length(v_res -> 'candidate_detail') <> 2 THEN RAISE EXCEPTION 'P1: candidate_detail が 2 件ではない (%)', v_res -> 'candidate_detail'; END IF;
    IF (v_res ->> 'rolled_back')::boolean IS NOT TRUE THEN RAISE EXCEPTION 'P1: rolled_back が無い'; END IF;
    SELECT array_agg(x::uuid) INTO v_cd FROM jsonb_array_elements_text(v_res -> 'candidate_detail') AS x;
    IF NOT EXISTS (SELECT 1 FROM jsonb_array_elements(v_res -> 'suggestion') AS s WHERE (s ->> 'trans_order_detail_id')::uuid = v_cd[1]) THEN
        RAISE EXCEPTION 'P1: 候補 1 の受注明細に対する提案が無い';
    END IF;
    IF v_before <> v_after THEN
        SELECT string_agg(k || ' ' || (v_before ->> k) || '→' || (v_after ->> k), ', ') INTO v_k
        FROM jsonb_object_keys(v_after) AS k WHERE v_before ->> k IS DISTINCT FROM v_after ->> k;
        RAISE EXCEPTION 'P1: 巻き戻したのに件数が変わった: %', v_k;
    END IF;
    IF v_h_before <> v_h_after THEN RAISE EXCEPTION 'P1: 採番(表・シーケンス)が変わった(欠番)'; END IF;
    IF EXISTS (SELECT 1 FROM tests.trans_order_detail WHERE trans_order_detail_id = ANY (v_cd)) THEN RAISE EXCEPTION 'P1: 仮の受注明細が残っている'; END IF;
    RAISE NOTICE 'P1 OK: 候補つき・巻き戻し・採番';

    -- ---- P3 ----
    v_res0 := tests.sim_mrp_preview(v_ids, v_staff);
    IF jsonb_array_length(v_res -> 'suggestion') <= jsonb_array_length(v_res0 -> 'suggestion') THEN
        RAISE EXCEPTION 'P3: 候補を足しても提案が増えない (% ≦ %)', jsonb_array_length(v_res -> 'suggestion'), jsonb_array_length(v_res0 -> 'suggestion');
    END IF;
    -- ---- P5 ----
    IF v_res0 -> 'candidate_detail' <> '[]'::jsonb THEN RAISE EXCEPTION 'P5: 候補なしは空の配列のはず (%)', v_res0 -> 'candidate_detail'; END IF;
    RAISE NOTICE 'P3・P5 OK: 候補の影響 % → % 件', jsonb_array_length(v_res0 -> 'suggestion'), jsonb_array_length(v_res -> 'suggestion');

    -- ---- P6 ----
    v_res := tests.sim_mrp_preview(NULL, v_staff, FALSE, 10, v_cands);
    SELECT array_agg(x::uuid) INTO v_cd FROM jsonb_array_elements_text(v_res -> 'candidate_detail') AS x;
    IF NOT EXISTS (SELECT 1 FROM jsonb_array_elements(v_res -> 'suggestion') AS s WHERE (s ->> 'trans_order_detail_id')::uuid = v_cd[2]) THEN
        RAISE EXCEPTION 'P6: 全受注の MRP に候補 2 が含まれない';
    END IF;
    RAISE NOTICE 'P6 OK: 全受注の MRP';

    -- ---- P2 ----
    SELECT ia.info_position_id INTO v_pos FROM tests.info_assign AS ia WHERE ia.remove IS FALSE AND ia.enable IS TRUE LIMIT 1;
    IF v_pos IS NULL THEN RAISE NOTICE 'P2 を省く: 役職の割り当てが無い';
    ELSE
        INSERT INTO tests.mstr_approval (info_position_id, priority, names) VALUES (v_pos, 1, pg_temp.nm2('P 段1')) RETURNING mstr_approval_id INTO v_ap;
        INSERT INTO tests.mstr_approval_pattern (names) VALUES (pg_temp.nm2('P 1段')) RETURNING mstr_approval_pattern_id INTO v_pat;
        INSERT INTO tests.mstr_approval_pattern_detail (mstr_approval_id, mstr_approval_pattern_id) VALUES (v_ap, v_pat);
        UPDATE tests.info_app SET order_approval_pattern_id = v_pat, update_user_id = v_staff WHERE remove IS FALSE;
        -- 前提: 受注の登録は承認(通知)を作る(作った分は、この副ブロックの例外で巻き戻す)
        BEGIN
            SELECT count(*) INTO v_ann0 FROM tests.trans_announcement;
            INSERT INTO tests.trans_order (order_number, stakeholder_history_id, stakeholder_id, update_user_id)
            VALUES ('P2-PREMISE', tests.mrp_hist_stakeholder(v_stake), v_stake, v_staff) RETURNING trans_order_id INTO v_ord;
            SELECT count(*) INTO v_ann1 FROM tests.trans_announcement;
            IF (SELECT trans_approval_pattern_id FROM tests.trans_order WHERE trans_order_id = v_ord) IS NULL OR v_ann1 <= v_ann0 THEN
                RAISE EXCEPTION 'P2: 前提が成り立たない(受注の登録が承認・通知を作らない)';
            END IF;
            RAISE EXCEPTION 'P2: premise rollback' USING ERRCODE = 'SIM02';
        EXCEPTION WHEN SQLSTATE 'SIM02' THEN NULL;
        END;
        v_before := pg_temp.table_counts(); v_h_before := pg_temp.state_hash();
        v_res := tests.sim_mrp_preview(v_ids, v_staff, FALSE, 10, v_cands);
        v_after := pg_temp.table_counts(); v_h_after := pg_temp.state_hash();
        IF v_before <> v_after THEN
            SELECT string_agg(k || ' ' || (v_before ->> k) || '→' || (v_after ->> k), ', ') INTO v_k
            FROM jsonb_object_keys(v_after) AS k WHERE v_before ->> k IS DISTINCT FROM v_after ->> k;
            RAISE EXCEPTION 'P2: 承認つきの候補で、件数が変わった: %', v_k;
        END IF;
        IF v_h_before <> v_h_after THEN RAISE EXCEPTION 'P2: 承認つきの候補で、採番が変わった'; END IF;
        UPDATE tests.info_app SET order_approval_pattern_id = NULL, update_user_id = v_staff WHERE remove IS FALSE;
        RAISE NOTICE 'P2 OK: 承認・通知が巻き戻る';
    END IF;

    -- ---- P4 ----
    SELECT count(*) INTO v_n0 FROM tests.trans_order;
    IF NOT pg_temp.fails_with(format('SELECT tests.sim_mrp_preview(NULL, NULL, false, 10, %L::jsonb)', '[]'), 'OPR02') THEN RAISE EXCEPTION 'P4: 空の配列は OPR02'; END IF;
    IF NOT pg_temp.fails_with(format('SELECT tests.sim_mrp_preview(NULL, NULL, false, 10, %L::jsonb)', '{}'), 'OPR02') THEN RAISE EXCEPTION 'P4: 配列でないのは OPR02'; END IF;
    IF NOT pg_temp.fails_with(format('SELECT tests.sim_mrp_preview(NULL, NULL, false, 10, %L::jsonb)',
        jsonb_build_array(jsonb_build_object('stakeholder_id', v_stake, 'item_id', v_item, 'quantity', 0, 'deadline', '2027-02-01'))::text), 'OPR02') THEN RAISE EXCEPTION 'P4: 数量 0 は OPR02'; END IF;
    IF NOT pg_temp.fails_with(format('SELECT tests.sim_mrp_preview(NULL, NULL, false, 10, %L::jsonb)',
        jsonb_build_array(jsonb_build_object('stakeholder_id', v_stake, 'item_id', v_item, 'quantity', 1))::text), 'OPR02') THEN RAISE EXCEPTION 'P4: 期限なしは OPR02'; END IF;
    IF NOT pg_temp.fails_with(format('SELECT tests.sim_mrp_preview(NULL, NULL, false, 10, %L::jsonb)',
        jsonb_build_array(jsonb_build_object('stakeholder_id', gen_random_uuid(), 'item_id', v_item, 'quantity', 1, 'deadline', '2027-02-01'))::text), 'OPR00') THEN RAISE EXCEPTION 'P4: 顧客なしは OPR00'; END IF;
    IF NOT pg_temp.fails_with(format('SELECT tests.sim_mrp_preview(NULL, NULL, false, 10, %L::jsonb)',
        jsonb_build_array(jsonb_build_object('stakeholder_id', v_stake, 'item_id', gen_random_uuid(), 'quantity', 1, 'deadline', '2027-02-01'))::text), 'OPR01') THEN RAISE EXCEPTION 'P4: 品目なしは OPR01'; END IF;
    SELECT count(*) INTO v_n FROM tests.trans_order;
    IF v_n <> v_n0 THEN RAISE EXCEPTION 'P4: 失敗したのに受注が増えた'; END IF;
    RAISE NOTICE 'P4 OK: エラー';
END $$;

-- ---- P7 ----
DO $$
DECLARE
    v_staff uuid; v_stake uuid; v_item uuid; v_res jsonb;
BEGIN
    IF (SELECT count(*) FROM pg_roles WHERE rolname = 'pms_user') <> 1 THEN RAISE NOTICE 'P7 を省く: ロール pms_user が無い'; RETURN; END IF;
    SELECT s.info_staff_id INTO v_staff FROM tests.info_staff AS s WHERE upper(s.code) = 'ADMIN' AND s.remove IS FALSE LIMIT 1;
    SELECT i.item_id INTO v_item FROM tests.v_sim_item_route AS i GROUP BY i.item_id ORDER BY i.item_id LIMIT 1;
    SELECT o.stakeholder_id INTO v_stake FROM tests.trans_order AS o WHERE o.remove IS FALSE AND o.stakeholder_id IS NOT NULL LIMIT 1;
    PERFORM set_config('jwt.claims.staff_id', v_staff::text, true);
    DROP TABLE IF EXISTS _mrp_item, _mrp_scope, _mrp_dem, _mrp_sup, _mrp_resv, _mrp_claim, _mrp_peg, _mrp_day;
    BEGIN
        CREATE ROLE tmp_p_user NOLOGIN IN ROLE pms_user;
    EXCEPTION WHEN insufficient_privilege THEN RAISE NOTICE 'P7 を省く: ロールを作る権限が無い'; RETURN;
    END;
    SET LOCAL ROLE tmp_p_user;
    v_res := tests.sim_mrp_preview(NULL, v_staff, FALSE, 10,
        jsonb_build_array(jsonb_build_object('stakeholder_id', v_stake, 'item_id', v_item, 'quantity', 5, 'deadline', '2027-03-01')));
    RESET ROLE;
    IF jsonb_array_length(v_res -> 'candidate_detail') <> 1 THEN RAISE EXCEPTION 'P7: 一般ユーザーで候補つきが実行できない'; END IF;
    RAISE NOTICE 'P7 OK: 一般ユーザー';
END $$;

ROLLBACK;

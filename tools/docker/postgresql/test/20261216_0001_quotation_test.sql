-- 20261216_0001 見積(trans_quotation・trans_quotation_detail・quotation_register)と、見積の承認の SQL テスト(Q1〜Q7)
-- 決定: issue/20261215_0001.md の追補 D(見積に承認を求める)・B(切り離し)
-- 実行: 06 → 07_dummy → 09 で作った DB に対して。1 つのトランザクションで行い、最後に ROLLBACK する(DB は変わらない)。
--   psql -v ON_ERROR_STOP=1 -d postgres -f 20261216_0001_quotation_test.sql
-- 06 に取り込む前は、同じフォルダの 20261216_0001_quotation_ddl.sql を先に流す(この下の \ir)。取り込んだあとは \ir の行を消す。
-- Q1 登録: 明細・シンボル・顧客と品目の履歴 ID・承認パターンが無いときは承認不要(trans_approval_pattern_id = NULL)
-- Q2 info_app の見積の承認パターンがあると、登録が申請になる(承認実行パターン・承認前・通知。v_approval_pending に is_quotation で出る)
-- Q3 info_app の履歴: 見積の承認パターンの変更が、履歴(revision)に残る
-- Q4 エラー: OPR00 顧客・担当者が無い / OPR02 明細が空・数量が 0 / OPR01 改訂元・品目が無い
-- Q5 CHECK: 受注になったと失注は同時に true にできない・受注になったのに受注 ID が無いのは不可。原価が求められないときは cost_base は NULL
-- Q6 改訂(p_parent_id)・提出(p_submit)
-- Q7 v_approval_pending: 全部の行で対象の区分がちょうど 1 つ true
\getenv db_test_svr DB_TEST_SVR
\connect :"db_test_svr"
SET search_path TO tests, public;

BEGIN;

\ir 20261216_0001_quotation_ddl.sql

CREATE OR REPLACE FUNCTION pg_temp.nm2(p_ja varchar, p_en varchar DEFAULT NULL) RETURNS uuid AS $$
DECLARE d uuid; a uuid;
BEGIN
    INSERT INTO tests.shared_dictionary (remarks) VALUES (NULL) RETURNING shared_dictionary_id INTO d;
    INSERT INTO tests.shared_dictionary_value (shared_dictionary_id, shared_language_code_id, dictionary_value)
    SELECT d, l.shared_language_code_id, v.val
    FROM (VALUES ('ja', p_ja), ('en', p_en)) AS v(code, val)
    INNER JOIN tests.shared_language_code AS l ON l.code = v.code AND l.remove IS FALSE
    WHERE v.val IS NOT NULL;
    INSERT INTO tests.shared_appellations (shared_dictionary_name_id) VALUES (d) RETURNING shared_appellations_id INTO a;
    RETURN a;
END $$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION pg_temp.fails_with(p_sql text, p_code text) RETURNS boolean AS $$
BEGIN
    EXECUTE p_sql;
    RETURN false;
EXCEPTION WHEN OTHERS THEN
    RETURN SQLSTATE = p_code;
END $$ LANGUAGE plpgsql;

DO $$
DECLARE
    v_staff uuid; v_stake uuid; v_item uuid; v_item2 uuid;
    v_pos uuid; v_ap uuid; v_pat uuid; v_app uuid;
    v_q tests.trans_quotation; v_q2 tests.trans_quotation; v_q3 tests.trans_quotation;
    v_n integer; v_row record; v_rev1 integer; v_rev2 integer;
BEGIN
    -- ---- 準備 ----
    SELECT s.info_staff_id INTO v_staff FROM tests.info_staff AS s WHERE upper(s.code) = 'ADMIN' AND s.remove IS FALSE LIMIT 1;
    SELECT m.mstr_stakeholder_id INTO v_stake FROM tests.mstr_stakeholder AS m WHERE m.remove IS FALSE ORDER BY m.update_at LIMIT 1;
    SELECT i.mstr_item_id INTO v_item FROM tests.mstr_item AS i WHERE i.remove IS FALSE ORDER BY i.update_at LIMIT 1;
    SELECT i.mstr_item_id INTO v_item2 FROM tests.mstr_item AS i WHERE i.remove IS FALSE AND i.mstr_item_id <> v_item ORDER BY i.update_at LIMIT 1;
    IF v_staff IS NULL OR v_stake IS NULL OR v_item IS NULL THEN
        RAISE EXCEPTION '準備: 07_dummy の担当者 ADMIN・利害関係者・品目が見つかりません';
    END IF;
    v_item2 := COALESCE(v_item2, v_item);
    PERFORM set_config('jwt.claims.staff_id', v_staff::text, true);

    -- ---- Q1 ----
    v_q := tests.quotation_register(v_stake, jsonb_build_array(
        jsonb_build_object('item_id', v_item, 'quantity', 100, 'unit_price', 1200, 'cost_base', 800, 'express', true,
            'desired_due', '2027-02-01 00:00', 'answer_due', '2027-02-10 00:00', 'due_p50', '2027-02-05 00:00', 'due_p90', '2027-02-10 00:00',
            'on_time_probability', 0.8123),
        jsonb_build_object('item_id', v_item2, 'quantity', 5)), DATE '2027-01-31');
    IF COALESCE(v_q.symbol, '') = '' THEN RAISE EXCEPTION 'Q1: 見積番号(symbol)が付かない'; END IF;
    IF v_q.trans_approval_pattern_id IS NOT NULL THEN RAISE EXCEPTION 'Q1: 承認パターンが無いのに承認が始まった'; END IF;
    IF v_q.stakeholder_history_id IS NULL OR v_q.staff_id <> v_staff THEN RAISE EXCEPTION 'Q1: 顧客の履歴 ID・担当者が入らない'; END IF;
    SELECT count(*) INTO v_n FROM tests.trans_quotation_detail AS d WHERE d.trans_quotation_id = v_q.trans_quotation_id;
    IF v_n <> 2 THEN RAISE EXCEPTION 'Q1: 明細は 2 件のはず (%)', v_n; END IF;
    SELECT d.* INTO v_row FROM tests.trans_quotation_detail AS d WHERE d.trans_quotation_id = v_q.trans_quotation_id AND d.cost_base IS NOT NULL;
    IF v_row.item_history_id IS NULL OR v_row.express IS NOT TRUE OR v_row.on_time_probability <> 0.8123 OR COALESCE(v_row.symbol, '') = '' THEN
        RAISE EXCEPTION 'Q1: 明細の値(品目の履歴・特急・確率・symbol)が合わない';
    END IF;
    RAISE NOTICE 'Q1 OK: 登録・承認不要';

    -- ---- Q2: 承認パターン(2 段)を info_app に設定 ----
    SELECT ia.info_position_id INTO v_pos FROM tests.info_assign AS ia WHERE ia.remove IS FALSE AND ia.enable IS TRUE LIMIT 1;
    INSERT INTO tests.mstr_approval (info_position_id, priority, names) VALUES (v_pos, 1, pg_temp.nm2('Q 段1', 'Q step1')) RETURNING mstr_approval_id INTO v_ap;
    INSERT INTO tests.mstr_approval_pattern (names) VALUES (pg_temp.nm2('Q 1段', 'Q one step')) RETURNING mstr_approval_pattern_id INTO v_pat;
    INSERT INTO tests.mstr_approval_pattern_detail (mstr_approval_id, mstr_approval_pattern_id) VALUES (v_ap, v_pat);
    SELECT max(revision) INTO v_rev1 FROM tests.history_info_app;
    UPDATE tests.info_app SET quotation_approval_pattern_id = v_pat, update_user_id = v_staff
        WHERE remove IS FALSE;
    -- Q3 履歴
    SELECT max(revision) INTO v_rev2 FROM tests.history_info_app;
    IF COALESCE(v_rev2, 0) <= COALESCE(v_rev1, 0) THEN RAISE EXCEPTION 'Q3: info_app の履歴(revision)が増えない'; END IF;
    IF NOT EXISTS (SELECT 1 FROM tests.history_info_app AS h WHERE h.quotation_approval_pattern_id = v_pat) THEN
        RAISE EXCEPTION 'Q3: 履歴に見積の承認パターンが入らない';
    END IF;
    RAISE NOTICE 'Q3 OK: info_app の履歴';
    v_q2 := tests.quotation_register(v_stake, jsonb_build_array(jsonb_build_object('item_id', v_item, 'quantity', 1)));
    IF v_q2.trans_approval_pattern_id IS NULL THEN RAISE EXCEPTION 'Q2: 登録が申請にならない(承認実行パターンが無い)'; END IF;
    SELECT count(*) INTO v_n FROM tests.trans_preapproval AS p WHERE p.trans_approval_pattern_id = v_q2.trans_approval_pattern_id;
    IF v_n <> 1 THEN RAISE EXCEPTION 'Q2: 承認前は 1 段のはず (%)', v_n; END IF;
    SELECT count(*) INTO v_n FROM tests.v_approval_pending AS p WHERE p.is_quotation AND p.trans_quotation_id = v_q2.trans_quotation_id AND p.target_symbol = v_q2.symbol;
    IF v_n <> 1 THEN RAISE EXCEPTION 'Q2: v_approval_pending に見積が出ない (%)', v_n; END IF;
    SELECT count(*) INTO v_n FROM tests.trans_announcement AS a
        INNER JOIN tests.trans_preapproval AS p ON p.trans_preapproval_id = a.trans_preapproval_id
        WHERE p.trans_approval_pattern_id = v_q2.trans_approval_pattern_id AND a.remove IS FALSE;
    IF v_n < 1 THEN RAISE EXCEPTION 'Q2: 承認する人への通知が作られない'; END IF;
    RAISE NOTICE 'Q2 OK: 登録が申請';

    -- ---- Q4 ----
    IF NOT pg_temp.fails_with(format('SELECT tests.quotation_register(%L, %L::jsonb)', gen_random_uuid(), '[{"item_id":"x","quantity":1}]'), 'OPR00') THEN
        RAISE EXCEPTION 'Q4: 顧客が無いのは OPR00 のはず';
    END IF;
    IF NOT pg_temp.fails_with(format('SELECT tests.quotation_register(%L, %L::jsonb, NULL, NULL, false, NULL, %L)', v_stake, '[{"item_id":"x","quantity":1}]', gen_random_uuid()), 'OPR00') THEN
        RAISE EXCEPTION 'Q4: 担当者が無いのは OPR00 のはず';
    END IF;
    IF NOT pg_temp.fails_with(format('SELECT tests.quotation_register(%L, %L::jsonb)', v_stake, '[]'), 'OPR02') THEN RAISE EXCEPTION 'Q4: 明細が空は OPR02 のはず'; END IF;
    IF NOT pg_temp.fails_with(format('SELECT tests.quotation_register(%L, %L::jsonb)', v_stake, jsonb_build_array(jsonb_build_object('item_id', v_item, 'quantity', 0))::text), 'OPR02') THEN
        RAISE EXCEPTION 'Q4: 数量 0 は OPR02 のはず';
    END IF;
    IF NOT pg_temp.fails_with(format('SELECT tests.quotation_register(%L, %L::jsonb, NULL, %L)', v_stake, jsonb_build_array(jsonb_build_object('item_id', v_item, 'quantity', 1))::text, gen_random_uuid()), 'OPR01') THEN
        RAISE EXCEPTION 'Q4: 改訂元が無いのは OPR01 のはず';
    END IF;
    IF NOT pg_temp.fails_with(format('SELECT tests.quotation_register(%L, %L::jsonb)', v_stake, jsonb_build_array(jsonb_build_object('item_id', gen_random_uuid(), 'quantity', 1))::text), 'OPR01') THEN
        RAISE EXCEPTION 'Q4: 品目が無いのは OPR01 のはず';
    END IF;
    RAISE NOTICE 'Q4 OK: エラー';

    -- ---- Q5 ----
    IF NOT pg_temp.fails_with(format('UPDATE tests.trans_quotation SET ordered = true, lost = true WHERE trans_quotation_id = %L', v_q.trans_quotation_id), '23514') THEN
        RAISE EXCEPTION 'Q5: ordered と lost の両方 true は CHECK で止まるはず';
    END IF;
    IF NOT pg_temp.fails_with(format('UPDATE tests.trans_quotation SET ordered = true WHERE trans_quotation_id = %L', v_q.trans_quotation_id), '23514') THEN
        RAISE EXCEPTION 'Q5: 受注 ID の無い ordered は CHECK で止まるはず';
    END IF;
    v_q3 := tests.quotation_register(v_stake, jsonb_build_array(jsonb_build_object('item_id', v_item, 'quantity', 2, 'cost_missing', true, 'cost_base', 999)), NULL, v_q.trans_quotation_id, true);
    IF EXISTS (SELECT 1 FROM tests.trans_quotation_detail AS d WHERE d.trans_quotation_id = v_q3.trans_quotation_id AND (d.cost_base IS NOT NULL OR NOT d.cost_missing)) THEN
        RAISE EXCEPTION 'Q5: 原価が求められない明細は cost_base が NULL のはず';
    END IF;
    RAISE NOTICE 'Q5 OK: CHECK・原価の空';

    -- ---- Q6 ----
    IF v_q3.parent_trans_quotation_id IS DISTINCT FROM v_q.trans_quotation_id OR v_q3.submitted_at IS NULL THEN
        RAISE EXCEPTION 'Q6: 改訂元・提出日時が入らない';
    END IF;
    RAISE NOTICE 'Q6 OK: 改訂・提出';

    -- ---- Q7 ----
    SELECT count(*) INTO v_n FROM tests.v_approval_pending AS p
        WHERE (p.is_document::int + p.is_complaint::int + p.is_disposal::int + p.is_recurrence_prevention::int + p.is_order::int
             + p.is_purchase::int + p.is_unrecognized::int + p.is_shipping_order::int + p.is_quotation::int) <> 1;
    IF v_n <> 0 THEN RAISE EXCEPTION 'Q7: 対象の区分がちょうど 1 つでない行がある (%)', v_n; END IF;
    RAISE NOTICE 'Q7 OK: 区分は 1 つ';
END $$;

-- Q8 一般ユーザー(pms_user)のロールで、登録でき、承認待ちのビューを読める(所有者・権限の確認。ロールが無い環境では省く)
DO $$
DECLARE
    v_staff uuid; v_stake uuid; v_item uuid; v_q tests.trans_quotation; v_n integer;
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'pms_user') THEN
        RAISE NOTICE 'Q8 省略: ロール pms_user が無い';
        RETURN;
    END IF;
    SELECT s.info_staff_id INTO v_staff FROM tests.info_staff AS s WHERE upper(s.code) = 'ADMIN' AND s.remove IS FALSE LIMIT 1;
    SELECT m.mstr_stakeholder_id INTO v_stake FROM tests.mstr_stakeholder AS m WHERE m.remove IS FALSE ORDER BY m.update_at LIMIT 1;
    SELECT i.mstr_item_id INTO v_item FROM tests.mstr_item AS i WHERE i.remove IS FALSE ORDER BY i.update_at LIMIT 1;
    PERFORM set_config('jwt.claims.staff_id', v_staff::text, true);
    SET LOCAL ROLE pms_user;
    v_q := tests.quotation_register(v_stake, jsonb_build_array(jsonb_build_object('item_id', v_item, 'quantity', 3)));
    SELECT count(*) INTO v_n FROM tests.v_approval_pending AS p WHERE p.is_quotation AND p.trans_quotation_id = v_q.trans_quotation_id;
    RESET ROLE;
    IF v_n < 1 THEN RAISE EXCEPTION 'Q8: 一般ユーザーで、承認待ちのビューに見積が出ない'; END IF;
    RAISE NOTICE 'Q8 OK: 一般ユーザーの権限';
END $$;

ROLLBACK;

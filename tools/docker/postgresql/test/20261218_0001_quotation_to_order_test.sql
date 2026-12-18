-- 20261218_0001 見積 → 受注 quotation_to_order の SQL テスト(C1〜C8)
-- 実行: 06 → 07_dummy → 09 で作った DB に対して(06 に取り込んだあとは DDL は不要)。1 つのトランザクションで行い、最後に ROLLBACK する。
--   psql -v ON_ERROR_STOP=1 -d postgres -f 20261218_0001_quotation_to_order_test.sql
-- C1 複数明細の見積が、1 受注・複数明細になる(顧客・品目の履歴・数量・単価・納期・受注番号の既定・見積の ordered と trans_order_id)
-- C2 すでに受注・失注の見積は OPR03
-- C3 引数の誤り: 見積が無い・削除済みは OPR01、単価の無い明細は OPR02、担当者が無いのは OPR00。失敗したときは受注が増えない(1 トランザクション)
-- C4 承認待ちの見積は OPR03。承認が済むと変換できる
-- C5 変換した受注明細が MRP の需要になる(mrp_run で提案が出る)
-- C6 一般ユーザー(pms_user のメンバー)が変換できる
-- C7 受注番号・得意先の注文番号・備考を指定できる
-- C8 一意制約 trans_order_detail_ix1 が無く、1 受注に複数明細を登録できる
\getenv db_test_svr DB_TEST_SVR
\connect :"db_test_svr"
SET search_path TO tests, public;

BEGIN;

CREATE OR REPLACE FUNCTION pg_temp.nm2(p_ja varchar) RETURNS uuid AS $$
DECLARE d uuid; a uuid;
BEGIN
    INSERT INTO tests.shared_dictionary (remarks) VALUES (NULL) RETURNING shared_dictionary_id INTO d;
    INSERT INTO tests.shared_dictionary_value (shared_dictionary_id, shared_language_code_id, dictionary_value)
    SELECT d, l.shared_language_code_id, p_ja FROM tests.shared_language_code AS l WHERE l.code = 'ja' AND l.remove IS FALSE;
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
    v_staff uuid; v_apstaff uuid; v_stake uuid; v_item uuid; v_item2 uuid; v_pos uuid; v_ap uuid; v_pat uuid; v_pre uuid;
    v_q tests.trans_quotation; v_q2 tests.trans_quotation; v_q3 tests.trans_quotation; v_o tests.trans_order; v_o2 tests.trans_order;
    v_n integer; v_n0 integer; v_row record; v_hist uuid; v_run tests.trans_mrp_run; v_ids uuid[];
BEGIN
    SELECT s.info_staff_id INTO v_staff FROM tests.info_staff AS s WHERE upper(s.code) = 'ADMIN' AND s.remove IS FALSE LIMIT 1;
    -- 製品の品目(MRP の需要になるもの = 品目の経路を持つ)
    SELECT i.item_id INTO v_item FROM tests.v_sim_item_route AS i GROUP BY i.item_id ORDER BY i.item_id LIMIT 1;
    SELECT i.item_id INTO v_item2 FROM tests.v_sim_item_route AS i WHERE i.item_id <> v_item GROUP BY i.item_id ORDER BY i.item_id LIMIT 1;
    SELECT o.stakeholder_id INTO v_stake FROM tests.trans_order AS o WHERE o.remove IS FALSE AND o.stakeholder_id IS NOT NULL LIMIT 1;
    IF v_staff IS NULL OR v_item IS NULL OR v_item2 IS NULL OR v_stake IS NULL THEN RAISE EXCEPTION '準備: 担当者 ADMIN・製品の品目 2 つ・顧客が見つかりません'; END IF;
    PERFORM set_config('jwt.claims.staff_id', v_staff::text, true);

    -- ---- C1 ----
    v_q := tests.quotation_register(v_stake, jsonb_build_array(
        jsonb_build_object('item_id', v_item, 'quantity', 10, 'unit_price', 1200, 'desired_due', '2027-03-01 00:00', 'answer_due', '2027-03-05 00:00'),
        jsonb_build_object('item_id', v_item2, 'quantity', 5, 'unit_price', 800, 'desired_due', '2027-03-10 00:00')));
    SELECT count(*) INTO v_n0 FROM tests.trans_order;
    v_o := tests.quotation_to_order(v_q.trans_quotation_id);
    SELECT count(*) INTO v_n FROM tests.trans_order;
    IF v_n <> v_n0 + 1 THEN RAISE EXCEPTION 'C1: 受注が 1 件増えるはず (% → %)', v_n0, v_n; END IF;
    IF v_o.order_number <> v_q.symbol OR v_o.stakeholder_id <> v_stake OR v_o.stakeholder_history_id <> v_q.stakeholder_history_id THEN
        RAISE EXCEPTION 'C1: 受注番号(既定は見積番号)・顧客が合わない';
    END IF;
    IF v_o.deadline <> TIMESTAMP '2027-03-10 00:00' THEN RAISE EXCEPTION 'C1: 受注の納期は明細の最も遅い日のはず (%)', v_o.deadline; END IF;
    SELECT count(*) INTO v_n FROM tests.trans_order_detail AS d WHERE d.trans_order_id = v_o.trans_order_id;
    IF v_n <> 2 THEN RAISE EXCEPTION 'C1: 受注明細は 2 件のはず (%)', v_n; END IF;
    SELECT * INTO v_row FROM tests.trans_order_detail AS d WHERE d.trans_order_id = v_o.trans_order_id AND d.item_id = v_item;
    SELECT h.history_id INTO v_hist FROM tests.history_mstr_item AS h WHERE h.history_id = v_row.item_history_id AND h.mstr_item_id = v_item;
    IF v_hist IS NULL OR v_row.quantity <> 10 OR v_row.unit_price <> 1200 OR v_row.deadline <> TIMESTAMP '2027-03-05 00:00' OR v_row.delivery_date <> TIMESTAMP '2027-03-05 00:00' THEN
        RAISE EXCEPTION 'C1: 明細の値が合わない(回答納期が納期になる) %', v_row;
    END IF;
    SELECT * INTO v_row FROM tests.trans_order_detail AS d WHERE d.trans_order_id = v_o.trans_order_id AND d.item_id = v_item2;
    IF v_row.deadline <> TIMESTAMP '2027-03-10 00:00' THEN RAISE EXCEPTION 'C1: 回答納期が無いときは希望の納期のはず (%)', v_row.deadline; END IF;
    SELECT * INTO v_q2 FROM tests.trans_quotation WHERE trans_quotation_id = v_q.trans_quotation_id;
    IF NOT v_q2.ordered OR v_q2.trans_order_id IS DISTINCT FROM v_o.trans_order_id THEN RAISE EXCEPTION 'C1: 見積に ordered・trans_order_id が付かない'; END IF;
    IF v_o.symbol IS NULL OR v_o.symbol = '' THEN RAISE EXCEPTION 'C1: 受注の symbol が採番されない'; END IF;
    RAISE NOTICE 'C1 OK: 1 受注・複数明細';

    -- ---- C2 ----
    IF NOT pg_temp.fails_with(format('SELECT tests.quotation_to_order(%L)', v_q.trans_quotation_id), 'OPR03') THEN RAISE EXCEPTION 'C2: すでに受注は OPR03 のはず'; END IF;
    v_q3 := tests.quotation_register(v_stake, jsonb_build_array(jsonb_build_object('item_id', v_item, 'quantity', 1, 'unit_price', 1)));
    UPDATE tests.trans_quotation SET lost = TRUE WHERE trans_quotation_id = v_q3.trans_quotation_id;
    IF NOT pg_temp.fails_with(format('SELECT tests.quotation_to_order(%L)', v_q3.trans_quotation_id), 'OPR03') THEN RAISE EXCEPTION 'C2: 失注は OPR03 のはず'; END IF;
    RAISE NOTICE 'C2 OK: 受注済み・失注';

    -- ---- C3 ----
    SELECT count(*) INTO v_n0 FROM tests.trans_order;
    IF NOT pg_temp.fails_with(format('SELECT tests.quotation_to_order(%L)', gen_random_uuid()), 'OPR01') THEN RAISE EXCEPTION 'C3: 見積が無いのは OPR01 のはず'; END IF;
    v_q3 := tests.quotation_register(v_stake, jsonb_build_array(
        jsonb_build_object('item_id', v_item, 'quantity', 1, 'unit_price', 1), jsonb_build_object('item_id', v_item2, 'quantity', 1)));
    IF NOT pg_temp.fails_with(format('SELECT tests.quotation_to_order(%L)', v_q3.trans_quotation_id), 'OPR02') THEN RAISE EXCEPTION 'C3: 単価の無い明細は OPR02 のはず'; END IF;
    IF NOT pg_temp.fails_with(format('SELECT tests.quotation_to_order(%L, NULL, NULL, NULL, %L)', v_q3.trans_quotation_id, gen_random_uuid()), 'OPR00') THEN RAISE EXCEPTION 'C3: 担当者が無いのは OPR00 のはず'; END IF;
    SELECT count(*) INTO v_n FROM tests.trans_order;
    IF v_n <> v_n0 THEN RAISE EXCEPTION 'C3: 失敗したのに受注が増えた (% → %)', v_n0, v_n; END IF;
    IF (SELECT ordered FROM tests.trans_quotation WHERE trans_quotation_id = v_q3.trans_quotation_id) THEN RAISE EXCEPTION 'C3: 失敗したのに見積が ordered'; END IF;
    UPDATE tests.trans_quotation SET remove = TRUE WHERE trans_quotation_id = v_q3.trans_quotation_id;
    IF NOT pg_temp.fails_with(format('SELECT tests.quotation_to_order(%L)', v_q3.trans_quotation_id), 'OPR01') THEN RAISE EXCEPTION 'C3: 削除済みは OPR01 のはず'; END IF;
    v_q3 := tests.quotation_register(v_stake, jsonb_build_array(jsonb_build_object('item_id', v_item, 'quantity', 1, 'unit_price', 1)));
    UPDATE tests.trans_quotation_detail SET remove = TRUE WHERE trans_quotation_id = v_q3.trans_quotation_id;
    IF NOT pg_temp.fails_with(format('SELECT tests.quotation_to_order(%L)', v_q3.trans_quotation_id), 'OPR01') THEN RAISE EXCEPTION 'C3: 明細が無いのは OPR01 のはず'; END IF;
    RAISE NOTICE 'C3 OK: エラーと 1 トランザクション';

    -- ---- C4(承認パターン 1 段) ----
    SELECT ia.info_position_id, ia.info_staff_id INTO v_pos, v_apstaff FROM tests.info_assign AS ia WHERE ia.remove IS FALSE AND ia.enable IS TRUE LIMIT 1;
    IF v_pos IS NULL THEN RAISE NOTICE 'C4 を省く: 役職の割り当てが無い';
    ELSE
        INSERT INTO tests.mstr_approval (info_position_id, priority, names) VALUES (v_pos, 1, pg_temp.nm2('C 段1')) RETURNING mstr_approval_id INTO v_ap;
        INSERT INTO tests.mstr_approval_pattern (names) VALUES (pg_temp.nm2('C 1段')) RETURNING mstr_approval_pattern_id INTO v_pat;
        INSERT INTO tests.mstr_approval_pattern_detail (mstr_approval_id, mstr_approval_pattern_id) VALUES (v_ap, v_pat);
        UPDATE tests.info_app SET quotation_approval_pattern_id = v_pat, update_user_id = v_staff WHERE remove IS FALSE;
        v_q3 := tests.quotation_register(v_stake, jsonb_build_array(jsonb_build_object('item_id', v_item, 'quantity', 3, 'unit_price', 500, 'answer_due', '2027-04-01 00:00')));
        IF v_q3.trans_approval_pattern_id IS NULL THEN RAISE EXCEPTION 'C4: 前提の承認が始まらない'; END IF;
        IF NOT pg_temp.fails_with(format('SELECT tests.quotation_to_order(%L)', v_q3.trans_quotation_id), 'OPR03') THEN RAISE EXCEPTION 'C4: 承認待ちは OPR03 のはず'; END IF;
        SELECT p.trans_preapproval_id INTO v_pre FROM tests.trans_preapproval AS p WHERE p.trans_approval_pattern_id = v_q3.trans_approval_pattern_id AND p.remove IS FALSE;
        -- 却下も変換できない
        PERFORM set_config('jwt.claims.staff_id', v_apstaff::text, true);
        PERFORM tests.document_approve(v_pre, FALSE, 'C 却下', v_apstaff);
        IF NOT pg_temp.fails_with(format('SELECT tests.quotation_to_order(%L)', v_q3.trans_quotation_id), 'OPR03') THEN RAISE EXCEPTION 'C4: 却下は OPR03 のはず'; END IF;
        -- 承認は別の見積で(同じトランザクションの判断は、更新日時が同じで前後が決まらないため)
        v_q3 := tests.quotation_register(v_stake, jsonb_build_array(jsonb_build_object('item_id', v_item, 'quantity', 3, 'unit_price', 500, 'answer_due', '2027-04-01 00:00')));
        SELECT p.trans_preapproval_id INTO v_pre FROM tests.trans_preapproval AS p WHERE p.trans_approval_pattern_id = v_q3.trans_approval_pattern_id AND p.remove IS FALSE;
        PERFORM tests.document_approve(v_pre, TRUE, 'C 承認', v_apstaff);
        v_o2 := tests.quotation_to_order(v_q3.trans_quotation_id);
        IF v_o2.trans_order_id IS NULL THEN RAISE EXCEPTION 'C4: 承認が済んでも変換できない'; END IF;
        UPDATE tests.info_app SET quotation_approval_pattern_id = NULL, update_user_id = v_staff WHERE remove IS FALSE;
        RAISE NOTICE 'C4 OK: 承認待ち・却下は不可、承認で可';
    END IF;

    -- ---- C5: MRP の需要になる ----
    SELECT array_agg(d.trans_order_detail_id) INTO v_ids FROM tests.trans_order_detail AS d WHERE d.trans_order_id = v_o.trans_order_id;
    v_run := tests.mrp_run(2::smallint, v_staff, v_ids);
    SELECT count(*) INTO v_n FROM tests.trans_mrp_suggestion AS s WHERE s.trans_mrp_run_id = v_run.trans_mrp_run_id;
    IF v_n = 0 THEN RAISE EXCEPTION 'C5: 変換した受注明細の MRP の提案が出ない'; END IF;
    RAISE NOTICE 'C5 OK: MRP の提案 % 件', v_n;

    -- ---- C7 ----
    v_q3 := tests.quotation_register(v_stake, jsonb_build_array(jsonb_build_object('item_id', v_item, 'quantity', 2, 'unit_price', 10)));
    v_o2 := tests.quotation_to_order(v_q3.trans_quotation_id, 'SO-C7', 'CUST-77', 'C7 の備考');
    IF v_o2.order_number <> 'SO-C7' OR v_o2.customer_order_number <> 'CUST-77' OR v_o2.remarks <> 'C7 の備考' THEN RAISE EXCEPTION 'C7: 指定した値が入らない'; END IF;
    RAISE NOTICE 'C7 OK: 指定';

    -- ---- C8 ----
    IF EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'trans_order_detail_ix1' AND conrelid = 'tests.trans_order_detail'::regclass) THEN
        RAISE EXCEPTION 'C8: 一意制約 trans_order_detail_ix1 が残っている';
    END IF;
    RAISE NOTICE 'C8 OK: 制約なし';
END $$;

-- ---- C6: 一般ユーザー ----
DO $$
DECLARE
    v_staff uuid; v_stake uuid; v_item uuid; v_q tests.trans_quotation; v_o tests.trans_order;
BEGIN
    IF (SELECT count(*) FROM pg_roles WHERE rolname = 'pms_user') <> 1 THEN RAISE NOTICE 'C6 を省く: ロール pms_user が無い'; RETURN; END IF;
    SELECT s.info_staff_id INTO v_staff FROM tests.info_staff AS s WHERE upper(s.code) = 'ADMIN' AND s.remove IS FALSE LIMIT 1;
    SELECT i.item_id INTO v_item FROM tests.v_sim_item_route AS i GROUP BY i.item_id ORDER BY i.item_id LIMIT 1;
    SELECT o.stakeholder_id INTO v_stake FROM tests.trans_order AS o WHERE o.remove IS FALSE AND o.stakeholder_id IS NOT NULL LIMIT 1;
    PERFORM set_config('jwt.claims.staff_id', v_staff::text, true);
    BEGIN
        CREATE ROLE tmp_c_user NOLOGIN IN ROLE pms_user;
    EXCEPTION WHEN insufficient_privilege THEN RAISE NOTICE 'C6 を省く: ロールを作る権限が無い'; RETURN;
    END;
    SET LOCAL ROLE tmp_c_user;
    v_q := tests.quotation_register(v_stake, jsonb_build_array(jsonb_build_object('item_id', v_item, 'quantity', 1, 'unit_price', 5)));
    v_o := tests.quotation_to_order(v_q.trans_quotation_id);
    RESET ROLE;
    IF v_o.trans_order_id IS NULL THEN RAISE EXCEPTION 'C6: 一般ユーザーが変換できない'; END IF;
    RAISE NOTICE 'C6 OK: 一般ユーザー';
END $$;

ROLLBACK;

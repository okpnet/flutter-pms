-- 20261218_0002 MRP の事前検証 sim_mrp_preview の第 2 段階(登録前の候補の注文)の DDL(差分)
-- 決定: issue/202612.md#20261215_0001 の 5.2・B.2。登録前の候補の注文(見積の明細になる前・受注になる前)を、副トランザクションの中だけで
--   仮の受注・受注明細として登録し、mrp_run を実行 → 結果を jsonb に読む → 巻き戻す。
--   受注の登録のトリガー(承認の開始・通知・採番・履歴)も、同じ副トランザクションの中なので巻き戻る(20261218_0002_*_test.sql で全表の件数を確認)。
-- 追加の引数 p_candidates(jsonb の配列。要素: stakeholder_id・item_id・quantity・deadline が必須、unit_price(省略は 0)・remarks)。
--   戻りに candidate_detail(候補の順に、仮の受注明細の ID。提案・ペギングの trans_order_detail_id と突き合わせる。巻き戻されるため、運用の表には無い)を足す。
--   p_order_detail_ids が NULL のとき、候補があれば全受注の MRP(候補を含む)、指定ありのときは、指定の明細 + 候補の再 MRP。
-- 既存の DB に当てるときだけ使う(取り込み後は 06 に入る)。
\getenv db_test_svr DB_TEST_SVR
\connect :"db_test_svr"
SET search_path TO tests, public;

DROP FUNCTION IF EXISTS tests.sim_mrp_preview(uuid[], uuid, boolean, integer);

CREATE OR REPLACE FUNCTION tests.sim_mrp_preview(
    p_order_detail_ids uuid[] DEFAULT NULL,
    p_staff_id uuid DEFAULT NULL,
    p_accept_late boolean DEFAULT FALSE,
    p_wait_seconds integer DEFAULT 10,
    p_candidates jsonb DEFAULT NULL
) RETURNS jsonb AS $$
DECLARE
    v_st record;
    v_run tests.trans_mrp_run;
    v_result jsonb;
    v_old_timeout text := current_setting('lock_timeout');
    v_ids uuid[] := p_order_detail_ids;
    v_cand_ids uuid[] := ARRAY[]::uuid[];
    v_stake_hist uuid; v_order tests.trans_order; v_detail tests.trans_order_detail; c jsonb; v_due timestamp;
BEGIN
    SELECT * INTO v_st FROM tests.op_staff(p_staff_id);   -- 担当者が無いときは OPR00
    IF p_order_detail_ids IS NOT NULL AND cardinality(p_order_detail_ids) = 0 THEN
        RAISE EXCEPTION '対象の受注明細(p_order_detail_ids)が空です。全部を対象にするときは NULL を渡してください' USING ERRCODE = 'OPR02';
    END IF;
    IF p_wait_seconds IS NULL OR p_wait_seconds < 1 OR p_wait_seconds > 600 THEN
        RAISE EXCEPTION '待ち時間(p_wait_seconds)は 1〜600 秒で指定してください' USING ERRCODE = 'OPR02';
    END IF;
    IF p_candidates IS NOT NULL AND (jsonb_typeof(p_candidates) <> 'array' OR jsonb_array_length(p_candidates) = 0) THEN
        RAISE EXCEPTION '候補(p_candidates)は 1 件以上の配列で渡してください' USING ERRCODE = 'OPR02';
    END IF;
    -- 候補の検査(登録の前に。副トランザクションに入る前に誤りを返す)
    IF p_candidates IS NOT NULL THEN
        FOR c IN SELECT * FROM jsonb_array_elements(p_candidates) LOOP
            IF (c->>'stakeholder_id') IS NULL OR (c->>'item_id') IS NULL OR COALESCE((c->>'quantity')::numeric, 0) <= 0 OR (c->>'deadline') IS NULL THEN
                RAISE EXCEPTION '候補には stakeholder_id・item_id・0 より大きい quantity・deadline が必要です' USING ERRCODE = 'OPR02';
            END IF;
            IF tests.mrp_hist_stakeholder((c->>'stakeholder_id')::uuid) IS NULL THEN
                RAISE EXCEPTION '顧客が見つかりません (%)', c->>'stakeholder_id' USING ERRCODE = 'OPR00';
            END IF;
            IF tests.mrp_hist_item((c->>'item_id')::uuid) IS NULL THEN
                RAISE EXCEPTION '品目が見つかりません (%)', c->>'item_id' USING ERRCODE = 'OPR01';
            END IF;
        END LOOP;
    END IF;
    -- MRP の排他(同時に 1 つだけ)を、長く待たない。待ち時間の上限(この関数の中だけ)
    PERFORM set_config('lock_timeout', (p_wait_seconds * 1000)::text || 'ms', true);
    BEGIN
        -- 候補を、仮の受注・受注明細として登録する(1 候補 = 1 受注・1 明細。受注番号は仮)
        IF p_candidates IS NOT NULL THEN
            FOR c IN SELECT * FROM jsonb_array_elements(p_candidates) LOOP
                v_stake_hist := tests.mrp_hist_stakeholder((c->>'stakeholder_id')::uuid);
                v_due := (c->>'deadline')::timestamp;
                INSERT INTO tests.trans_order (order_number, stakeholder_history_id, stakeholder_id, order_processing_date, delivery_date, deadline,
                    remarks, update_user_id, update_user_history_id)
                VALUES ('SIM-' || (COALESCE(array_length(v_cand_ids, 1), 0) + 1), v_stake_hist, (c->>'stakeholder_id')::uuid, now(), v_due, v_due,
                    c->>'remarks', v_st.staff_id, v_st.staff_history_id)
                RETURNING * INTO v_order;
                INSERT INTO tests.trans_order_detail (trans_order_id, item_history_id, item_id, quantity, unit_price, delivery_date, deadline,
                    remarks, update_user_id, update_user_history_id)
                VALUES (v_order.trans_order_id, tests.mrp_hist_item((c->>'item_id')::uuid), (c->>'item_id')::uuid, (c->>'quantity')::numeric,
                    COALESCE((c->>'unit_price')::numeric, 0), v_due, v_due, c->>'remarks', v_st.staff_id, v_st.staff_history_id)
                RETURNING * INTO v_detail;
                v_cand_ids := v_cand_ids || v_detail.trans_order_detail_id;
            END LOOP;
            IF v_ids IS NOT NULL THEN v_ids := v_ids || v_cand_ids; END IF;
        END IF;
        -- NULL は全受注の MRP(1。候補も含む)、指定ありは再 MRP(2)
        v_run := tests.mrp_run(CASE WHEN v_ids IS NULL THEN 1 ELSE 2 END::smallint,
                               v_st.staff_id, v_ids, COALESCE(p_accept_late, FALSE));
        v_result := jsonb_build_object(
            'run', to_jsonb(v_run),
            'suggestion', COALESCE((SELECT jsonb_agg(to_jsonb(s) ORDER BY s.symbol) FROM tests.trans_mrp_suggestion AS s
                                    WHERE s.trans_mrp_run_id = v_run.trans_mrp_run_id), '[]'::jsonb),
            'pegging', COALESCE((SELECT jsonb_agg(to_jsonb(p) ORDER BY p.symbol) FROM tests.trans_mrp_pegging AS p
                                 WHERE p.trans_mrp_run_id = v_run.trans_mrp_run_id), '[]'::jsonb),
            'load', COALESCE((SELECT jsonb_agg(to_jsonb(l) ORDER BY l.symbol) FROM tests.trans_mrp_load AS l
                              WHERE l.trans_mrp_run_id = v_run.trans_mrp_run_id), '[]'::jsonb),
            'candidate_detail', to_jsonb(v_cand_ids));
        -- 運用の表に何も残さないため、ここまでの書き込み(仮の受注・MRP の実行・提案・採番・失効・通知・承認)を、副トランザクションごと巻き戻す
        RAISE EXCEPTION 'sim_mrp_preview: rollback' USING ERRCODE = 'SIM01';
    EXCEPTION
        WHEN SQLSTATE 'SIM01' THEN NULL;
        WHEN lock_not_available THEN
            PERFORM set_config('lock_timeout', v_old_timeout, true);
            RAISE EXCEPTION 'MRP を実行中です。しばらくしてからもう一度実行してください' USING ERRCODE = 'OPR03';
    END;
    PERFORM set_config('lock_timeout', v_old_timeout, true);
    RETURN v_result || jsonb_build_object('rolled_back', TRUE);
END
$$ LANGUAGE plpgsql VOLATILE;

COMMENT ON FUNCTION tests.sim_mrp_preview(uuid[], uuid, boolean, integer, jsonb) IS 'MRP の事前検証。mrp_run を実行して結果(提案・ペギング・負荷)を jsonb で返し、運用の表は何も変えずに巻き戻す(1トランザクション)。p_order_detail_ids が NULL は全受注の MRP、指定ありは再 MRP。p_candidates(登録前の候補の注文。配列。stakeholder_id・item_id・quantity・deadline が必須)は、副トランザクションの中だけで仮の受注にして MRP に含める(承認・通知・採番も巻き戻る)。candidate_detail は、候補の順の仮の受注明細ID(提案・ペギングの trans_order_detail_id と突き合わせる)。mrp_run と同じ排他(同時実行しない)。p_wait_seconds = 排他を待つ上限(秒。標準 10)。超えたら OPR03。errcode OPR00 担当者・顧客が無い / OPR01 品目が無い / OPR02 対象が空・待ち時間・候補が不正 / OPR03 MRP を実行中';

DO $$
DECLARE v_owner text;
BEGIN
    SELECT pg_get_userbyid(c.relowner) INTO v_owner FROM pg_class AS c WHERE c.oid = 'tests.trans_order'::regclass;
    EXECUTE format('ALTER FUNCTION tests.sim_mrp_preview(uuid[], uuid, boolean, integer, jsonb) OWNER TO %I', v_owner);
END $$;

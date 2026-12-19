-- 20261216_0004 MRP の事前検証 sim_mrp_preview の DDL(差分)
-- 決定: issue/202612.md#20261215_0001 の 5.2・B.2(巻き戻す関数。運用の表に何も残さない)。
-- 仕組み: 関数の中の副トランザクション(BEGIN … EXCEPTION)で mrp_run を実行 → 結果を jsonb の変数へ読む → 専用の例外(SIM01)で巻き戻す。
-- 既存の DB に当てるときだけ使う(取り込み後は 06 に入る)。
\getenv db_test_svr DB_TEST_SVR
\connect :"db_test_svr"
SET search_path TO tests, public;

CREATE OR REPLACE FUNCTION tests.sim_mrp_preview(
    p_order_detail_ids uuid[] DEFAULT NULL,
    p_staff_id uuid DEFAULT NULL,
    p_accept_late boolean DEFAULT FALSE,
    p_wait_seconds integer DEFAULT 10
) RETURNS jsonb AS $$
DECLARE
    v_st record;
    v_run tests.trans_mrp_run;
    v_result jsonb;
    v_old_timeout text := current_setting('lock_timeout');
BEGIN
    SELECT * INTO v_st FROM tests.op_staff(p_staff_id);   -- 担当者が無いときは OPR00
    IF p_order_detail_ids IS NOT NULL AND cardinality(p_order_detail_ids) = 0 THEN
        RAISE EXCEPTION '対象の受注明細(p_order_detail_ids)が空です。全部を対象にするときは NULL を渡してください' USING ERRCODE = 'OPR02';
    END IF;
    IF p_wait_seconds IS NULL OR p_wait_seconds < 1 OR p_wait_seconds > 600 THEN
        RAISE EXCEPTION '待ち時間(p_wait_seconds)は 1〜600 秒で指定してください' USING ERRCODE = 'OPR02';
    END IF;
    -- MRP の排他(同時に 1 つだけ)を、長く待たない。待ち時間の上限(この関数の中だけ)
    PERFORM set_config('lock_timeout', (p_wait_seconds * 1000)::text || 'ms', true);
    BEGIN
        -- NULL は全受注の MRP(1)、指定ありは再 MRP(2)
        v_run := tests.mrp_run(CASE WHEN p_order_detail_ids IS NULL THEN 1 ELSE 2 END::smallint,
                               v_st.staff_id, p_order_detail_ids, COALESCE(p_accept_late, FALSE));
        v_result := jsonb_build_object(
            'run', to_jsonb(v_run),
            'suggestion', COALESCE((SELECT jsonb_agg(to_jsonb(s) ORDER BY s.symbol) FROM tests.trans_mrp_suggestion AS s
                                    WHERE s.trans_mrp_run_id = v_run.trans_mrp_run_id), '[]'::jsonb),
            'pegging', COALESCE((SELECT jsonb_agg(to_jsonb(p) ORDER BY p.symbol) FROM tests.trans_mrp_pegging AS p
                                 WHERE p.trans_mrp_run_id = v_run.trans_mrp_run_id), '[]'::jsonb),
            'load', COALESCE((SELECT jsonb_agg(to_jsonb(l) ORDER BY l.symbol) FROM tests.trans_mrp_load AS l
                              WHERE l.trans_mrp_run_id = v_run.trans_mrp_run_id), '[]'::jsonb));
        -- 運用の表に何も残さないため、ここまでの書き込み(MRP の実行・提案・採番・失効・通知)を、副トランザクションごと巻き戻す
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

COMMENT ON FUNCTION tests.sim_mrp_preview(uuid[], uuid, boolean, integer) IS 'MRP の事前検証。mrp_run を実行して結果(提案・ペギング・負荷)を jsonb で返し、運用の表は何も変えずに巻き戻す(1トランザクション)。p_order_detail_ids が NULL は全受注の MRP、指定ありは再 MRP。mrp_run と同じ排他(同時実行しない)で、実行の間だけ MRP が待たされる。採番の欠番は出ない(採番の表も巻き戻る)。p_wait_seconds = 排他を待つ上限(秒。標準 10)。超えたら OPR03。errcode OPR00 担当者が無い / OPR02 対象が空・待ち時間が不正 / OPR03 MRP を実行中';

DO $$
DECLARE v_owner text;
BEGIN
    SELECT pg_get_userbyid(c.relowner) INTO v_owner FROM pg_class AS c WHERE c.oid = 'tests.trans_order'::regclass;
    EXECUTE format('ALTER FUNCTION tests.sim_mrp_preview(uuid[], uuid, boolean, integer) OWNER TO %I', v_owner);
END $$;

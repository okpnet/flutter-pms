-- 20261228_0002 再 MRP: 手で変えた発注納期の PURCHASE_RESCHEDULE の説明(M1〜M5)の SQL テスト
-- 指示: issue/202612.md#20261227_0001(① 手で変えた納期)。DDL: 20261228_0002_re_mrp_manual_due_ddl.sql
-- 実行: 06 → 07_dummy → 09 で作った DB に対して。トランザクション内で行い、最後に ROLLBACK する(DB は変わらない)。
-- M1 手で変えた納期(purchase_detail_change の new_date)の発注明細の提案の message に、「手で変更した納期です」・納期・変更日が出る
-- M2 既定は未採用・要判断のまま
-- M3 採用しないまま確定しても、手で変えた納期は書き戻らない
-- M4 手で変えていない発注明細の提案には付かない(付くのは変えた 1 件だけ)
-- M5 利用者が採用して確定したら納期は提案の値になる(明示の選択)。そのあとの再 MRP には、「手で変更した」の説明は付かない(納期が違う)
\getenv db_test_svr DB_TEST_SVR
\connect :"db_test_svr"
SET search_path TO tests, public;

BEGIN;
DO $$
DECLARE
    v_staff uuid; v_ids uuid[]; v_run tests.trans_mrp_run; v_pd uuid; v_old timestamp; v_new timestamp; v_s record; v_n integer;
BEGIN
    SELECT s.info_staff_id INTO v_staff FROM info_staff AS s WHERE upper(s.code) = 'ADMIN' AND s.remove IS FALSE LIMIT 1;
    IF v_staff IS NULL THEN RAISE EXCEPTION '前提のダミー(担当者 ADMIN)が無い'; END IF;
    PERFORM set_config('jwt.claims.staff_id', v_staff::text, true);
    SELECT array_agg(trans_order_detail_id) INTO v_ids FROM v_sim_open_order WHERE open_quantity > 0;
    v_run := mrp_run(1::smallint, v_staff, v_ids, true);
    v_run := mrp_commit(v_run.trans_mrp_run_id, v_staff, true);

    SELECT pd.trans_purchase_detail_id, pd.period INTO v_pd, v_old
    FROM trans_purchase_detail AS pd
    WHERE pd.remove IS FALSE AND pd.trans_resource_plan_id IS NOT NULL AND pd.restocking_purchase IS NOT TRUE
    ORDER BY pd.period DESC LIMIT 1;
    v_new := v_old + INTERVAL '30 days';
    PERFORM purchase_detail_change(v_pd, NULL, v_new, NULL, '仕入先の納品遅れ(テスト)', NULL, v_staff);

    v_run := mrp_run(2::smallint, v_staff, v_ids, true);
    SELECT * INTO v_s FROM trans_mrp_suggestion
    WHERE trans_mrp_run_id = v_run.trans_mrp_run_id AND trans_purchase_detail_id = v_pd AND kind = 'PURCHASE_RESCHEDULE';
    IF NOT FOUND THEN RAISE EXCEPTION 'M1: 手で変えた納期の発注明細に PURCHASE_RESCHEDULE が出ない'; END IF;
    -- M1
    IF v_s.message NOT LIKE '手で変更した納期です(' || to_char(v_new, 'YYYY-MM-DD HH24:MI') || '。' || to_char(now()::date, 'YYYY-MM-DD') || ' に変更)%'
       OR v_s.message NOT LIKE '%採用すると、その変更を上書きします%' THEN
        RAISE EXCEPTION 'M1: message が違う(%)', v_s.message;
    END IF;
    IF v_s.message NOT LIKE '%納期の前倒しが必要です%' THEN RAISE EXCEPTION 'M1: 元の説明が消えた(%)', v_s.message; END IF;
    -- M2
    IF v_s.decision <> 0 OR v_s.need_user IS NOT TRUE THEN
        RAISE EXCEPTION 'M2: 既定が未採用・要判断でない(decision=%, need_user=%)', v_s.decision, v_s.need_user;
    END IF;
    -- M4
    SELECT COUNT(*) INTO v_n FROM trans_mrp_suggestion
    WHERE trans_mrp_run_id = v_run.trans_mrp_run_id AND kind = 'PURCHASE_RESCHEDULE' AND message LIKE '%手で変更した納期です%';
    IF v_n <> 1 THEN RAISE EXCEPTION 'M4: 「手で変更した」の説明が % 件(1 件のはず)', v_n; END IF;
    -- M3(採用しないまま確定。変更後の再 MRP は、確定の更新チェックを避けるため強制)
    v_run := mrp_commit(v_run.trans_mrp_run_id, v_staff, true);
    IF (SELECT period FROM trans_purchase_detail WHERE trans_purchase_detail_id = v_pd) <> v_new THEN
        RAISE EXCEPTION 'M3: 採用していないのに、手で変えた納期が書き戻された';
    END IF;

    -- M5
    v_run := mrp_run(2::smallint, v_staff, v_ids, true);
    SELECT * INTO v_s FROM trans_mrp_suggestion
    WHERE trans_mrp_run_id = v_run.trans_mrp_run_id AND trans_purchase_detail_id = v_pd AND kind = 'PURCHASE_RESCHEDULE';
    PERFORM mrp_set_decision(v_run.trans_mrp_run_id, 1::smallint, ARRAY[v_s.trans_mrp_suggestion_id], v_staff);
    v_run := mrp_commit(v_run.trans_mrp_run_id, v_staff, true);
    IF (SELECT period FROM trans_purchase_detail WHERE trans_purchase_detail_id = v_pd) = v_new THEN
        RAISE EXCEPTION 'M5: 採用したのに納期が変わらない';
    END IF;
    v_run := mrp_run(2::smallint, v_staff, v_ids, true);
    IF EXISTS (SELECT 1 FROM trans_mrp_suggestion WHERE trans_mrp_run_id = v_run.trans_mrp_run_id AND message LIKE '%手で変更した納期です%') THEN
        RAISE EXCEPTION 'M5: 上書きしたあとの再 MRP にも「手で変更した」の説明が付く';
    END IF;
    RAISE NOTICE 'M1〜M5 成功';
END $$;
ROLLBACK;

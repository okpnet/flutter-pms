-- 20261228_0001 再 MRP の 2 つの修正の再現テスト(修正の前は失敗する。直したら `_test.sql` へ名前を変える)
-- 決定: issue/202612.md#20261227_0001(§3 再 MRP の挙動・採択)。経緯: issue/202612.md#20261226_0001
--   ① 手で変えた発注納期(計画変更 trans_plan_change の new_date がある納期)を、再 MRP が黙って書き戻す
--   ② 受注明細のキャンセルが、再 MRP で下位の資材計画・発注・生産計画に反映されない
-- 実行: 06 → 07_dummy → 09 で作った DB に対して。1 つのトランザクションで行い、最後に ROLLBACK する(DB は変わらない)。
--   psql -v ON_ERROR_STOP=1 -d postgres -f 20261228_0001_re_mrp_repro.sql
-- R1 手で変えた納期: 再 MRP の PURCHASE_RESCHEDULE の message が「手で変更した納期」と分かり、既定では採用されない(decision = 0・need_user)
-- (R2 キャンセルの下位への伝播は、PRODUCTION_UPDATE で直した。20261228_0001_production_update_test.sql へ移した)
-- R3 既定の対象: 範囲を指定しない再 MRP(p_order_detail_ids = NULL)は、MRP に未反映の計画変更(v_plan_change_unreflected)の受注明細・発注明細・生産計画だけを対象にする
-- 失敗は、すべての確認を終えてから、まとめて例外にする(どれが失敗するかを一度に見るため)。
\getenv db_test_svr DB_TEST_SVR
\connect :"db_test_svr"
SET search_path TO tests, public;

BEGIN;

DO $$
DECLARE
    v_staff uuid; v_ids uuid[]; v_run tests.trans_mrp_run; v_od uuid; v_pd uuid; v_old timestamp;
    v_fails text[] := ARRAY[]::text[]; v_n integer; v_s record;
BEGIN
    SELECT s.info_staff_id INTO v_staff FROM info_staff AS s WHERE upper(s.code) = 'ADMIN' AND s.remove IS FALSE LIMIT 1;
    IF v_staff IS NULL THEN RAISE EXCEPTION '前提のダミー(担当者 ADMIN)が無い'; END IF;
    PERFORM set_config('jwt.claims.staff_id', v_staff::text, true);
    SELECT array_agg(trans_order_detail_id) INTO v_ids FROM v_sim_open_order WHERE open_quantity > 0;
    IF v_ids IS NULL THEN RAISE EXCEPTION '前提のダミーに未出荷の受注明細が無い'; END IF;

    -- 前提: 受注 MRP を確定して、発注・生産計画・資材計画の木を作る
    v_run := mrp_run(1::smallint, v_staff, v_ids, true);
    v_run := mrp_commit(v_run.trans_mrp_run_id, v_staff, true);

    -- ----- R1 手で変えた納期 -----
    SELECT pd.trans_purchase_detail_id, pd.period INTO v_pd, v_old
    FROM trans_purchase_detail AS pd
    WHERE pd.remove IS FALSE AND pd.trans_resource_plan_id IS NOT NULL AND pd.restocking_purchase IS NOT TRUE
    ORDER BY pd.period DESC LIMIT 1;
    PERFORM purchase_detail_change(v_pd, NULL, v_old + INTERVAL '30 days', NULL, '仕入先の納品遅れ(再現テスト)', NULL, v_staff);
    v_run := mrp_run(2::smallint, v_staff, v_ids, true);
    SELECT * INTO v_s FROM trans_mrp_suggestion
    WHERE trans_mrp_run_id = v_run.trans_mrp_run_id AND trans_purchase_detail_id = v_pd AND kind = 'PURCHASE_RESCHEDULE';
    IF NOT FOUND THEN
        v_fails := v_fails || 'R1: 手で変えた納期の発注明細に PURCHASE_RESCHEDULE が出ない(提案そのものが無いのは別の仕様。要確認)';
    ELSE
        IF v_s.message NOT LIKE '%手で変更%' THEN
            v_fails := v_fails || format('R1: message が手で変えた納期と分からない(%s)', v_s.message);
        END IF;
        IF v_s.decision <> 0 OR v_s.need_user IS NOT TRUE THEN
            v_fails := v_fails || format('R1: 既定で採用される(decision=%s need_user=%s)', v_s.decision, v_s.need_user);
        END IF;
    END IF;
    -- 採用しないまま確定したら、納期は手で変えた値のまま
    v_run := mrp_commit(v_run.trans_mrp_run_id, v_staff, true);
    IF (SELECT period FROM trans_purchase_detail WHERE trans_purchase_detail_id = v_pd) <> v_old + INTERVAL '30 days' THEN
        v_fails := v_fails || 'R1: 採用していないのに、手で変えた納期が書き戻された';
    END IF;

    -- ----- R3 既定の対象 -----
    -- 未反映の計画変更を 1 つ作る(受注明細を 1 つキャンセル。MRP には反映していない)
    SELECT od.trans_order_detail_id INTO v_od FROM trans_order_detail AS od
    WHERE od.remove IS FALSE AND od.quantity >= 2 AND od.trans_order_detail_id = ANY (v_ids) ORDER BY od.quantity DESC LIMIT 1;
    PERFORM order_detail_cancel(v_od, 1, NULL, '再現テスト', NULL, NULL, v_staff);
    v_run := mrp_run(2::smallint, v_staff, NULL, true);
    SELECT COUNT(*) INTO v_n FROM trans_mrp_suggestion
    WHERE trans_mrp_run_id = v_run.trans_mrp_run_id AND kind IN ('PLAN_NEW', 'PLAN_CANCEL', 'PURCHASE_NEW', 'PRODUCTION_NEW');
    IF v_n > 0 THEN
        v_fails := v_fails || format('R3: 範囲なしの再 MRP が、未反映の計画変更と関係のない新規・取消の提案を %s 件出す(全体を計算している)', v_n);
    END IF;

    IF cardinality(v_fails) > 0 THEN
        RAISE EXCEPTION E'再現した問題(%件):\n%', cardinality(v_fails), array_to_string(v_fails, E'\n');
    END IF;
    RAISE NOTICE 'R1・R3 すべて成功';
END $$;

ROLLBACK;

-- 20261209_0001 率の view(v_work_plan_efficiency・v_complaint_rate_series)の SQL テスト
-- 決定: issue/202612.md#20261207_0001。view は 06 に取り込み済み(DDL は不要)。
-- 実行: 06 → 07_dummy → 09 で作った DB に対して。1 つのトランザクションで行い、最後に ROLLBACK する(DB は変わらない)。
--   psql -v ON_ERROR_STOP=1 -d postgres -f 20261209_0001_rate_views_test.sql
-- E1 v_work_plan_efficiency: 良品数量は作業数量を超えない・超過数量と手直しの時間は 0 以上・稼働の時間 + 手直しの時間 = 作業時間
-- E2 1 作業指示につき 1 行(作業実績のある作業指示だけ)
-- S1 v_complaint_rate_series: 行 ID は一意・区分の boolean はちょうど 1 つが true・分子の行だけ異常 ID を持つ
-- S2 受注の分母の件数 = 納期のある受注の件数
\getenv db_test_svr DB_TEST_SVR
\connect :"db_test_svr"
SET search_path TO tests, public;

BEGIN;

DO $$
DECLARE
    v_n bigint; v_m bigint;
BEGIN
    -- E1
    SELECT COUNT(*) INTO v_n FROM tests.v_work_plan_efficiency
     WHERE good_quantity > work_quantity OR excess_quantity < 0 OR rework_seconds < 0 OR productive_seconds < 0
        OR ABS(productive_seconds + rework_seconds - work_seconds) > 0.05;
    IF v_n <> 0 THEN RAISE EXCEPTION 'E1 良品・手直し・稼働の関係が崩れた行がある(% 件)', v_n; END IF;
    -- E2
    SELECT COUNT(*) INTO v_n FROM tests.v_work_plan_efficiency;
    SELECT COUNT(DISTINCT trans_work_plan_id) INTO v_m FROM tests.v_work_plan_efficiency;
    IF v_n <> v_m THEN RAISE EXCEPTION 'E2 作業指示ごとに 1 行ではない(行 %、作業指示 %)', v_n, v_m; END IF;
    SELECT COUNT(DISTINCT w.trans_work_plan_id) INTO v_m FROM tests.trans_work_record AS w
      INNER JOIN tests.trans_work_plan AS wp ON wp.trans_work_plan_id = w.trans_work_plan_id AND wp.remove IS FALSE
      INNER JOIN tests.trans_operations_plan AS op ON op.trans_operations_plan_id = wp.trans_operations_plan_id AND op.remove IS FALSE
     WHERE w.remove IS FALSE;
    IF v_n <> v_m THEN RAISE EXCEPTION 'E2 作業実績のある作業指示の数と合わない(行 %、期待 %)', v_n, v_m; END IF;
    RAISE NOTICE 'E1・E2 ok(作業指示 % 件)', v_n;

    -- S1
    SELECT COUNT(*) INTO v_n FROM tests.v_complaint_rate_series;
    SELECT COUNT(DISTINCT series_row_id) INTO v_m FROM tests.v_complaint_rate_series;
    IF v_n <> v_m THEN RAISE EXCEPTION 'S1 行 ID が一意ではない(行 %、異なる ID %)', v_n, v_m; END IF;
    SELECT COUNT(*) INTO v_n FROM tests.v_complaint_rate_series
     WHERE (is_order::int + is_process::int + is_equipment::int + is_visiter::int + is_stakeholder::int) <> 1;
    IF v_n <> 0 THEN RAISE EXCEPTION 'S1 区分がちょうど 1 つではない行がある(% 件)', v_n; END IF;
    SELECT COUNT(*) INTO v_n FROM tests.v_complaint_rate_series WHERE is_denominator = (trans_complaint_id IS NOT NULL);
    IF v_n <> 0 THEN RAISE EXCEPTION 'S1 分母・分子と異常 ID の持ち方が合わない(% 件)', v_n; END IF;

    -- S2
    SELECT COUNT(*) INTO v_n FROM tests.v_complaint_rate_series WHERE is_order AND is_denominator;
    SELECT COUNT(*) INTO v_m FROM tests.trans_order WHERE remove IS FALSE AND delivery_date IS NOT NULL;
    IF v_n <> v_m THEN RAISE EXCEPTION 'S2 受注の分母の件数が合わない(view %、受注 %)', v_n, v_m; END IF;
    RAISE NOTICE 'S1・S2 ok';
END $$;

ROLLBACK;

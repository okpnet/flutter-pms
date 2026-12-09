-- 20261209_0002 率の view の数値の検査(v_work_plan_efficiency・v_complaint_rate_series)
-- 決定: issue/202612.md#20261207_0001。定義: packages/features/quality/doc/log/20261209_0001.md
-- 実行: 06 → 07_dummy → 09 で作った DB に対して(view は 06 に取り込み済み)。1 つのトランザクションで行い、最後に ROLLBACK する。
--   psql -v ON_ERROR_STOP=1 -d postgres -f 20261209_0002_rate_views_values_test.sql
-- 作業実績・異常を、数値の分かっているもので足し、足す前との差と、元の表からの再計算を view と比べる。
-- V1 良品: 作業数量・作業時間・異常の数量が、足した分だけ増える。良品数量 = 作業数量 − 異常の数量
-- V2 手直し: 超過数量 = max(作業数量 − 注文数, 0)。手直しの時間 = 超過数量 × 作業時間 ÷ 作業数量。稼働の時間 = 作業時間 − 手直しの時間
-- V3 注文数に届かない間は、超過数量・手直しの時間は 0(稼働の時間 = 作業時間)
-- V4 異常区分ごと(受注・工程・設備・ロット・利害関係者): 異常を 1 件足すと、その区分の分子だけが 1 増える。分母は変わらない。ほかの区分は変わらない。発生日の行として出る
-- V5 ロットの分母 = 入庫の棚ビジター(数量 > 0)の数量の合計。利害関係者の分母 = 納期のある受注の件数
\getenv db_test_svr DB_TEST_SVR
\connect :"db_test_svr"
SET search_path TO tests, public;

BEGIN;

DO $$
DECLARE
    adm uuid;
    wp record;
    a record;                          -- 足した後の view の行
    wr_a uuid; wr_b uuid; v_nth integer;
    t_work numeric; t_sec numeric; t_comp numeric;
    v_excess numeric; v_unit numeric; v_rework numeric;
    k text; v_before numeric; v_after numeric; v_den_b numeric; v_den_a numeric;
    v_order uuid; v_stake uuid; v_equip uuid; v_lot uuid;
    v_day date := DATE '2026-12-01';
    v_other numeric; v_other_a numeric;
    c tests.trans_complaint;
BEGIN
    SELECT info_staff_id INTO adm FROM tests.info_staff WHERE code = 'ADMIN' LIMIT 1;
    IF adm IS NULL THEN RAISE EXCEPTION '準備 担当者 ADMIN が無い(07_dummy)'; END IF;
    -- 注文数(生産計画の資材計画の数量)のある作業指示
    SELECT wp2.trans_work_plan_id, wp2.mstr_task_id, rp.quantity AS planned INTO wp
      FROM tests.trans_work_plan AS wp2
      INNER JOIN tests.trans_operations_plan AS op ON op.trans_operations_plan_id = wp2.trans_operations_plan_id AND op.remove IS FALSE
      INNER JOIN tests.trans_resource_plan AS rp ON rp.trans_resource_plan_id = op.trans_resource_plan_id AND rp.remove IS FALSE
     WHERE wp2.remove IS FALSE AND rp.quantity IS NOT NULL AND rp.quantity > 0
     ORDER BY wp2.symbol LIMIT 1;
    IF wp.trans_work_plan_id IS NULL THEN RAISE EXCEPTION '準備 注文数のある作業指示が無い(07_dummy)'; END IF;

    -- 足す前の合計(作業実績が無い作業指示は 0)
    SELECT COALESCE(SUM(w.qty), 0), COALESCE(SUM(EXTRACT(EPOCH FROM (w.stop_at - w.start_at))), 0)
      INTO t_work, t_sec FROM tests.trans_work_record AS w WHERE w.trans_work_plan_id = wp.trans_work_plan_id AND w.remove IS FALSE;
    SELECT COALESCE(SUM(c2.quantity), 0) INTO t_comp FROM tests.trans_complaint_work AS c2
      INNER JOIN tests.trans_work_record AS w ON w.trans_work_record_id = c2.trans_work_record_id AND w.remove IS FALSE
     WHERE w.trans_work_plan_id = wp.trans_work_plan_id AND c2.remove IS FALSE;
    SELECT COALESCE(MAX(nth_time), 0) + 1 INTO v_nth FROM tests.trans_work_record WHERE trans_work_plan_id = wp.trans_work_plan_id;

    -- 作業実績 A(数量 1、1 時間)
    INSERT INTO tests.trans_work_record (trans_work_plan_id, nth_time, start_at, stop_at, qty)
    VALUES (wp.trans_work_plan_id, v_nth, TIMESTAMP '2026-12-01 09:00', TIMESTAMP '2026-12-01 10:00', 1)
    RETURNING trans_work_record_id INTO wr_a;
    SELECT * INTO a FROM tests.v_work_plan_efficiency WHERE trans_work_plan_id = wp.trans_work_plan_id;
    IF a.trans_work_plan_id IS NULL THEN RAISE EXCEPTION 'V1 作業実績を足したのに view に行が無い'; END IF;
    -- V3 注文数に届かない間は、超過・手直しが無い(届いているときは省く)
    IF t_work + 1 < wp.planned THEN
        IF a.excess_quantity <> 0 OR a.rework_seconds <> 0 OR a.productive_seconds <> a.work_seconds THEN
            RAISE EXCEPTION 'V3 注文数に届かないのに超過・手直しがある(超過 %、手直し %)', a.excess_quantity, a.rework_seconds;
        END IF;
        RAISE NOTICE 'V3 ok';
    ELSE
        RAISE NOTICE 'V3 を省く: 注文数(%)に届いている', wp.planned;
    END IF;

    -- 作業実績 B(数量 = 注文数 + 10、2 時間)と、A の 1 個の異常
    INSERT INTO tests.trans_work_record (trans_work_plan_id, nth_time, start_at, stop_at, qty)
    VALUES (wp.trans_work_plan_id, v_nth + 1, TIMESTAMP '2026-12-01 10:00', TIMESTAMP '2026-12-01 12:00', wp.planned + 10)
    RETURNING trans_work_record_id INTO wr_b;
    c := tests.complaint_register(p_titles := '{"ja":"数値の検査"}'::jsonb, p_occurred_at := TIMESTAMP '2026-12-01 13:00',
                                  p_work_record_id := wr_a, p_quantity := 1, p_staff_id := adm);
    SELECT * INTO a FROM tests.v_work_plan_efficiency WHERE trans_work_plan_id = wp.trans_work_plan_id;
    -- V1
    IF a.work_quantity <> t_work + 1 + wp.planned + 10 THEN RAISE EXCEPTION 'V1 作業数量が合わない(view %、期待 %)', a.work_quantity, t_work + 1 + wp.planned + 10; END IF;
    IF a.work_seconds <> t_sec + 3600 + 7200 THEN RAISE EXCEPTION 'V1 作業時間が合わない(view %、期待 %)', a.work_seconds, t_sec + 3600 + 7200; END IF;
    IF a.complaint_quantity <> t_comp + 1 THEN RAISE EXCEPTION 'V1 異常の数量が合わない(view %、期待 %)', a.complaint_quantity, t_comp + 1; END IF;
    IF a.good_quantity <> a.work_quantity - a.complaint_quantity THEN RAISE EXCEPTION 'V1 良品数量 <> 作業数量 − 異常の数量'; END IF;
    IF a.planned_quantity <> wp.planned THEN RAISE EXCEPTION 'V1 注文数が合わない'; END IF;
    RAISE NOTICE 'V1 ok(作業数量 %、良品 %)', a.work_quantity, a.good_quantity;
    -- V2
    v_excess := GREATEST(a.work_quantity - wp.planned, 0);
    v_unit := a.work_seconds / a.work_quantity;
    v_rework := v_unit * v_excess;
    IF a.excess_quantity <> v_excess OR v_excess < 10 THEN RAISE EXCEPTION 'V2 超過数量が合わない(view %、期待 %)', a.excess_quantity, v_excess; END IF;
    IF ABS(a.rework_seconds - v_rework) > 0.05 THEN RAISE EXCEPTION 'V2 手直しの時間が合わない(view %、期待 %)', a.rework_seconds, v_rework; END IF;
    IF ABS(a.productive_seconds - (a.work_seconds - v_rework)) > 0.05 THEN RAISE EXCEPTION 'V2 稼働の時間が合わない(view %)', a.productive_seconds; END IF;
    RAISE NOTICE 'V2 ok(超過 %、手直し % 秒、稼働 % 秒)', a.excess_quantity, a.rework_seconds, a.productive_seconds;

    -- V3(確実に確かめる) 注文数を作業数量より大きくして(ROLLBACK される)、届かない状態にする
    UPDATE tests.trans_resource_plan SET quantity = a.work_quantity + 1000
     WHERE trans_resource_plan_id = (
        SELECT op.trans_resource_plan_id FROM tests.trans_work_plan AS w
          INNER JOIN tests.trans_operations_plan AS op ON op.trans_operations_plan_id = w.trans_operations_plan_id
         WHERE w.trans_work_plan_id = wp.trans_work_plan_id);
    SELECT * INTO a FROM tests.v_work_plan_efficiency WHERE trans_work_plan_id = wp.trans_work_plan_id;
    IF a.planned_quantity <> a.work_quantity + 1000 THEN RAISE EXCEPTION 'V3 注文数を変えたのに view に反映されない(%)', a.planned_quantity; END IF;
    IF a.excess_quantity <> 0 THEN RAISE EXCEPTION 'V3 注文数に届かないのに超過数量がある(%)', a.excess_quantity; END IF;
    IF a.rework_seconds <> 0 THEN RAISE EXCEPTION 'V3 注文数に届かないのに手直しの時間がある(%)', a.rework_seconds; END IF;
    IF a.productive_seconds <> a.work_seconds THEN RAISE EXCEPTION 'V3 稼働の時間が作業時間と違う(% / %)', a.productive_seconds, a.work_seconds; END IF;
    RAISE NOTICE 'V3(確実) ok(注文数 %、作業数量 %)', a.planned_quantity, a.work_quantity;

    -- V4 異常区分ごとに、異常を 1 件足して、その区分の分子だけが増えることを確かめる
    SELECT trans_order_id INTO v_order FROM tests.trans_order WHERE remove IS FALSE AND delivery_date IS NOT NULL LIMIT 1;
    SELECT mstr_stakeholder_id INTO v_stake FROM tests.mstr_stakeholder WHERE remove IS FALSE LIMIT 1;
    SELECT mstr_equipment_id INTO v_equip FROM tests.mstr_equipment WHERE remove IS FALSE LIMIT 1;
    SELECT trans_visiter_id INTO v_lot FROM tests.trans_visiter WHERE remove IS FALSE AND quantity >= 1 LIMIT 1;
    IF v_order IS NULL OR v_stake IS NULL OR v_equip IS NULL OR v_lot IS NULL THEN RAISE EXCEPTION '準備 受注・利害関係者・設備・ロットのどれかが無い(07_dummy)'; END IF;

    FOREACH k IN ARRAY ARRAY['is_order','is_process','is_equipment','is_visiter','is_stakeholder'] LOOP
        -- 足す前の、この区分の分子・分母の数量と、ほかの区分の分子の数量
        EXECUTE format('SELECT COALESCE(SUM(quantity) FILTER (WHERE NOT is_denominator), 0), COALESCE(SUM(quantity) FILTER (WHERE is_denominator), 0) FROM tests.v_complaint_rate_series WHERE %I', k)
          INTO v_before, v_den_b;
        EXECUTE format('SELECT COALESCE(SUM(quantity), 0) FROM tests.v_complaint_rate_series WHERE NOT is_denominator AND NOT %I', k) INTO v_other;
        IF k = 'is_order' THEN
            c := tests.complaint_register(p_titles := '{"ja":"V4 受注"}'::jsonb, p_occurred_at := v_day + TIME '10:00', p_order_id := v_order, p_staff_id := adm);
        ELSIF k = 'is_process' THEN
            c := tests.complaint_register(p_titles := '{"ja":"V4 工程"}'::jsonb, p_occurred_at := v_day + TIME '10:00', p_task_id := wp.mstr_task_id, p_staff_id := adm);
        ELSIF k = 'is_equipment' THEN
            c := tests.complaint_register(p_titles := '{"ja":"V4 設備"}'::jsonb, p_occurred_at := v_day + TIME '10:00', p_equipment_id := v_equip, p_staff_id := adm);
        ELSIF k = 'is_visiter' THEN
            c := tests.complaint_register(p_titles := '{"ja":"V4 ロット"}'::jsonb, p_occurred_at := v_day + TIME '10:00', p_visiter_id := v_lot, p_quantity := 1, p_staff_id := adm);
        ELSE
            c := tests.complaint_register(p_titles := '{"ja":"V4 利害関係者"}'::jsonb, p_occurred_at := v_day + TIME '10:00', p_stakeholder_id := v_stake, p_staff_id := adm);
        END IF;
        EXECUTE format('SELECT COALESCE(SUM(quantity) FILTER (WHERE NOT is_denominator), 0), COALESCE(SUM(quantity) FILTER (WHERE is_denominator), 0) FROM tests.v_complaint_rate_series WHERE %I', k)
          INTO v_after, v_den_a;
        EXECUTE format('SELECT COALESCE(SUM(quantity), 0) FROM tests.v_complaint_rate_series WHERE NOT is_denominator AND NOT %I', k) INTO v_other_a;
        IF v_after <> v_before + 1 THEN RAISE EXCEPTION 'V4 % の分子が 1 増えていない(前 %、後 %)', k, v_before, v_after; END IF;
        IF v_den_a <> v_den_b THEN RAISE EXCEPTION 'V4 % の分母が変わった(前 %、後 %)', k, v_den_b, v_den_a; END IF;
        IF v_other_a <> v_other THEN RAISE EXCEPTION 'V4 % を足したら、ほかの区分の分子が変わった(前 %、後 %)', k, v_other, v_other_a; END IF;
        -- 足した異常が、発生日の行として 1 件出る
        EXECUTE format('SELECT COUNT(*) FROM tests.v_complaint_rate_series WHERE NOT is_denominator AND %I AND event_date = $1 AND trans_complaint_id = $2', k)
          INTO v_before USING v_day, c.trans_complaint_id;
        IF v_before <> 1 THEN RAISE EXCEPTION 'V4 % の異常が、発生日(%)の行として 1 件出ない(%)', k, v_day, v_before; END IF;
    END LOOP;
    RAISE NOTICE 'V4 ok';

    -- V5 分母
    SELECT COALESCE(SUM(quantity), 0) INTO v_den_a FROM tests.v_complaint_rate_series WHERE is_visiter AND is_denominator;
    SELECT COALESCE(SUM(quantity), 0) INTO v_den_b FROM tests.trans_visiter WHERE remove IS FALSE AND quantity > 0;
    IF v_den_a <> v_den_b THEN RAISE EXCEPTION 'V5 ロットの分母が合わない(view %、棚ビジター %)', v_den_a, v_den_b; END IF;
    SELECT COUNT(*) INTO v_before FROM tests.v_complaint_rate_series WHERE is_stakeholder AND is_denominator;
    SELECT COUNT(*) INTO v_after FROM tests.trans_order WHERE remove IS FALSE AND delivery_date IS NOT NULL;
    IF v_before <> v_after THEN RAISE EXCEPTION 'V5 利害関係者の分母が合わない(view %、受注 %)', v_before, v_after; END IF;
    RAISE NOTICE 'V5 ok';
END $$;

ROLLBACK;

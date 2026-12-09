-- 20261209_0003 異常のコスト(v_complaint_kind_cost)の数値の検査
-- 実行: 06 → 07_dummy → 09 で作った DB に対して。1 つのトランザクションで行い、最後に ROLLBACK する。
--   psql -v ON_ERROR_STOP=1 -d postgres -f 20261209_0003_complaint_cost_values_test.sql
-- C1 作業実績の異常: コスト = 数量 × 作業実績の単価(v_work_record_cost.unit_cost)。実績(estimated = false)
-- C2 ロットの異常: コスト = 数量 × ロットの単価(v_visiter_valuation.unit_value。NULL は 0)。推計(estimated = true)
-- C3 コストの合計 = 行ごとのコストの合計(NULL を除く)
\getenv db_test_svr DB_TEST_SVR
\connect :"db_test_svr"
SET search_path TO tests, public;

BEGIN;

DO $$
DECLARE
    adm uuid;
    wr uuid;
    c tests.trans_complaint;
    r record;
    v_unit numeric; v_lot uuid; v_lot_unit numeric;
    v_sum numeric; v_sum_rows numeric;
BEGIN
    SELECT info_staff_id INTO adm FROM tests.info_staff WHERE code = 'ADMIN' LIMIT 1;
    IF adm IS NULL THEN RAISE EXCEPTION '準備 担当者 ADMIN が無い(07_dummy)'; END IF;
    -- 作ったロットがあり、単価が出る(unit_cost が NULL でない)既存の作業実績を使う
    SELECT trans_work_record_id INTO wr FROM tests.v_work_record_cost WHERE unit_cost IS NOT NULL AND unit_cost > 0 ORDER BY trans_work_record_id LIMIT 1;
    IF wr IS NULL THEN RAISE EXCEPTION $$準備 単価の出る作業実績が無い(07_dummy)$$; END IF;

    -- C1
    c := tests.complaint_register(p_titles := '{"ja":"C1"}'::jsonb, p_occurred_at := TIMESTAMP '2026-12-01 13:00',
                                  p_work_record_id := wr, p_quantity := 2, p_staff_id := adm);
    SELECT unit_cost INTO v_unit FROM tests.v_work_record_cost WHERE trans_work_record_id = wr;
    IF v_unit IS NULL THEN RAISE EXCEPTION 'C1 準備 作業実績の単価が view に無い'; END IF;
    SELECT * INTO r FROM tests.v_complaint_kind_cost WHERE trans_complaint_id = c.trans_complaint_id AND trans_work_record_id = wr;
    IF r.complaint_kind_id IS NULL THEN RAISE EXCEPTION 'C1 異常の行が view に無い'; END IF;
    IF r.quantity <> 2 THEN RAISE EXCEPTION 'C1 数量が合わない(%)', r.quantity; END IF;
    IF r.cost_base <> round(2 * v_unit, 2) THEN RAISE EXCEPTION 'C1 コストが合わない(view %、期待 %)', r.cost_base, round(2 * v_unit, 2); END IF;
    IF r.estimated OR NOT r.has_cost THEN RAISE EXCEPTION 'C1 実績のはずが推計・コストなし(estimated %, has_cost %)', r.estimated, r.has_cost; END IF;
    RAISE NOTICE 'C1 ok(単価 %、コスト %)', v_unit, r.cost_base;

    -- C2
    SELECT v.trans_visiter_id INTO v_lot FROM tests.trans_visiter AS v WHERE v.remove IS FALSE AND v.quantity >= 1 LIMIT 1;
    IF v_lot IS NULL THEN RAISE EXCEPTION '準備 ロットが無い(07_dummy)'; END IF;
    c := tests.complaint_register(p_titles := '{"ja":"C2"}'::jsonb, p_occurred_at := TIMESTAMP '2026-12-01 14:00',
                                  p_visiter_id := v_lot, p_quantity := 3, p_staff_id := adm);
    SELECT COALESCE(unit_value, 0) INTO v_lot_unit FROM tests.v_visiter_valuation WHERE trans_visiter_id = v_lot;
    SELECT * INTO r FROM tests.v_complaint_kind_cost WHERE trans_complaint_id = c.trans_complaint_id AND trans_visiter_id = v_lot;
    IF r.complaint_kind_id IS NULL THEN RAISE EXCEPTION 'C2 異常の行が view に無い'; END IF;
    IF r.cost_base <> round(3 * COALESCE(v_lot_unit, 0), 2) THEN RAISE EXCEPTION 'C2 コストが合わない(view %、期待 %)', r.cost_base, round(3 * COALESCE(v_lot_unit, 0), 2); END IF;
    IF NOT r.estimated THEN RAISE EXCEPTION 'C2 ロットの異常は推計のはず'; END IF;
    RAISE NOTICE 'C2 ok(単価 %、コスト %)', v_lot_unit, r.cost_base;

    -- C3
    SELECT COALESCE(SUM(cost_base), 0), COALESCE(SUM(cost_base) FILTER (WHERE has_cost), 0) INTO v_sum, v_sum_rows FROM tests.v_complaint_kind_cost;
    IF v_sum <> v_sum_rows THEN RAISE EXCEPTION 'C3 コストの合計が合わない(% / %)', v_sum, v_sum_rows; END IF;
    RAISE NOTICE 'C3 ok';
END $$;

ROLLBACK;

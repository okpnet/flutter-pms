-- 20261228_0004 v_inventory_request の SQL テスト(V1〜V4)
-- V1 有効な引当予約と同じ件数(論理削除は出ない) / V2 購買引当: from_purchase・発注明細・品目 / V3 生産引当: from_production・作業指示 / V4 引当実績があると applied
-- 実行: 06 → 07_dummy → 09 で作った DB に対して。トランザクション内で行い、最後に ROLLBACK する。
\getenv db_test_svr DB_TEST_SVR
\connect :"db_test_svr"
SET search_path TO tests, public;

BEGIN;
DO $$
DECLARE
    v_staff uuid; v_sh uuid; v_rp uuid; v_item uuid; v_pd uuid; v_wp uuid; v_vis uuid;
    v_pr uuid; v_wr uuid; v_a uuid; v_b uuid; v_c uuid; v_n integer; r record;
BEGIN
    SELECT s.info_staff_id INTO v_staff FROM info_staff AS s WHERE upper(s.code) = 'ADMIN' AND s.remove IS FALSE LIMIT 1;
    SELECT h.history_id INTO v_sh FROM history_info_staff AS h WHERE h.info_staff_id = v_staff ORDER BY h.revision DESC LIMIT 1;
    SELECT rp.trans_resource_plan_id, rp.item_id INTO v_rp, v_item FROM trans_resource_plan AS rp WHERE rp.remove IS FALSE LIMIT 1;
    SELECT pd.trans_purchase_detail_id INTO v_pd FROM trans_purchase_detail AS pd WHERE pd.remove IS FALSE LIMIT 1;
    SELECT w.trans_work_plan_id INTO v_wp FROM trans_work_plan AS w WHERE w.remove IS FALSE LIMIT 1;
    SELECT t.trans_visiter_id INTO v_vis FROM trans_visiter AS t WHERE t.remove IS FALSE LIMIT 1;
    IF v_staff IS NULL OR v_sh IS NULL OR v_rp IS NULL OR v_pd IS NULL OR v_wp IS NULL OR v_vis IS NULL THEN
        RAISE EXCEPTION '前提のダミーが無い';
    END IF;

    INSERT INTO trans_purchase_rez (trans_purchase_detail_id) VALUES (v_pd) RETURNING trans_purchase_rez_id INTO v_pr;
    INSERT INTO trans_product_rez (trans_work_plan_id) VALUES (v_wp) RETURNING trans_product_rez_id INTO v_wr;
    INSERT INTO trans_inventory_request (trans_visiter_id, trans_purchase_rez_id, quantity, staff_history_id, staff_id, trans_resource_plan_id)
    VALUES (v_vis, v_pr, 3, v_sh, v_staff, v_rp) RETURNING trans_inventory_request_id INTO v_a;
    INSERT INTO trans_inventory_request (trans_visiter_id, trans_product_rez_id, quantity, staff_history_id, staff_id, trans_resource_plan_id)
    VALUES (v_vis, v_wr, 2, v_sh, v_staff, v_rp) RETURNING trans_inventory_request_id INTO v_b;
    INSERT INTO trans_inventory_request (trans_visiter_id, quantity, staff_history_id, staff_id, trans_resource_plan_id, remove)
    VALUES (v_vis, 1, v_sh, v_staff, v_rp, true) RETURNING trans_inventory_request_id INTO v_c;

    -- V1
    SELECT count(*) INTO v_n FROM v_inventory_request;
    IF v_n <> (SELECT count(*) FROM trans_inventory_request WHERE remove IS FALSE) THEN RAISE EXCEPTION 'V1 件数が合わない'; END IF;
    IF EXISTS (SELECT 1 FROM v_inventory_request WHERE trans_inventory_request_id = v_c) THEN RAISE EXCEPTION 'V1 論理削除が出ている'; END IF;
    -- V2
    SELECT * INTO r FROM v_inventory_request WHERE trans_inventory_request_id = v_a;
    IF NOT (r.from_purchase AND NOT r.from_production AND r.trans_purchase_detail_id = v_pd AND r.trans_work_plan_id IS NULL
            AND r.item_id = v_item AND r.quantity = 3 AND r.symbol <> '' AND r.visiter_symbol IS NOT NULL AND NOT r.applied) THEN
        RAISE EXCEPTION 'V2 購買引当の列が違う: %', r;
    END IF;
    -- V3
    SELECT * INTO r FROM v_inventory_request WHERE trans_inventory_request_id = v_b;
    IF NOT (r.from_production AND NOT r.from_purchase AND r.trans_work_plan_id = v_wp AND r.trans_purchase_detail_id IS NULL) THEN
        RAISE EXCEPTION 'V3 生産引当の列が違う: %', r;
    END IF;
    -- V4
    INSERT INTO trans_inventory_apply (trans_inventory_request_id, staff_history_id, staff_id) VALUES (v_a, v_sh, v_staff);
    IF NOT (SELECT applied FROM v_inventory_request WHERE trans_inventory_request_id = v_a) THEN RAISE EXCEPTION 'V4 applied が立たない'; END IF;
    IF (SELECT applied FROM v_inventory_request WHERE trans_inventory_request_id = v_b) THEN RAISE EXCEPTION 'V4 別の予約まで applied'; END IF;
END $$;
ROLLBACK;

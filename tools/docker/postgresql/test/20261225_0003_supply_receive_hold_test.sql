-- 20261225_0003 顧客支給の 2 段階の受入 supply_receive_hold・supply_inspect の SQL テスト(R1〜R8)
-- 実行: 06 → 07_dummy → 09 で作った DB に対して。1 つのトランザクションで行い、最後に ROLLBACK する。
--   psql -v ON_ERROR_STOP=1 -d postgres -f 20261225_0003_supply_receive_hold_test.sql
-- R1 受入は仮止めで入庫し、支給明細につながる(未受入が減る・検品待ちに出る・顧客の所有)
-- R2 全部合格: 仮止めが外れる(検品待ちから消え、異常は出ない)
-- R3 一部合格: 不合格の分が別のロットに分かれ、合格の方(元のロット)だけ仮止めが外れる。残りは支給異常になり、仮止めのまま(検品待ちから消える)
-- R4 全部不合格: 異常が登録され、仮止めのまま
-- R5 受入の引数・状態の誤り(超過・0 以下・コンテナ無し・明細無し・担当者無し・渡す支給・取り消し済み)
-- R6 検品の誤り(ロット無し OPR01・検品待ちでない OPR03・合格が範囲外 OPR02・理由無し OPR02)
-- R7 未受入の合計が変わらない(受入 → 検品で、つないだ数量は増減しない)
-- R8 一般ユーザーが実行できる(権限)
\getenv db_test_svr DB_TEST_SVR
\connect :"db_test_svr"
SET search_path TO tests, public;

BEGIN;

CREATE OR REPLACE FUNCTION pg_temp.fails_with(p_sql text, p_code text) RETURNS boolean AS $$
BEGIN
    EXECUTE p_sql;
    RETURN false;
EXCEPTION WHEN OTHERS THEN
    RETURN SQLSTATE = p_code;
END $$ LANGUAGE plpgsql;

DO $$
DECLARE
    v_staff uuid; v_od tests.trans_order_detail; v_o tests.trans_order; v_c uuid;
    v_sup tests.trans_supply; v_det tests.trans_supply_detail; v_b tests.v_supply_detail_balance;
    v_lot1 tests.trans_visiter; v_lot2 tests.trans_visiter; v_lot3 tests.trans_visiter; v_out record;
    v_owner uuid; v_n integer; v_role text; v_rel boolean; v_q numeric; v_sup2 tests.trans_supply; v_det2 tests.trans_supply_detail;
BEGIN
    SELECT info_staff_id INTO v_staff FROM tests.history_info_staff ORDER BY update_at LIMIT 1;
    SELECT d.* INTO v_od FROM tests.trans_order_detail AS d WHERE d.remove IS FALSE ORDER BY d.trans_order_detail_id LIMIT 1;
    SELECT * INTO v_o FROM tests.trans_order WHERE trans_order_id = v_od.trans_order_id;
    SELECT trans_container_id INTO v_c FROM tests.trans_container WHERE remove IS FALSE ORDER BY trans_container_id LIMIT 1;
    v_sup := tests.supply_register(v_o.stakeholder_id, true, true, false,
        jsonb_build_array(jsonb_build_object('item_id', v_od.item_id, 'quantity', 100, 'order_detail_id', v_od.trans_order_detail_id)),
        v_o.trans_order_id, NULL, NULL, NULL, NULL, NULL, NULL, v_staff);
    SELECT * INTO v_det FROM tests.trans_supply_detail WHERE trans_supply_id = v_sup.trans_supply_id;

    -- R1 受入 40(仮止め)
    v_lot1 := tests.supply_receive_hold(v_det.trans_supply_detail_id, 40, v_c, v_staff);
    ASSERT v_lot1.release IS FALSE, 'R1 仮止め';
    SELECT * INTO v_b FROM tests.v_supply_detail_balance WHERE trans_supply_detail_id = v_det.trans_supply_detail_id;
    ASSERT v_b.linked_lot_quantity = 40 AND v_b.remaining_quantity = 60, 'R1 未受入';
    ASSERT EXISTS (SELECT 1 FROM tests.v_supply_inspectable WHERE trans_visiter_id = v_lot1.trans_visiter_id AND quantity = 40
                   AND trans_supply_detail_id = v_det.trans_supply_detail_id AND trans_order_detail_id = v_od.trans_order_detail_id), 'R1 検品待ち';
    SELECT owner_stakeholder_id INTO v_owner FROM tests.trans_visiter_owner WHERE trans_visiter_id = v_lot1.trans_visiter_id;
    ASSERT v_owner = v_o.stakeholder_id, 'R1 顧客の所有';

    -- R2 全部合格
    SELECT * INTO v_out FROM tests.supply_inspect(v_lot1.trans_visiter_id, 40, NULL, v_staff);
    ASSERT v_out.pass_visiter_id = v_lot1.trans_visiter_id AND v_out.fail_visiter_id IS NULL AND v_out.complaint_id IS NULL, 'R2 戻り値';
    SELECT release INTO v_rel FROM tests.trans_visiter WHERE trans_visiter_id = v_lot1.trans_visiter_id;
    ASSERT v_rel IS TRUE, 'R2 仮止めが外れる';
    ASSERT NOT EXISTS (SELECT 1 FROM tests.v_supply_inspectable WHERE trans_visiter_id = v_lot1.trans_visiter_id), 'R2 検品待ちから消える';

    -- R3 一部合格(受入 30 → 合格 20・不合格 10)
    v_lot2 := tests.supply_receive_hold(v_det.trans_supply_detail_id, 30, v_c, v_staff);
    SELECT * INTO v_out FROM tests.supply_inspect(v_lot2.trans_visiter_id, 20, '異物', v_staff);
    ASSERT v_out.pass_visiter_id = v_lot2.trans_visiter_id, 'R3 合格は元のロット';
    ASSERT v_out.fail_visiter_id IS NOT NULL AND v_out.fail_visiter_id <> v_lot2.trans_visiter_id AND v_out.complaint_id IS NOT NULL, 'R3 不合格は分かれたロット';
    SELECT release INTO v_rel FROM tests.trans_visiter WHERE trans_visiter_id = v_out.pass_visiter_id;
    ASSERT v_rel IS TRUE, 'R3 合格の仮止めが外れる';
    SELECT release INTO v_rel FROM tests.trans_visiter WHERE trans_visiter_id = v_out.fail_visiter_id;
    ASSERT v_rel IS FALSE, 'R3 不合格は仮止めのまま';
    SELECT quantity INTO v_q FROM tests.v_visiter_valuation WHERE trans_visiter_id = v_out.pass_visiter_id;
    ASSERT v_q = 20, 'R3 合格のロットの数量';
    SELECT quantity INTO v_q FROM tests.v_visiter_valuation WHERE trans_visiter_id = v_out.fail_visiter_id;
    ASSERT v_q = 10, 'R3 不合格のロットの数量';
    ASSERT (SELECT count(*) FROM tests.trans_complaint_supply WHERE trans_complaint_id = v_out.complaint_id AND quantity = 10) = 1, 'R3 支給異常';
    ASSERT NOT EXISTS (SELECT 1 FROM tests.v_supply_inspectable WHERE trans_visiter_id IN (v_out.pass_visiter_id, v_out.fail_visiter_id)), 'R3 検品待ちから消える';
    SELECT owner_stakeholder_id INTO v_owner FROM tests.trans_visiter_owner WHERE trans_visiter_id = v_out.pass_visiter_id;
    ASSERT v_owner = v_o.stakeholder_id, 'R3 合格のロットは顧客の所有';
    SELECT owner_stakeholder_id INTO v_owner FROM tests.trans_visiter_owner WHERE trans_visiter_id = v_out.fail_visiter_id;
    ASSERT v_owner = v_o.stakeholder_id, 'R3 分けた不合格のロットも顧客の所有';

    -- R4 全部不合格
    v_lot3 := tests.supply_receive_hold(v_det.trans_supply_detail_id, 5, v_c, v_staff);
    SELECT * INTO v_out FROM tests.supply_inspect(v_lot3.trans_visiter_id, 0, '破損', v_staff);
    ASSERT v_out.pass_visiter_id IS NULL AND v_out.fail_visiter_id = v_lot3.trans_visiter_id AND v_out.complaint_id IS NOT NULL, 'R4 戻り値';
    SELECT release INTO v_rel FROM tests.trans_visiter WHERE trans_visiter_id = v_lot3.trans_visiter_id;
    ASSERT v_rel IS FALSE, 'R4 仮止めのまま';

    -- R7 つないだ数量は 40 + 30 + 5 = 75 のまま
    SELECT * INTO v_b FROM tests.v_supply_detail_balance WHERE trans_supply_detail_id = v_det.trans_supply_detail_id;
    ASSERT v_b.linked_lot_quantity = 75 AND v_b.remaining_quantity = 25, 'R7 未受入';

    -- R5 受入の誤り
    ASSERT pg_temp.fails_with(format('SELECT * FROM tests.supply_receive_hold(%L, 26, %L, %L)', v_det.trans_supply_detail_id, v_c, v_staff), 'OPR02'), 'R5 超過';
    ASSERT pg_temp.fails_with(format('SELECT * FROM tests.supply_receive_hold(%L, 0, %L, %L)', v_det.trans_supply_detail_id, v_c, v_staff), 'OPR02'), 'R5 0';
    ASSERT pg_temp.fails_with(format('SELECT * FROM tests.supply_receive_hold(%L, 1, NULL, %L)', v_det.trans_supply_detail_id, v_staff), 'OPR02'), 'R5 コンテナ無し';
    ASSERT pg_temp.fails_with(format('SELECT * FROM tests.supply_receive_hold(%L, 1, %L, %L)', gen_random_uuid(), v_c, v_staff), 'OPR01'), 'R5 明細無し';
    ASSERT pg_temp.fails_with(format('SELECT * FROM tests.supply_receive_hold(%L, 1, %L, %L)', v_det.trans_supply_detail_id, v_c, gen_random_uuid()), 'OPR00'), 'R5 担当者';
    v_sup2 := tests.supply_register(v_o.stakeholder_id, false, false, false,
        jsonb_build_array(jsonb_build_object('item_id', v_od.item_id, 'quantity', 5, 'order_detail_id', v_od.trans_order_detail_id)),
        v_o.trans_order_id, NULL, NULL, NULL, NULL, NULL, NULL, v_staff);
    SELECT * INTO v_det2 FROM tests.trans_supply_detail WHERE trans_supply_id = v_sup2.trans_supply_id;
    ASSERT pg_temp.fails_with(format('SELECT * FROM tests.supply_receive_hold(%L, 1, %L, %L)', v_det2.trans_supply_detail_id, v_c, v_staff), 'OPR03'), 'R5 渡す支給';

    -- R6 検品の誤り
    v_lot1 := tests.supply_receive_hold(v_det.trans_supply_detail_id, 10, v_c, v_staff);
    ASSERT pg_temp.fails_with(format('SELECT * FROM tests.supply_inspect(%L, 5, NULL, %L)', gen_random_uuid(), v_staff), 'OPR01'), 'R6 ロット無し';
    ASSERT pg_temp.fails_with(format('SELECT * FROM tests.supply_inspect(%L, 11, ''x'', %L)', v_lot1.trans_visiter_id, v_staff), 'OPR02'), 'R6 合格が多い';
    ASSERT pg_temp.fails_with(format('SELECT * FROM tests.supply_inspect(%L, -1, ''x'', %L)', v_lot1.trans_visiter_id, v_staff), 'OPR02'), 'R6 合格が負';
    ASSERT pg_temp.fails_with(format('SELECT * FROM tests.supply_inspect(%L, 5, NULL, %L)', v_lot1.trans_visiter_id, v_staff), 'OPR02'), 'R6 理由無し';
    ASSERT pg_temp.fails_with(format('SELECT * FROM tests.supply_inspect(%L, 10, NULL, %L)', v_lot1.trans_visiter_id, gen_random_uuid()), 'OPR00'), 'R6 担当者';
    SELECT count(*) INTO v_n FROM tests.trans_visiter;
    PERFORM tests.supply_inspect(v_lot1.trans_visiter_id, 10, NULL, v_staff);
    ASSERT pg_temp.fails_with(format('SELECT * FROM tests.supply_inspect(%L, 10, NULL, %L)', v_lot1.trans_visiter_id, v_staff), 'OPR03'), 'R6 検品済み';
    ASSERT pg_temp.fails_with(format('SELECT * FROM tests.supply_inspect(%L, 0, ''x'', %L)', v_lot3.trans_visiter_id, v_staff), 'OPR03'), 'R6 異常のあるロット';
    ASSERT (SELECT count(*) FROM tests.trans_visiter) = v_n, 'R6 失敗でロットが増えない';

    -- R8 権限
    SELECT r.rolname INTO v_role FROM pg_roles AS r WHERE pg_has_role(r.oid, 'pms_user', 'member') AND r.rolname <> 'pms_user' AND r.rolcanlogin LIMIT 1;
    IF v_role IS NULL THEN RAISE NOTICE 'R8 権限はスキップ(pms_user のメンバーが無い)';
    ELSE
        ASSERT has_function_privilege(v_role, 'tests.supply_receive_hold(uuid, numeric, uuid, uuid, uuid, varchar)', 'EXECUTE'), 'R8 受入';
        ASSERT has_function_privilege(v_role, 'tests.supply_inspect(uuid, numeric, varchar, uuid, varchar)', 'EXECUTE'), 'R8 検品';
    END IF;
    RAISE NOTICE 'R1〜R8 OK';
END $$;

ROLLBACK;

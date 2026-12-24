-- 20261225_0002 顧客支給の受入・検品 supply_receive の SQL テスト(R1〜R7)
-- 実行: 06 → 07_dummy → 09 で作った DB に対して。1 つのトランザクションで行い、最後に ROLLBACK する。
--   psql -v ON_ERROR_STOP=1 -d postgres -f 20261225_0002_supply_receive_test.sql
-- R1 合格を入庫でき、支給明細につながる(未受入が減り、今の数量が増える。ロットは顧客の所有)
-- R2 不合格は、支給異常・仮止めのロットになり、支給明細につながる(未受入が減る)
-- R3 未受入を超える数量・0 以下・コンテナ/理由が無いは OPR02
-- R4 支給明細が無い OPR01・担当者が無い OPR00
-- R5 受け取らない支給(渡す支給)は OPR03
-- R6 取り消し済みの支給明細は OPR01
-- R7 失敗したとき、ロットが増えない・一般ユーザーが実行できる(権限)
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
    v_sup tests.trans_supply; v_det tests.trans_supply_detail; v_out record; v_b tests.v_supply_detail_balance;
    v_out2 tests.trans_supply; v_det2 tests.trans_supply_detail; v_n integer; v_n1 integer; v_role text;
    v_owner uuid; v_held boolean; v_cs integer;
BEGIN
    SELECT info_staff_id INTO v_staff FROM tests.history_info_staff ORDER BY update_at LIMIT 1;
    SELECT d.* INTO v_od FROM tests.trans_order_detail AS d WHERE d.remove IS FALSE ORDER BY d.trans_order_detail_id LIMIT 1;
    SELECT * INTO v_o FROM tests.trans_order WHERE trans_order_id = v_od.trans_order_id;
    SELECT trans_container_id INTO v_c FROM tests.trans_container WHERE remove IS FALSE ORDER BY trans_container_id LIMIT 1;
    -- 顧客支給の予定 100(受け取り・相手先の所有)
    v_sup := tests.supply_register(v_o.stakeholder_id, true, true, false,
        jsonb_build_array(jsonb_build_object('item_id', v_od.item_id, 'quantity', 100, 'order_detail_id', v_od.trans_order_detail_id)),
        v_o.trans_order_id, NULL, NULL, NULL, NULL, NULL, NULL, v_staff);
    SELECT * INTO v_det FROM tests.trans_supply_detail WHERE trans_supply_id = v_sup.trans_supply_id;
    SELECT count(*) INTO v_n FROM tests.trans_visiter;

    -- R1 合格 60
    SELECT * INTO v_out FROM tests.supply_receive(v_det.trans_supply_detail_id, 60, v_c, 0, NULL, NULL, v_staff);
    ASSERT v_out.pass_visiter_id IS NOT NULL AND v_out.fail_visiter_id IS NULL AND v_out.complaint_id IS NULL, 'R1 戻り値';
    SELECT * INTO v_b FROM tests.v_supply_detail_balance WHERE trans_supply_detail_id = v_det.trans_supply_detail_id;
    ASSERT v_b.linked_lot_quantity = 60 AND v_b.remaining_quantity = 40 AND v_b.current_quantity = 60, 'R1 未受入・今の数量';
    SELECT owner_stakeholder_id INTO v_owner FROM tests.trans_visiter_owner WHERE trans_visiter_id = v_out.pass_visiter_id;
    ASSERT v_owner = v_o.stakeholder_id, 'R1 顧客の所有';

    -- R2 不合格 10(合格 0)
    SELECT * INTO v_out FROM tests.supply_receive(v_det.trans_supply_detail_id, 0, NULL, 10, v_c, '小麦粉に異物', v_staff);
    ASSERT v_out.pass_visiter_id IS NULL AND v_out.fail_visiter_id IS NOT NULL AND v_out.complaint_id IS NOT NULL, 'R2 戻り値';
    SELECT release IS FALSE INTO v_held FROM tests.trans_visiter WHERE trans_visiter_id = v_out.fail_visiter_id;
    ASSERT v_held, 'R2 仮止め';
    SELECT count(*) INTO v_cs FROM tests.trans_complaint_supply WHERE trans_complaint_id = v_out.complaint_id AND trans_supply_detail_id = v_det.trans_supply_detail_id AND quantity = 10;
    ASSERT v_cs = 1, 'R2 支給異常';
    SELECT * INTO v_b FROM tests.v_supply_detail_balance WHERE trans_supply_detail_id = v_det.trans_supply_detail_id;
    ASSERT v_b.remaining_quantity = 30, 'R2 未受入';
    SELECT count(*) INTO v_n1 FROM tests.trans_visiter;
    ASSERT v_n1 = v_n + 2, 'R2 ロット 2 件';

    -- R3
    ASSERT pg_temp.fails_with(format('SELECT * FROM tests.supply_receive(%L, 31, %L, 0, NULL, NULL, %L)', v_det.trans_supply_detail_id, v_c, v_staff), 'OPR02'), 'R3 超過';
    ASSERT pg_temp.fails_with(format('SELECT * FROM tests.supply_receive(%L, 0, %L, 0, NULL, NULL, %L)', v_det.trans_supply_detail_id, v_c, v_staff), 'OPR02'), 'R3 0';
    ASSERT pg_temp.fails_with(format('SELECT * FROM tests.supply_receive(%L, 1, NULL, 0, NULL, NULL, %L)', v_det.trans_supply_detail_id, v_staff), 'OPR02'), 'R3 コンテナ無し';
    ASSERT pg_temp.fails_with(format('SELECT * FROM tests.supply_receive(%L, 0, NULL, 1, %L, NULL, %L)', v_det.trans_supply_detail_id, v_c, v_staff), 'OPR02'), 'R3 理由無し';

    -- R4
    ASSERT pg_temp.fails_with(format('SELECT * FROM tests.supply_receive(%L, 1, %L, 0, NULL, NULL, %L)', gen_random_uuid(), v_c, v_staff), 'OPR01'), 'R4 無い';
    ASSERT pg_temp.fails_with(format('SELECT * FROM tests.supply_receive(%L, 1, %L, 0, NULL, NULL, %L)', v_det.trans_supply_detail_id, v_c, gen_random_uuid()), 'OPR00'), 'R4 担当者';

    -- R5 渡す支給(receive = false)
    v_out2 := tests.supply_register(v_o.stakeholder_id, false, false, false,
        jsonb_build_array(jsonb_build_object('item_id', v_od.item_id, 'quantity', 5, 'order_detail_id', v_od.trans_order_detail_id)),
        v_o.trans_order_id, NULL, NULL, NULL, NULL, NULL, NULL, v_staff);
    SELECT * INTO v_det2 FROM tests.trans_supply_detail WHERE trans_supply_id = v_out2.trans_supply_id;
    ASSERT pg_temp.fails_with(format('SELECT * FROM tests.supply_receive(%L, 1, %L, 0, NULL, NULL, %L)', v_det2.trans_supply_detail_id, v_c, v_staff), 'OPR03'), 'R5 渡す支給';

    -- R6 取り消し済みの明細
    UPDATE tests.trans_supply_detail SET remove = TRUE WHERE trans_supply_detail_id = v_det.trans_supply_detail_id;
    ASSERT pg_temp.fails_with(format('SELECT * FROM tests.supply_receive(%L, 1, %L, 0, NULL, NULL, %L)', v_det.trans_supply_detail_id, v_c, v_staff), 'OPR01'), 'R6 取り消し';

    -- R7 失敗でロットが増えない
    SELECT count(*) INTO v_n FROM tests.trans_visiter;
    ASSERT v_n = v_n1, 'R7 ロット数';

    SELECT r.rolname INTO v_role FROM pg_roles AS r WHERE pg_has_role(r.oid, 'pms_user', 'member') AND r.rolname <> 'pms_user' AND r.rolcanlogin LIMIT 1;
    IF v_role IS NULL THEN RAISE NOTICE 'R7 権限はスキップ(pms_user のメンバーが無い)';
    ELSE ASSERT has_function_privilege(v_role, 'tests.supply_receive(uuid, numeric, uuid, numeric, uuid, varchar, uuid, uuid, varchar)', 'EXECUTE'), 'R7 実行権限'; END IF;
    RAISE NOTICE 'R1〜R7 OK';
END $$;

ROLLBACK;

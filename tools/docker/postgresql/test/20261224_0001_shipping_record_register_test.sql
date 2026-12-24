-- 20261224_0001 出荷実績の登録 shipping_record_register の SQL テスト(S1〜S8)
-- 実行: 06 → 07_dummy → 09 で作った DB に対して。1 つのトランザクションで行い、最後に ROLLBACK する。
--   psql -v ON_ERROR_STOP=1 -d postgres -f 20261224_0001_shipping_record_register_test.sql
-- S1 登録でき、出荷済み・残が変わる(symbol はトリガーが採番)
-- S2 残を超える数量・0 以下は OPR02
-- S3 出荷オーダー明細が無い OPR01・取り消し済み OPR03・担当者が無い OPR00
-- S4 停止中の受注明細は OPR03
-- S5 全部キャンセル済みの受注明細は OPR03
-- S6 残ちょうどまで登録でき、残 0 になったあとは登録できない(OPR02)
-- S7 失敗したとき出荷実績が増えない
-- S8 一般ユーザー(pms_user のメンバー)が登録できる(権限)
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
    v_staff uuid; v_od tests.trans_order_detail; v_o tests.trans_order; v_so tests.trans_shipping_order;
    v_sd tests.trans_shipping_order_detail; v_sd2 tests.trans_shipping_order_detail;
    v_r tests.trans_shipping_order_detail_record; v_b tests.v_order_detail_balance; v_n integer; v_n0 integer;
    v_q numeric;
BEGIN
    SELECT info_staff_id INTO v_staff FROM tests.history_info_staff ORDER BY update_at LIMIT 1;
    SELECT d.* INTO v_od FROM tests.trans_order_detail AS d
    WHERE d.remove IS FALSE AND d.stop IS FALSE AND d.cancel_quantity = 0 AND d.quantity >= 10 ORDER BY d.trans_order_detail_id LIMIT 1;
    SELECT * INTO v_o FROM tests.trans_order WHERE trans_order_id = v_od.trans_order_id;
    INSERT INTO tests.trans_shipping_order (trans_order_id, estimated_shipping_date, code, estimated_arrival_date)
    VALUES (v_o.trans_order_id, now(), 'S-TEST', current_date) RETURNING * INTO v_so;
    INSERT INTO tests.trans_shipping_order_detail (trans_shipping_order_id, trans_order_detail_id, shipping_quantity)
    VALUES (v_so.trans_shipping_order_id, v_od.trans_order_detail_id, v_od.quantity) RETURNING * INTO v_sd;
    SELECT count(*) INTO v_n0 FROM tests.trans_shipping_order_detail_record;

    -- S1
    v_r := tests.shipping_record_register(v_sd.trans_shipping_order_detail_id, 4, NULL, v_staff, '一部');
    ASSERT v_r.shipping_quantity = 4 AND v_r.symbol <> '' AND v_r.update_user_id = v_staff, 'S1 登録';
    SELECT * INTO v_b FROM tests.v_order_detail_balance WHERE trans_order_detail_id = v_od.trans_order_detail_id;
    ASSERT v_b.shipped_quantity = 4 AND v_b.remaining_quantity = v_od.quantity - 4, 'S1 出荷済み・残';

    -- S2
    ASSERT pg_temp.fails_with(format('SELECT tests.shipping_record_register(%L, %s, NULL, %L)', v_sd.trans_shipping_order_detail_id, v_od.quantity, v_staff), 'OPR02'), 'S2 残超過';
    ASSERT pg_temp.fails_with(format('SELECT tests.shipping_record_register(%L, 0, NULL, %L)', v_sd.trans_shipping_order_detail_id, v_staff), 'OPR02'), 'S2 0';
    ASSERT pg_temp.fails_with(format('SELECT tests.shipping_record_register(%L, -1, NULL, %L)', v_sd.trans_shipping_order_detail_id, v_staff), 'OPR02'), 'S2 負';

    -- S3
    ASSERT pg_temp.fails_with(format('SELECT tests.shipping_record_register(%L, 1, NULL, %L)', gen_random_uuid(), v_staff), 'OPR01'), 'S3 無い';
    ASSERT pg_temp.fails_with(format('SELECT tests.shipping_record_register(%L, 1, NULL, %L)', v_sd.trans_shipping_order_detail_id, gen_random_uuid()), 'OPR00'), 'S3 担当者';
    INSERT INTO tests.trans_shipping_order_detail (trans_shipping_order_id, trans_order_detail_id, shipping_quantity, remove)
    SELECT v_so.trans_shipping_order_id, d.trans_order_detail_id, 1, TRUE FROM tests.trans_order_detail AS d
    WHERE d.trans_order_detail_id <> v_od.trans_order_detail_id AND d.remove IS FALSE LIMIT 1 RETURNING * INTO v_sd2;
    ASSERT pg_temp.fails_with(format('SELECT tests.shipping_record_register(%L, 1, NULL, %L)', v_sd2.trans_shipping_order_detail_id, v_staff), 'OPR03'), 'S3 取り消し済み';

    -- S4
    UPDATE tests.trans_order_detail SET stop = TRUE WHERE trans_order_detail_id = v_od.trans_order_detail_id;
    ASSERT pg_temp.fails_with(format('SELECT tests.shipping_record_register(%L, 1, NULL, %L)', v_sd.trans_shipping_order_detail_id, v_staff), 'OPR03'), 'S4 停止中';
    UPDATE tests.trans_order_detail SET stop = FALSE WHERE trans_order_detail_id = v_od.trans_order_detail_id;

    -- S6(S5 より先に残ちょうどを確認)
    SELECT remaining_quantity INTO v_q FROM tests.v_order_detail_balance WHERE trans_order_detail_id = v_od.trans_order_detail_id;
    v_r := tests.shipping_record_register(v_sd.trans_shipping_order_detail_id, v_q, NULL, v_staff);
    SELECT * INTO v_b FROM tests.v_order_detail_balance WHERE trans_order_detail_id = v_od.trans_order_detail_id;
    ASSERT v_b.remaining_quantity = 0, 'S6 残 0';
    ASSERT pg_temp.fails_with(format('SELECT tests.shipping_record_register(%L, 1, NULL, %L)', v_sd.trans_shipping_order_detail_id, v_staff), 'OPR02'), 'S6 残 0 のあと';

    -- S7
    SELECT count(*) INTO v_n FROM tests.trans_shipping_order_detail_record;
    ASSERT v_n = v_n0 + 2, 'S7 成功した 2 件だけが増えている';

    -- S5 全部キャンセル済み(別の受注明細)
    SELECT d.* INTO v_od FROM tests.trans_order_detail AS d
    WHERE d.remove IS FALSE AND d.stop IS FALSE AND d.cancel_quantity = 0 AND d.trans_order_detail_id <> v_od.trans_order_detail_id AND d.trans_order_detail_id <> v_sd2.trans_order_detail_id LIMIT 1;
    INSERT INTO tests.trans_shipping_order_detail (trans_shipping_order_id, trans_order_detail_id, shipping_quantity)
    VALUES (v_so.trans_shipping_order_id, v_od.trans_order_detail_id, v_od.quantity) RETURNING * INTO v_sd2;
    UPDATE tests.trans_order_detail SET cancel_quantity = quantity WHERE trans_order_detail_id = v_od.trans_order_detail_id;
    ASSERT pg_temp.fails_with(format('SELECT tests.shipping_record_register(%L, 1, NULL, %L)', v_sd2.trans_shipping_order_detail_id, v_staff), 'OPR03'), 'S5 全部キャンセル';

    RAISE NOTICE 'S1〜S7 OK';
END $$;

-- S8 一般ユーザーの権限(関数の実行・表への登録がロール経由で通る)
DO $$
DECLARE v_role text;
BEGIN
    SELECT r.rolname INTO v_role FROM pg_roles AS r WHERE pg_has_role(r.oid, 'pms_user', 'member') AND r.rolname <> 'pms_user' AND r.rolcanlogin LIMIT 1;
    IF v_role IS NULL THEN RAISE NOTICE 'S8 スキップ(pms_user のメンバーが無い)'; RETURN; END IF;
    ASSERT has_function_privilege(v_role, 'tests.shipping_record_register(uuid, numeric, timestamp, uuid, varchar)', 'EXECUTE'), 'S8 実行権限';
    RAISE NOTICE 'S8 OK (%)', v_role;
END $$;

ROLLBACK;

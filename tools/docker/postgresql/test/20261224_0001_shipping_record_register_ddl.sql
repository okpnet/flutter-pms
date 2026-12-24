-- 20261224_0001 出荷実績の登録 shipping_record_register
-- 適用: psql -v ON_ERROR_STOP=1 -d <DB> -f 20261224_0001_shipping_record_register_ddl.sql (06 に取り込んだあとは不要)
SET search_path TO tests, public;

CREATE OR REPLACE FUNCTION tests.shipping_record_register(
    p_shipping_order_detail_id uuid,
    p_shipping_quantity numeric,
    p_shipping_date timestamp DEFAULT NULL,
    p_staff_id uuid DEFAULT NULL,
    p_remarks varchar DEFAULT NULL
) RETURNS tests.trans_shipping_order_detail_record AS $$
DECLARE
    v_st record; v_sd tests.trans_shipping_order_detail; v_bal record;
    v_row tests.trans_shipping_order_detail_record;
BEGIN
    SELECT * INTO v_st FROM tests.op_staff(p_staff_id);
    SELECT * INTO v_sd FROM tests.trans_shipping_order_detail
    WHERE trans_shipping_order_detail_id = p_shipping_order_detail_id FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION '出荷オーダー明細が見つかりません (%)', p_shipping_order_detail_id USING ERRCODE = 'OPR01';
    END IF;
    IF v_sd.remove IS TRUE THEN
        RAISE EXCEPTION '取り消し済みの出荷オーダー明細です' USING ERRCODE = 'OPR03';
    END IF;
    IF p_shipping_quantity IS NULL OR p_shipping_quantity <= 0 THEN
        RAISE EXCEPTION '出荷数量は 0 より大きくしてください: %', p_shipping_quantity USING ERRCODE = 'OPR02';
    END IF;
    -- 同じ受注明細への同時の登録を直列にする(残の判定の競合を防ぐ)
    PERFORM 1 FROM tests.trans_order_detail WHERE trans_order_detail_id = v_sd.trans_order_detail_id FOR UPDATE;
    SELECT * INTO v_bal FROM tests.v_order_detail_balance WHERE trans_order_detail_id = v_sd.trans_order_detail_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION '受注明細が見つかりません (%)', v_sd.trans_order_detail_id USING ERRCODE = 'OPR01';
    END IF;
    IF v_bal.stop IS TRUE THEN
        RAISE EXCEPTION '停止中の受注明細には出荷実績を登録できません' USING ERRCODE = 'OPR03';
    END IF;
    IF v_bal.cancel_closed IS TRUE THEN
        RAISE EXCEPTION '全部キャンセル済みの受注明細には出荷実績を登録できません' USING ERRCODE = 'OPR03';
    END IF;
    IF p_shipping_quantity > v_bal.remaining_quantity THEN
        RAISE EXCEPTION '出荷数量が受注明細の残(%)を超えています: %', v_bal.remaining_quantity, p_shipping_quantity
            USING ERRCODE = 'OPR02';
    END IF;
    INSERT INTO tests.trans_shipping_order_detail_record (
        trans_shipping_order_detail_id, shipping_date, shipping_quantity, remarks, update_user_id, update_user_history_id)
    VALUES (p_shipping_order_detail_id, COALESCE(p_shipping_date, now()), p_shipping_quantity, p_remarks,
        v_st.staff_id, v_st.staff_history_id)
    RETURNING * INTO v_row;
    RETURN v_row;
END
$$ LANGUAGE plpgsql VOLATILE;

COMMENT ON FUNCTION tests.shipping_record_register(uuid, numeric, timestamp, uuid, varchar) IS '出荷実績の登録(追記のみ)。出荷数量は 0 より大きく、受注明細の残(v_order_detail_balance.remaining_quantity)以下。停止中・全部キャンセル済み・取り消し済みの出荷オーダー明細は登録できない(1トランザクション)。戻り値は出荷明細実績';

-- 20261225_0003 顧客支給の 2 段階の受入(仮止めで受け入れ → あとで検品)
--   supply_receive_hold : 受け入れる(仮止めで入庫し、支給明細につなぐ)
--   supply_inspect      : 検品する(合格は仮止めを外す。残りは不合格 = 支給異常を登録して仮止めのまま)
--   v_supply_inspectable: 検品待ちのロット(仮止めで、支給明細につながり、異常がまだ無い)
-- 適用: psql -v ON_ERROR_STOP=1 -d <DB> -f 20261225_0003_supply_receive_hold_ddl.sql (06 に取り込んだあとは不要)
SET search_path TO tests, public;

CREATE OR REPLACE FUNCTION tests.supply_receive_hold(
    p_supply_detail_id uuid,
    p_qty numeric,
    p_container_id uuid,
    p_staff_id uuid DEFAULT NULL,
    p_location_id uuid DEFAULT NULL,
    p_remarks varchar DEFAULT NULL
) RETURNS tests.trans_visiter AS $$
DECLARE
    v_st record; v_det tests.trans_supply_detail; v_sup tests.trans_supply; v_bal record; v_lot tests.trans_visiter;
BEGIN
    SELECT * INTO v_st FROM tests.op_staff(p_staff_id);
    IF p_qty IS NULL OR p_qty <= 0 THEN
        RAISE EXCEPTION '受入の数量は 0 より大きくしてください (%)', p_qty USING ERRCODE = 'OPR02';
    END IF;
    IF p_container_id IS NULL THEN
        RAISE EXCEPTION '入庫先のコンテナを渡してください' USING ERRCODE = 'OPR02';
    END IF;
    SELECT * INTO v_det FROM tests.trans_supply_detail WHERE trans_supply_detail_id = p_supply_detail_id FOR UPDATE;
    IF NOT FOUND OR v_det.remove IS TRUE THEN
        RAISE EXCEPTION '支給明細が見つかりません (%)', p_supply_detail_id USING ERRCODE = 'OPR01';
    END IF;
    SELECT * INTO v_sup FROM tests.trans_supply WHERE trans_supply_id = v_det.trans_supply_id;
    IF v_sup.remove IS TRUE THEN
        RAISE EXCEPTION '取り消し済みの支給です' USING ERRCODE = 'OPR03';
    END IF;
    IF v_sup.receive IS NOT TRUE THEN
        RAISE EXCEPTION '受け取る支給(receive = true)ではありません' USING ERRCODE = 'OPR03';
    END IF;
    SELECT * INTO v_bal FROM tests.v_supply_detail_balance WHERE trans_supply_detail_id = p_supply_detail_id;
    IF p_qty > v_bal.remaining_quantity THEN
        RAISE EXCEPTION '支給の未受入(%)を超えています: %', v_bal.remaining_quantity, p_qty USING ERRCODE = 'OPR02';
    END IF;
    -- 仮止め(検品待ち)で入庫し、支給明細につなぐ(所有者はトリガーが、支給の boolean から決める)
    v_lot := tests.visiter_receive(p_container_id, p_qty, true, NULL, NULL, NULL, v_st.staff_id, p_location_id, NULL, p_remarks);
    INSERT INTO tests.trans_supply_visiter (trans_supply_detail_id, trans_visiter_id, update_user_id, update_user_history_id)
    VALUES (p_supply_detail_id, v_lot.trans_visiter_id, v_st.staff_id, v_st.staff_history_id);
    RETURN v_lot;
END
$$ LANGUAGE plpgsql VOLATILE;

COMMENT ON FUNCTION tests.supply_receive_hold(uuid, numeric, uuid, uuid, uuid, varchar) IS '顧客支給の受入(検品の前。1トランザクション)。受け取る支給(receive = true)の明細に対し、p_qty を仮止めでコンテナ(p_container_id)へ入庫し、支給明細につなぐ(未受入は減る。ロットは検品(supply_inspect)まで仮止め)。p_qty は未受入(v_supply_detail_balance.remaining_quantity)以内。errcode: OPR00 担当者 / OPR01 支給明細が無い / OPR02 数量・引数 / OPR03 取り消し済み・受け取る支給でない。入庫は VIS05・VIS06';

-- 検品待ちのロット: 仮止めで、受け取る支給の明細につながり、支給異常にまだつながっていない
CREATE OR REPLACE VIEW tests.v_supply_inspectable AS
SELECT
    vv.trans_visiter_id
    , vv.symbol
    , vv.item_id
    , vv.item_code
    , vv.quantity
    , sd.trans_supply_detail_id
    , sd.trans_order_detail_id
    , sd.trans_purchase_detail_id
FROM tests.v_visiter_valuation AS vv
INNER JOIN tests.trans_supply_visiter AS sv
    ON sv.trans_visiter_id = vv.trans_visiter_id AND sv.remove IS FALSE
INNER JOIN tests.trans_supply_detail AS sd
    ON sd.trans_supply_detail_id = sv.trans_supply_detail_id AND sd.remove IS FALSE
INNER JOIN tests.trans_supply AS sp
    ON sp.trans_supply_id = sd.trans_supply_id AND sp.remove IS FALSE AND sp.receive IS TRUE
WHERE vv.held
  AND NOT EXISTS (SELECT 1 FROM tests.trans_complaint_visiter AS cv
                  WHERE cv.trans_visiter_id = vv.trans_visiter_id AND cv.remove IS FALSE);

COMMENT ON VIEW tests.v_supply_inspectable IS '@primaryKey trans_visiter_id
@foreignKey (trans_visiter_id) references trans_visiter (trans_visiter_id)
@foreignKey (item_id) references mstr_item (mstr_item_id)
@foreignKey (trans_supply_detail_id) references trans_supply_detail (trans_supply_detail_id)
@foreignKey (trans_order_detail_id) references trans_order_detail (trans_order_detail_id)
検品待ちのロット(顧客支給の受入のあと、仮止めのまま、支給異常にまだつながっていない)。1 行 = ロット。検品は supply_inspect。';

CREATE OR REPLACE FUNCTION tests.supply_inspect(
    p_visiter_id uuid,
    p_pass_qty numeric,
    p_reason varchar DEFAULT NULL,
    p_staff_id uuid DEFAULT NULL,
    p_remarks varchar DEFAULT NULL
) RETURNS TABLE (
    pass_visiter_id uuid,       -- 合格のロット(仮止めを外した。合格 0 のときは NULL)
    fail_visiter_id uuid,       -- 不合格のロット(仮止めのまま。不合格 0 のときは NULL)
    complaint_id uuid           -- 登録した支給異常(不合格 0 のときは NULL)
) AS $$
DECLARE
    v_st record; v_lot record; v_pass numeric := COALESCE(p_pass_qty, 0); v_fail numeric;
    v_row tests.trans_visiter; v_new tests.trans_visiter; v_fail_lot uuid;
    v_title uuid; v_text uuid; v_complaint uuid;
BEGIN
    SELECT * INTO v_st FROM tests.op_staff(p_staff_id);
    IF NOT EXISTS (SELECT 1 FROM tests.trans_visiter WHERE trans_visiter_id = p_visiter_id AND remove IS FALSE) THEN
        RAISE EXCEPTION '棚ビジター(ロット)が見つかりません (%)', p_visiter_id USING ERRCODE = 'OPR01';
    END IF;
    PERFORM tests.visiter_lock_lot(p_visiter_id);
    SELECT * INTO v_lot FROM tests.v_supply_inspectable WHERE trans_visiter_id = p_visiter_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION '検品待ちのロットではありません (%)', p_visiter_id USING ERRCODE = 'OPR03';
    END IF;
    IF v_pass < 0 OR v_pass > v_lot.quantity THEN
        RAISE EXCEPTION '合格の数量は 0 以上、ロットの数量(%)以下にしてください: %', v_lot.quantity, v_pass USING ERRCODE = 'OPR02';
    END IF;
    v_fail := v_lot.quantity - v_pass;
    IF v_fail > 0 AND NULLIF(btrim(COALESCE(p_reason, '')), '') IS NULL THEN
        RAISE EXCEPTION '不合格(合格でない残り %)は、理由を渡してください', v_fail USING ERRCODE = 'OPR02';
    END IF;
    SELECT * INTO v_row FROM tests.trans_visiter WHERE trans_visiter_id = p_visiter_id;

    -- 一部だけ不合格のときは、同じ棚の中で不合格の分を別のロットに分ける(支給異常は、分けた方につなぐ。
    -- 異常は、つないだロットの子孫に引き継がれるため、合格の方を子にしない)。分けた方は仮止めのまま。支給明細へはつながない(つなぐと、受けた数量が二重になる。所有者は分割元から決まる)
    v_fail_lot := p_visiter_id;
    IF v_pass > 0 AND v_fail > 0 THEN
        v_new := tests.visiter_move(p_visiter_id, v_row.trans_container_id, v_fail, true, v_st.staff_id, NULL, NULL, p_remarks);
        v_fail_lot := v_new.trans_visiter_id;
    END IF;

    -- 合格: 元のロットの仮止めを外す(全部不合格のときは外さない)
    IF v_pass > 0 THEN
        UPDATE tests.trans_visiter SET release = TRUE, update_user_id = v_st.staff_id, update_user_history_id = v_st.staff_history_id
        WHERE trans_visiter_id = p_visiter_id;
        pass_visiter_id := p_visiter_id;
    END IF;

    -- 不合格: 支給異常を登録して、残りのロットにつなぐ(仮止めは異常が完了するまで続く)
    IF v_fail > 0 THEN
        v_title := (tests.trans_label_save(NULL, jsonb_build_object('ja', p_reason), v_st.staff_id, v_st.staff_history_id)).trans_label_id;
        v_text := (tests.trans_text_save(NULL, jsonb_build_object('ja', p_reason), v_st.staff_id, v_st.staff_history_id)).trans_text_id;
        INSERT INTO tests.trans_complaint (titles, details, reporter_staff_history_id, reporter_staff_id, update_user_id, update_user_history_id)
        VALUES (v_title, v_text, v_st.staff_history_id, v_st.staff_id, v_st.staff_id, v_st.staff_history_id)
        RETURNING trans_complaint_id INTO v_complaint;
        INSERT INTO tests.trans_complaint_supply (trans_complaint_id, trans_supply_detail_id, quantity, update_user_id, update_user_history_id)
        VALUES (v_complaint, v_lot.trans_supply_detail_id, v_fail, v_st.staff_id, v_st.staff_history_id);
        INSERT INTO tests.trans_complaint_visiter (trans_complaint_id, trans_visiter_id, quantity, update_user_id, update_user_history_id)
        VALUES (v_complaint, v_fail_lot, v_fail, v_st.staff_id, v_st.staff_history_id);
        fail_visiter_id := v_fail_lot;
        complaint_id := v_complaint;
    END IF;
    RETURN NEXT;
END
$$ LANGUAGE plpgsql VOLATILE;

COMMENT ON FUNCTION tests.supply_inspect(uuid, numeric, varchar, uuid, varchar) IS '顧客支給の検品(1トランザクション)。検品待ちのロット(v_supply_inspectable)に対し、合格の数量(p_pass_qty)だけ仮止めを外す。残りは不合格として支給異常(理由 p_reason)を登録し、仮止めのまま残す(一部だけ不合格のときは、同じ棚の中で不合格の分を別のロットに分けて、そのロットにつなぐ)。errcode: OPR00 担当者 / OPR01 ロットが無い / OPR02 数量・理由 / OPR03 検品待ちのロットでない。';

-- 20261225_0002 顧客支給の受入・検品 supply_receive
-- 適用: psql -v ON_ERROR_STOP=1 -d <DB> -f 20261225_0002_supply_receive_ddl.sql (06 に取り込んだあとは不要)
SET search_path TO tests, public;

CREATE OR REPLACE FUNCTION tests.supply_receive(
    p_supply_detail_id uuid,
    p_pass_qty numeric,
    p_container_id uuid,
    p_fail_qty numeric DEFAULT 0,
    p_fail_container_id uuid DEFAULT NULL,
    p_reason varchar DEFAULT NULL,
    p_staff_id uuid DEFAULT NULL,
    p_location_id uuid DEFAULT NULL,
    p_remarks varchar DEFAULT NULL
) RETURNS TABLE (
    pass_visiter_id uuid,       -- 合格を入庫したロット(合格 0 のときは NULL)
    fail_visiter_id uuid,       -- 不合格を仮止めで入庫したロット(不合格 0 のときは NULL)
    complaint_id uuid           -- 登録した支給異常(不合格 0 のときは NULL)
) AS $$
DECLARE
    v_st record;
    v_pass numeric := COALESCE(p_pass_qty, 0); v_fail numeric := COALESCE(p_fail_qty, 0);
    v_det tests.trans_supply_detail; v_sup tests.trans_supply; v_bal tests.v_supply_detail_balance;
    v_lot tests.trans_visiter; v_title uuid; v_text uuid; v_complaint uuid;
BEGIN
    SELECT * INTO v_st FROM tests.op_staff(p_staff_id);
    IF v_pass < 0 OR v_fail < 0 OR v_pass + v_fail <= 0 THEN
        RAISE EXCEPTION '合格・不合格の数量は 0 以上で、合計は 0 より大きくしてください (合格 %、不合格 %)', v_pass, v_fail USING ERRCODE = 'OPR02';
    END IF;
    IF v_pass > 0 AND p_container_id IS NULL THEN
        RAISE EXCEPTION '合格の入庫先のコンテナを渡してください' USING ERRCODE = 'OPR02';
    END IF;
    IF v_fail > 0 AND (p_fail_container_id IS NULL OR NULLIF(btrim(COALESCE(p_reason, '')), '') IS NULL) THEN
        RAISE EXCEPTION '不合格は、入庫先のコンテナと理由を渡してください' USING ERRCODE = 'OPR02';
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
    IF v_pass + v_fail > v_bal.remaining_quantity THEN
        RAISE EXCEPTION '支給の未受入(%)を超えています: %', v_bal.remaining_quantity, v_pass + v_fail USING ERRCODE = 'OPR02';
    END IF;

    -- 合格: 入庫して支給明細につなぐ(所有者はトリガーが、支給の boolean から決める)
    IF v_pass > 0 THEN
        v_lot := tests.visiter_receive(p_container_id, v_pass, false, NULL, NULL, NULL, v_st.staff_id, p_location_id, NULL, p_remarks);
        INSERT INTO tests.trans_supply_visiter (trans_supply_detail_id, trans_visiter_id, update_user_id, update_user_history_id)
        VALUES (p_supply_detail_id, v_lot.trans_visiter_id, v_st.staff_id, v_st.staff_history_id);
        pass_visiter_id := v_lot.trans_visiter_id;
    END IF;

    -- 不合格: 支給異常を登録し、仮止めで入庫して異常と支給明細につなぐ(仮止めは異常が完了するまで続く)
    IF v_fail > 0 THEN
        v_title := (tests.trans_label_save(NULL, jsonb_build_object('ja', p_reason), v_st.staff_id, v_st.staff_history_id)).trans_label_id;
        v_text := (tests.trans_text_save(NULL, jsonb_build_object('ja', p_reason), v_st.staff_id, v_st.staff_history_id)).trans_text_id;
        INSERT INTO tests.trans_complaint (titles, details, reporter_staff_history_id, reporter_staff_id, update_user_id, update_user_history_id)
        VALUES (v_title, v_text, v_st.staff_history_id, v_st.staff_id, v_st.staff_id, v_st.staff_history_id)
        RETURNING trans_complaint_id INTO v_complaint;
        INSERT INTO tests.trans_complaint_supply (trans_complaint_id, trans_supply_detail_id, quantity, update_user_id, update_user_history_id)
        VALUES (v_complaint, p_supply_detail_id, v_fail, v_st.staff_id, v_st.staff_history_id);
        v_lot := tests.visiter_receive(p_fail_container_id, v_fail, true, NULL, NULL, NULL, v_st.staff_id, p_location_id, NULL, p_reason);
        INSERT INTO tests.trans_complaint_visiter (trans_complaint_id, trans_visiter_id, quantity, update_user_id, update_user_history_id)
        VALUES (v_complaint, v_lot.trans_visiter_id, v_fail, v_st.staff_id, v_st.staff_history_id);
        INSERT INTO tests.trans_supply_visiter (trans_supply_detail_id, trans_visiter_id, update_user_id, update_user_history_id)
        VALUES (p_supply_detail_id, v_lot.trans_visiter_id, v_st.staff_id, v_st.staff_history_id);
        fail_visiter_id := v_lot.trans_visiter_id;
        complaint_id := v_complaint;
    END IF;
    RETURN NEXT;
END
$$ LANGUAGE plpgsql VOLATILE;

COMMENT ON FUNCTION tests.supply_receive(uuid, numeric, uuid, numeric, uuid, varchar, uuid, uuid, varchar) IS '顧客支給の受入・検品(1トランザクション)。受け取る支給(receive = true)の明細に対し、合格(p_pass_qty)はコンテナ(p_container_id)へ入庫、不合格(p_fail_qty)は支給異常(理由 p_reason)を登録して仮止めで p_fail_container_id へ入庫する。入庫したロットは支給明細につなぐ(所有者はトリガーが決める)。合格 + 不合格は未受入(v_supply_detail_balance.remaining_quantity)以内。errcode: OPR00 担当者 / OPR01 支給明細が無い / OPR02 数量・引数 / OPR03 取り消し済み・受け取る支給でない。入庫は VIS05・VIS06';

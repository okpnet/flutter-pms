-- 20261218_0001 見積 → 受注の変換 quotation_to_order と、受注明細の一意制約の削除の DDL(差分)
-- 決定: 1 見積 = 1 受注・複数明細(利用者の決定)。trans_order_detail_ix1 UNIQUE (trans_order_id) は、1 受注に明細を 1 件しか持てないため削除する。
--   (PostGraphile の 1 対 1 の関連 transOrderDetailByTransOrderId は、受注の明細の一覧 transOrderDetailsByTransOrderId になる)
-- quotation_to_order: 見積の明細を、受注と受注明細にする。1 回の呼び出し = 1 トランザクション。
--   errcode: OPR00 担当者・顧客が無い / OPR01 見積が無い・明細が無い / OPR02 引数(単価が無い明細・日付)/ OPR03 今の状態では変換できない(すでに受注・失注・承認が済んでいない)
--   承認が済んでいる = 承認の段が 0 件(承認不要)、またはすべての段の最新の判断が承認。承認待ち・却下は変換できない。
--   単価の無い明細は受注にできない(OPR02。受注明細の単価は必須)。納期は、明細の回答納期(無ければ希望の納期)。
-- 既存の DB に当てるときだけ使う(取り込み後は 06 に入る)。
\getenv db_test_svr DB_TEST_SVR
\connect :"db_test_svr"
SET search_path TO tests, public;

ALTER TABLE tests.trans_order_detail DROP CONSTRAINT trans_order_detail_ix1;

CREATE OR REPLACE FUNCTION tests.quotation_to_order(
    p_quotation_id uuid,
    p_order_number varchar DEFAULT NULL,
    p_customer_order_number varchar DEFAULT NULL,
    p_remarks varchar DEFAULT NULL,
    p_staff_id uuid DEFAULT NULL
) RETURNS tests.trans_order AS $$
DECLARE
    v_st record; v_q tests.trans_quotation; v_o tests.trans_order; d record;
    v_n integer; v_pending integer; v_due timestamp; v_deadline timestamp;
BEGIN
    SELECT * INTO v_st FROM tests.op_staff(p_staff_id);
    SELECT * INTO v_q FROM tests.trans_quotation AS q WHERE q.trans_quotation_id = p_quotation_id AND q.remove IS FALSE FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION '見積が見つかりません (%)', p_quotation_id USING ERRCODE = 'OPR01';
    END IF;
    IF v_q.ordered THEN RAISE EXCEPTION 'すでに受注になっています (%)', v_q.symbol USING ERRCODE = 'OPR03'; END IF;
    IF v_q.lost THEN RAISE EXCEPTION '失注・取り下げの見積は受注にできません (%)', v_q.symbol USING ERRCODE = 'OPR03'; END IF;
    -- 承認が済んでいること(承認の段が 0 件、またはすべての段の最新の判断が承認)
    IF v_q.trans_approval_pattern_id IS NOT NULL THEN
        SELECT count(*) INTO v_pending
        FROM tests.trans_preapproval AS p
        WHERE p.trans_approval_pattern_id = v_q.trans_approval_pattern_id AND p.remove IS FALSE
          AND NOT COALESCE((SELECT r.approved FROM tests.trans_approved AS r WHERE r.trans_preapproval_id = p.trans_preapproval_id AND r.remove IS FALSE
                            ORDER BY r.update_at DESC LIMIT 1), false);
        IF v_pending > 0 THEN
            RAISE EXCEPTION '承認が済んでいない見積は受注にできません (%)', v_q.symbol USING ERRCODE = 'OPR03';
        END IF;
    END IF;
    SELECT count(*) INTO v_n FROM tests.trans_quotation_detail AS qd WHERE qd.trans_quotation_id = v_q.trans_quotation_id AND qd.remove IS FALSE;
    IF v_n = 0 THEN RAISE EXCEPTION '見積に明細がありません (%)', v_q.symbol USING ERRCODE = 'OPR01'; END IF;
    IF EXISTS (SELECT 1 FROM tests.trans_quotation_detail AS qd WHERE qd.trans_quotation_id = v_q.trans_quotation_id AND qd.remove IS FALSE AND qd.unit_price IS NULL) THEN
        RAISE EXCEPTION '単価の無い明細は受注にできません (%)', v_q.symbol USING ERRCODE = 'OPR02';
    END IF;

    -- 受注(受注番号は、省略時は見積番号。納期は明細の最も遅い日)
    SELECT max(COALESCE(qd.answer_due, qd.desired_due)) INTO v_deadline
    FROM tests.trans_quotation_detail AS qd WHERE qd.trans_quotation_id = v_q.trans_quotation_id AND qd.remove IS FALSE;
    INSERT INTO tests.trans_order (order_number, customer_order_number, stakeholder_history_id, stakeholder_id,
        order_processing_date, delivery_date, deadline, remarks, update_user_id, update_user_history_id)
    VALUES (COALESCE(NULLIF(p_order_number, ''), v_q.symbol), p_customer_order_number, v_q.stakeholder_history_id, v_q.stakeholder_id,
        now(), v_deadline, v_deadline, COALESCE(p_remarks, v_q.remarks), v_st.staff_id, v_st.staff_history_id)
    RETURNING * INTO v_o;

    FOR d IN SELECT * FROM tests.trans_quotation_detail AS qd
             WHERE qd.trans_quotation_id = v_q.trans_quotation_id AND qd.remove IS FALSE ORDER BY qd.symbol LOOP
        v_due := COALESCE(d.answer_due, d.desired_due);
        INSERT INTO tests.trans_order_detail (trans_order_id, item_history_id, item_id, quantity, unit_price, delivery_date, deadline,
            remarks, update_user_id, update_user_history_id)
        VALUES (v_o.trans_order_id, d.item_history_id, d.item_id, d.quantity, d.unit_price, v_due, v_due,
            d.remarks, v_st.staff_id, v_st.staff_history_id);
    END LOOP;

    UPDATE tests.trans_quotation SET ordered = TRUE, trans_order_id = v_o.trans_order_id,
        update_user_id = v_st.staff_id, update_user_history_id = v_st.staff_history_id
    WHERE trans_quotation_id = v_q.trans_quotation_id;
    RETURN v_o;
END
$$ LANGUAGE plpgsql VOLATILE;
COMMENT ON FUNCTION tests.quotation_to_order(uuid, varchar, varchar, varchar, uuid) IS '見積 → 受注(1 見積 = 1 受注・複数明細。1トランザクション)。承認が済んでいない・すでに受注・失注の見積、単価の無い明細は変換できない。納期は明細の回答納期(無ければ希望の納期)。見積に ordered と trans_order_id を付ける。戻り値は受注';

DO $$
DECLARE
    v_owner text;
BEGIN
    SELECT pg_get_userbyid(c.relowner) INTO v_owner FROM pg_class AS c WHERE c.oid = 'tests.trans_order'::regclass;
    EXECUTE format('ALTER FUNCTION tests.quotation_to_order(uuid, varchar, varchar, varchar, uuid) OWNER TO %I', v_owner);
END $$;

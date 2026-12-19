-- 20261216_0001 見積(trans_quotation・trans_quotation_detail)と、見積の承認(info_app の列・履歴・トリガー)の差分。既存の DB に当てる DDL
-- 決定: issue/202612.md#20261215_0001 の追補 D(見積に承認を求める)。06_cteate_test.sql へは PERO のデータ経由で取り込む
-- 切り離し: 見積は運用の記録(追記のみ)。シミュレーション(sim_*)の表とは外部キーでつながない(値で写す)
SET search_path TO tests, public;

-- 1. info_app(info なので履歴の表・履歴のトリガーも直す)
ALTER TABLE tests.info_app ADD COLUMN quotation_approval_pattern_id uuid;
ALTER TABLE tests.history_info_app ADD COLUMN quotation_approval_pattern_id uuid;
COMMENT ON COLUMN tests.info_app.quotation_approval_pattern_id IS '見積の承認パターン';
COMMENT ON COLUMN tests.history_info_app.quotation_approval_pattern_id IS '見積の承認パターン';
ALTER TABLE tests.info_app ADD CONSTRAINT info_app_quotation_approval_fk FOREIGN KEY (quotation_approval_pattern_id) REFERENCES tests.mstr_approval_pattern (mstr_approval_pattern_id) DEFERRABLE INITIALLY DEFERRED;

CREATE OR REPLACE FUNCTION tests.trg_02_history_info_app() RETURNS trigger AS
$BODY$
DECLARE
    revisions int;
BEGIN
    IF (TG_OP = 'UPDATE') OR (TG_OP='INSERT') THEN
        SELECT Max(revision) INTO revisions FROM tests.history_info_app WHERE info_app_id=NEW.info_app_id;
        IF (revisions >= 0) THEN
            IF (
                NEW.info_app_id,
                NEW.info_company_id,
                NEW.name,
                NEW.settings,
                NEW.document_approval_pattern_id,
                NEW.order_approval_pattern_id,
                NEW.purchase_approval_pattern_id,
                NEW.unrecognized_approval_pattern_id,
                NEW.shipping_order_approval_pattern_id,
                NEW.complaint_approval_pattern_id,
                NEW.disposal_approval_pattern_id,
                NEW.recurrence_prevention_approval_pattern_id,
                NEW.quotation_approval_pattern_id,
                NEW.mstr_currency_id,
                NEW.symbol,
                NEW.remarks,
                NEW.remove
            ) IS NOT DISTINCT FROM (
                OLD.info_app_id,
                OLD.info_company_id,
                OLD.name,
                OLD.settings,
                OLD.document_approval_pattern_id,
                OLD.order_approval_pattern_id,
                OLD.purchase_approval_pattern_id,
                OLD.unrecognized_approval_pattern_id,
                OLD.shipping_order_approval_pattern_id,
                OLD.complaint_approval_pattern_id,
                OLD.disposal_approval_pattern_id,
                OLD.recurrence_prevention_approval_pattern_id,
                OLD.quotation_approval_pattern_id,
                OLD.mstr_currency_id,
                OLD.symbol,
                OLD.remarks,
                OLD.remove
            )
            THEN
                RETURN NULL;
            END IF;
            NEW.revision := revisions + 1;
        ELSE
            NEW.revision := 1;
        END IF;
        INSERT INTO tests.history_info_app (
            info_app_id,
            info_company_id,
            name,
            revision,
            settings,
            document_approval_pattern_id,
            order_approval_pattern_id,
            purchase_approval_pattern_id,
            unrecognized_approval_pattern_id,
            shipping_order_approval_pattern_id,
            complaint_approval_pattern_id,
            disposal_approval_pattern_id,
            recurrence_prevention_approval_pattern_id,
            quotation_approval_pattern_id,
            mstr_currency_id,
            symbol,
            remarks,
            update_at,
            update_user_id,
            update_user_history_id,
            remove
        )
        VALUES
        (
            NEW.info_app_id,
            NEW.info_company_id,
            NEW.name,
            NEW.revision,
            NEW.settings,
            NEW.document_approval_pattern_id,
            NEW.order_approval_pattern_id,
            NEW.purchase_approval_pattern_id,
            NEW.unrecognized_approval_pattern_id,
            NEW.shipping_order_approval_pattern_id,
            NEW.complaint_approval_pattern_id,
            NEW.disposal_approval_pattern_id,
            NEW.recurrence_prevention_approval_pattern_id,
            NEW.quotation_approval_pattern_id,
            NEW.mstr_currency_id,
            NEW.symbol,
            NEW.remarks,
            NEW.update_at,
            NEW.update_user_id,
            NEW.update_user_history_id,
            NEW.remove
        );
        RETURN NEW;
    ELSEIF (TG_OP = 'DELETE') THEN
        RETURN OLD;
    END IF;
END
$BODY$
LANGUAGE plpgsql VOLATILE;


-- 2. 見積(運用の記録。追記のみ。改訂は新しい行 = parent_trans_quotation_id。取り消しは remove = true)
CREATE TABLE tests.trans_quotation (
  trans_quotation_id uuid DEFAULT gen_random_uuid() NOT NULL,
  stakeholder_history_id uuid NOT NULL,
  stakeholder_id uuid NOT NULL,
  quoted_at timestamp DEFAULT now() NOT NULL,
  valid_until date,
  submitted_at timestamp,
  ordered boolean DEFAULT false NOT NULL,
  trans_order_id uuid,
  lost boolean DEFAULT false NOT NULL,
  parent_trans_quotation_id uuid,
  trans_approval_pattern_id uuid,
  staff_history_id uuid NOT NULL,
  staff_id uuid NOT NULL,
  symbol varchar(16) DEFAULT '',
  remarks varchar(1024),
  update_at timestamp DEFAULT now(),
  update_user_id uuid,
  update_user_history_id uuid,
  remove boolean DEFAULT false,
  CONSTRAINT trans_quotation_pk PRIMARY KEY (trans_quotation_id),
  CONSTRAINT trans_quotation_ck1 CHECK (NOT (ordered AND lost)),
  CONSTRAINT trans_quotation_ck2 CHECK (NOT ordered OR trans_order_id IS NOT NULL)
);
ALTER TABLE tests.trans_quotation ADD CONSTRAINT trans_quotation_ix1 UNIQUE (symbol);
ALTER TABLE tests.trans_quotation ADD CONSTRAINT trans_quotation_fk1 FOREIGN KEY (stakeholder_history_id, stakeholder_id) REFERENCES tests.history_mstr_stakeholder (history_id, mstr_stakeholder_id) DEFERRABLE INITIALLY DEFERRED;
ALTER TABLE tests.trans_quotation ADD CONSTRAINT trans_quotation_fk2 FOREIGN KEY (staff_history_id, staff_id) REFERENCES tests.history_info_staff (history_id, info_staff_id) DEFERRABLE INITIALLY DEFERRED;
ALTER TABLE tests.trans_quotation ADD CONSTRAINT trans_quotation_fk3 FOREIGN KEY (update_user_history_id, update_user_id) REFERENCES tests.history_info_staff (history_id, info_staff_id) DEFERRABLE INITIALLY DEFERRED;
ALTER TABLE tests.trans_quotation ADD CONSTRAINT trans_quotation_fk4 FOREIGN KEY (trans_order_id) REFERENCES tests.trans_order (trans_order_id) DEFERRABLE INITIALLY DEFERRED;
ALTER TABLE tests.trans_quotation ADD CONSTRAINT trans_quotation_fk5 FOREIGN KEY (parent_trans_quotation_id) REFERENCES tests.trans_quotation (trans_quotation_id) DEFERRABLE INITIALLY DEFERRED;
ALTER TABLE tests.trans_quotation ADD CONSTRAINT trans_quotation_fk6 FOREIGN KEY (trans_approval_pattern_id) REFERENCES tests.trans_approval_pattern (trans_approval_pattern_id) DEFERRABLE INITIALLY DEFERRED;
COMMENT ON TABLE tests.trans_quotation IS '見積(顧客へ出した記録。追記のみ。改訂は新しい行。登録は quotation_register)';
COMMENT ON COLUMN tests.trans_quotation.trans_quotation_id IS '見積ID';
COMMENT ON COLUMN tests.trans_quotation.stakeholder_history_id IS '顧客履歴ID';
COMMENT ON COLUMN tests.trans_quotation.stakeholder_id IS '顧客ID';
COMMENT ON COLUMN tests.trans_quotation.quoted_at IS '見積日';
COMMENT ON COLUMN tests.trans_quotation.valid_until IS '有効期限(切れた見積は、シミュレーションの条件から外す)';
COMMENT ON COLUMN tests.trans_quotation.submitted_at IS '提出日時(NULL は未提出)';
COMMENT ON COLUMN tests.trans_quotation.ordered IS '受注になった';
COMMENT ON COLUMN tests.trans_quotation.trans_order_id IS '受注になったときの受注ID';
COMMENT ON COLUMN tests.trans_quotation.lost IS '失注・取り下げ';
COMMENT ON COLUMN tests.trans_quotation.parent_trans_quotation_id IS '改訂元の見積ID';
COMMENT ON COLUMN tests.trans_quotation.trans_approval_pattern_id IS '承認実行パターンID(登録が申請。info_app の見積の承認パターンがあるとき、登録のトリガーが作る。NULL は承認不要)';
COMMENT ON COLUMN tests.trans_quotation.staff_history_id IS '担当者履歴ID';
COMMENT ON COLUMN tests.trans_quotation.staff_id IS '担当者ID';
COMMENT ON COLUMN tests.trans_quotation.symbol IS 'リニアシンボル(見積番号)';
COMMENT ON COLUMN tests.trans_quotation.remarks IS '備考';
COMMENT ON COLUMN tests.trans_quotation.update_at IS '更新日時';
COMMENT ON COLUMN tests.trans_quotation.update_user_id IS '更新者ID';
COMMENT ON COLUMN tests.trans_quotation.update_user_history_id IS '更新者履歴ID';
COMMENT ON COLUMN tests.trans_quotation.remove IS '削除';

CREATE TABLE tests.trans_quotation_detail (
  trans_quotation_detail_id uuid DEFAULT gen_random_uuid() NOT NULL,
  trans_quotation_id uuid NOT NULL,
  item_history_id uuid NOT NULL,
  item_id uuid NOT NULL,
  quantity numeric(10,2) NOT NULL,
  unit_price numeric(10,2),
  cost_base numeric(14,2),
  cost_missing boolean DEFAULT false NOT NULL,
  express boolean DEFAULT false NOT NULL,
  desired_due timestamp,
  answer_due timestamp,
  due_p50 timestamp,
  due_p90 timestamp,
  on_time_probability numeric(5,4),
  sim_run_id uuid,
  symbol varchar(16) DEFAULT '',
  remarks varchar(1024),
  update_at timestamp DEFAULT now(),
  update_user_id uuid,
  update_user_history_id uuid,
  remove boolean DEFAULT false,
  CONSTRAINT trans_quotation_detail_pk PRIMARY KEY (trans_quotation_detail_id),
  CONSTRAINT trans_quotation_detail_ck1 CHECK (quantity > 0),
  CONSTRAINT trans_quotation_detail_ck2 CHECK (on_time_probability IS NULL OR (on_time_probability >= 0 AND on_time_probability <= 1)),
  CONSTRAINT trans_quotation_detail_ck3 CHECK (NOT cost_missing OR cost_base IS NULL)
);
ALTER TABLE tests.trans_quotation_detail ADD CONSTRAINT trans_quotation_detail_ix1 UNIQUE (symbol);
ALTER TABLE tests.trans_quotation_detail ADD CONSTRAINT trans_quotation_detail_fk1 FOREIGN KEY (item_history_id, item_id) REFERENCES tests.history_mstr_item (history_id, mstr_item_id) DEFERRABLE INITIALLY DEFERRED;
ALTER TABLE tests.trans_quotation_detail ADD CONSTRAINT trans_quotation_detail_fk2 FOREIGN KEY (trans_quotation_id) REFERENCES tests.trans_quotation (trans_quotation_id) DEFERRABLE INITIALLY DEFERRED;
ALTER TABLE tests.trans_quotation_detail ADD CONSTRAINT trans_quotation_detail_fk3 FOREIGN KEY (update_user_history_id, update_user_id) REFERENCES tests.history_info_staff (history_id, info_staff_id) DEFERRABLE INITIALLY DEFERRED;
COMMENT ON TABLE tests.trans_quotation_detail IS '見積明細(提出時の値。原価の目安・納期の確からしさは写した値。sim_run_id は値で写す(外部キーではない))';
COMMENT ON COLUMN tests.trans_quotation_detail.trans_quotation_detail_id IS '見積明細ID';
COMMENT ON COLUMN tests.trans_quotation_detail.trans_quotation_id IS '見積ID';
COMMENT ON COLUMN tests.trans_quotation_detail.item_history_id IS '品目履歴ID';
COMMENT ON COLUMN tests.trans_quotation_detail.item_id IS '品目ID';
COMMENT ON COLUMN tests.trans_quotation_detail.quantity IS '数量';
COMMENT ON COLUMN tests.trans_quotation_detail.unit_price IS '提示の単価(通貨は顧客の通貨のまま。基準通貨への換算はビューだけ)';
COMMENT ON COLUMN tests.trans_quotation_detail.cost_base IS '原価の目安(基準通貨。提出時の標準原価を写した値。cost_missing のときは NULL)';
COMMENT ON COLUMN tests.trans_quotation_detail.cost_missing IS '原価を求められなかった(言い値の品目・為替のレート無しなど。黙って実績の単価で補わない)';
COMMENT ON COLUMN tests.trans_quotation_detail.express IS '特急';
COMMENT ON COLUMN tests.trans_quotation_detail.desired_due IS '希望の納期';
COMMENT ON COLUMN tests.trans_quotation_detail.answer_due IS '回答納期(顧客へ答えた納期)';
COMMENT ON COLUMN tests.trans_quotation_detail.due_p50 IS '完了日の予測(P50。シミュレーション)';
COMMENT ON COLUMN tests.trans_quotation_detail.due_p90 IS '完了日の予測(P90。シミュレーション)';
COMMENT ON COLUMN tests.trans_quotation_detail.on_time_probability IS '希望の納期に間に合う確率(0〜1。シミュレーション)';
COMMENT ON COLUMN tests.trans_quotation_detail.sim_run_id IS 'シミュレーションの実行ID(値で写す。sim_run との外部キーは持たない)';
COMMENT ON COLUMN tests.trans_quotation_detail.symbol IS 'リニアシンボル';
COMMENT ON COLUMN tests.trans_quotation_detail.remarks IS '備考';
COMMENT ON COLUMN tests.trans_quotation_detail.update_at IS '更新日時';
COMMENT ON COLUMN tests.trans_quotation_detail.update_user_id IS '更新者ID';
COMMENT ON COLUMN tests.trans_quotation_detail.update_user_history_id IS '更新者履歴ID';
COMMENT ON COLUMN tests.trans_quotation_detail.remove IS '削除';

-- 3. トリガー(trans は履歴の表を持たない。主キー・更新日時・シンボル・登録が申請)
CREATE OR REPLACE FUNCTION tests.trg_01_updatetimes_trans_quotation() RETURNS trigger AS
$BODY$
BEGIN
    IF (TG_OP = 'UPDATE') THEN
        NEW.update_at:=now();
        RETURN NEW;
    ELSEIF (TG_OP='INSERT') THEN
        NEW.trans_quotation_id := gen_random_uuid();
        NEW.update_at:=now();
        RETURN NEW;
    ELSEIF (TG_OP = 'DELETE') THEN
        RETURN OLD;
    END IF;
END
$BODY$
LANGUAGE plpgsql VOLATILE;
CREATE TRIGGER trg_01_updatetimes_trans_quotation BEFORE INSERT OR UPDATE OR DELETE ON tests.trans_quotation FOR EACH ROW EXECUTE FUNCTION tests.trg_01_updatetimes_trans_quotation();
CREATE TRIGGER trg_04_symbol_trans_quotation BEFORE INSERT ON tests.trans_quotation FOR EACH ROW EXECUTE FUNCTION tests.trg_gen_symbol_by_month();
CREATE TRIGGER trg_01_approval_request_trans_quotation BEFORE INSERT ON tests.trans_quotation FOR EACH ROW EXECUTE FUNCTION tests.trg_05_approval_request('trans_approval_pattern_id', 'quotation_approval_pattern_id');

CREATE OR REPLACE FUNCTION tests.trg_01_updatetimes_trans_quotation_detail() RETURNS trigger AS
$BODY$
BEGIN
    IF (TG_OP = 'UPDATE') THEN
        NEW.update_at:=now();
        RETURN NEW;
    ELSEIF (TG_OP='INSERT') THEN
        NEW.trans_quotation_detail_id := gen_random_uuid();
        NEW.update_at:=now();
        RETURN NEW;
    ELSEIF (TG_OP = 'DELETE') THEN
        RETURN OLD;
    END IF;
END
$BODY$
LANGUAGE plpgsql VOLATILE;
CREATE TRIGGER trg_01_updatetimes_trans_quotation_detail BEFORE INSERT OR UPDATE OR DELETE ON tests.trans_quotation_detail FOR EACH ROW EXECUTE FUNCTION tests.trg_01_updatetimes_trans_quotation_detail();
CREATE TRIGGER trg_04_symbol_trans_quotation_detail BEFORE INSERT ON tests.trans_quotation_detail FOR EACH ROW EXECUTE FUNCTION tests.trg_gen_symbol_by_month();

-- 登録(1 回の呼び出し = 1 トランザクション。担当者は引数、省略時は JWT の staff_id。顧客・品目の履歴 ID は関数が引く)
CREATE OR REPLACE FUNCTION tests.quotation_register(
    p_stakeholder_id uuid,
    p_details jsonb,
    p_valid_until date DEFAULT NULL,
    p_parent_id uuid DEFAULT NULL,
    p_submit boolean DEFAULT false,
    p_remarks varchar DEFAULT NULL,
    p_staff_id uuid DEFAULT NULL
) RETURNS tests.trans_quotation AS $$
DECLARE
    v_st record; v_stake_hist uuid; v_q tests.trans_quotation; d jsonb;
BEGIN
    SELECT * INTO v_st FROM tests.op_staff(p_staff_id);
    v_stake_hist := tests.mrp_hist_stakeholder(p_stakeholder_id);
    IF v_stake_hist IS NULL THEN
        RAISE EXCEPTION '顧客が見つかりません (%)', p_stakeholder_id USING ERRCODE = 'OPR00';
    END IF;
    IF p_details IS NULL OR jsonb_typeof(p_details) <> 'array' OR jsonb_array_length(p_details) = 0 THEN
        RAISE EXCEPTION '明細(p_details)は1件以上の配列で渡してください' USING ERRCODE = 'OPR02';
    END IF;
    IF p_parent_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM tests.trans_quotation AS q WHERE q.trans_quotation_id = p_parent_id AND q.remove IS FALSE) THEN
        RAISE EXCEPTION '改訂元の見積が見つかりません (%)', p_parent_id USING ERRCODE = 'OPR01';
    END IF;
    INSERT INTO tests.trans_quotation (stakeholder_history_id, stakeholder_id, valid_until, submitted_at, parent_trans_quotation_id,
        staff_history_id, staff_id, remarks, update_user_id, update_user_history_id)
    VALUES (v_stake_hist, p_stakeholder_id, p_valid_until, CASE WHEN p_submit THEN now() END, p_parent_id,
        v_st.staff_history_id, v_st.staff_id, p_remarks, v_st.staff_id, v_st.staff_history_id)
    RETURNING * INTO v_q;
    FOR d IN SELECT * FROM jsonb_array_elements(p_details) LOOP
        IF (d->>'item_id') IS NULL OR COALESCE((d->>'quantity')::numeric, 0) <= 0 THEN
            RAISE EXCEPTION '明細には item_id と、0 より大きい quantity が必要です' USING ERRCODE = 'OPR02';
        END IF;
        IF tests.mrp_hist_item((d->>'item_id')::uuid) IS NULL THEN
            RAISE EXCEPTION '品目が見つかりません (%)', d->>'item_id' USING ERRCODE = 'OPR01';
        END IF;
        INSERT INTO tests.trans_quotation_detail (trans_quotation_id, item_history_id, item_id, quantity, unit_price,
            cost_base, cost_missing, express, desired_due, answer_due, due_p50, due_p90, on_time_probability, sim_run_id,
            update_user_id, update_user_history_id)
        VALUES (v_q.trans_quotation_id, tests.mrp_hist_item((d->>'item_id')::uuid), (d->>'item_id')::uuid, (d->>'quantity')::numeric,
            (d->>'unit_price')::numeric,
            CASE WHEN COALESCE((d->>'cost_missing')::boolean, false) THEN NULL ELSE (d->>'cost_base')::numeric END,
            COALESCE((d->>'cost_missing')::boolean, false), COALESCE((d->>'express')::boolean, false),
            (d->>'desired_due')::timestamp, (d->>'answer_due')::timestamp, (d->>'due_p50')::timestamp, (d->>'due_p90')::timestamp,
            (d->>'on_time_probability')::numeric, (d->>'sim_run_id')::uuid,
            v_st.staff_id, v_st.staff_history_id);
    END LOOP;
    RETURN v_q;
END
$$ LANGUAGE plpgsql VOLATILE;
COMMENT ON FUNCTION tests.quotation_register(uuid, jsonb, date, uuid, boolean, varchar, uuid) IS '見積の登録(伝票・明細。1トランザクション)。p_details は jsonb の配列(item_id・quantity が必須)。登録が申請(info_app の見積の承認パターンがあれば承認が始まる)。戻り値は見積';


-- 4. 承認待ちの一覧に見積を足す(列は末尾に足す)
CREATE OR REPLACE VIEW tests.v_approval_pending AS
SELECT
    pre.trans_preapproval_id
    , src.trans_approval_pattern_id
    , pre.mstr_approval_id
    , a.priority AS approval_priority
    , a.names AS approval_names
    , a.info_position_id
    , a.info_department_id
    , pre.period
    , src.is_document
    , src.is_complaint
    , src.is_disposal
    , src.is_recurrence_prevention
    , src.is_order
    , src.is_purchase
    , src.is_unrecognized
    , src.is_shipping_order
    , src.mstr_document_id
    , src.trans_complaint_id
    , src.trans_disposal_id
    , src.trans_recurrence_prevention_id
    , src.trans_order_id
    , src.trans_purchase_id
    , src.trans_unrecognized_id
    , src.trans_shipping_order_id
    , src.target_symbol
    , src.applicant_staff_id
    , src.applicant_staff_history_id
    , src.applied_at
    , EXISTS (SELECT 1 FROM tests.info_assign AS ia
        WHERE ia.info_staff_id = NULLIF(current_setting('jwt.claims.staff_id', true), '')::uuid AND ia.remove IS FALSE AND ia.enable IS TRUE
          AND ia.info_position_id = a.info_position_id
          AND (a.info_department_id IS NULL OR ia.info_department_id = a.info_department_id)) AS approver
    , NOT EXISTS (
        SELECT 1 FROM tests.trans_preapproval AS q
        INNER JOIN tests.mstr_approval AS a2 ON a2.mstr_approval_id = q.mstr_approval_id
        WHERE q.trans_approval_pattern_id = pre.trans_approval_pattern_id AND q.remove IS FALSE AND a2.priority < a.priority
          AND NOT COALESCE((SELECT r.approved FROM tests.trans_approved AS r WHERE r.trans_preapproval_id = q.trans_preapproval_id AND r.remove IS FALSE
                            ORDER BY r.update_at DESC LIMIT 1), false)
      ) AS actionable
    , src.is_quotation
    , src.trans_quotation_id
FROM (
    SELECT t.trans_approval_pattern_id AS trans_approval_pattern_id, true AS is_document, false AS is_complaint, false AS is_disposal, false AS is_recurrence_prevention, false AS is_order, false AS is_purchase, false AS is_unrecognized, false AS is_shipping_order, t.mstr_document_id AS mstr_document_id, NULL::uuid AS trans_complaint_id, NULL::uuid AS trans_disposal_id, NULL::uuid AS trans_recurrence_prevention_id, NULL::uuid AS trans_order_id, NULL::uuid AS trans_purchase_id, NULL::uuid AS trans_unrecognized_id, NULL::uuid AS trans_shipping_order_id, false AS is_quotation, NULL::uuid AS trans_quotation_id, t.symbol AS target_symbol,
           t.update_user_id AS applicant_staff_id, t.update_user_history_id AS applicant_staff_history_id, t.update_at AS applied_at
    FROM tests.mstr_document AS t WHERE t.remove IS FALSE AND t.trans_approval_pattern_id IS NOT NULL
    UNION ALL
    SELECT t.approvals AS trans_approval_pattern_id, false AS is_document, true AS is_complaint, false AS is_disposal, false AS is_recurrence_prevention, false AS is_order, false AS is_purchase, false AS is_unrecognized, false AS is_shipping_order, NULL::uuid AS mstr_document_id, t.trans_complaint_id AS trans_complaint_id, NULL::uuid AS trans_disposal_id, NULL::uuid AS trans_recurrence_prevention_id, NULL::uuid AS trans_order_id, NULL::uuid AS trans_purchase_id, NULL::uuid AS trans_unrecognized_id, NULL::uuid AS trans_shipping_order_id, false AS is_quotation, NULL::uuid AS trans_quotation_id, t.symbol AS target_symbol,
           t.update_user_id AS applicant_staff_id, t.update_user_history_id AS applicant_staff_history_id, t.update_at AS applied_at
    FROM tests.trans_complaint AS t WHERE t.remove IS FALSE AND t.approvals IS NOT NULL
    UNION ALL
    SELECT t.approvals AS trans_approval_pattern_id, false AS is_document, false AS is_complaint, true AS is_disposal, false AS is_recurrence_prevention, false AS is_order, false AS is_purchase, false AS is_unrecognized, false AS is_shipping_order, NULL::uuid AS mstr_document_id, NULL::uuid AS trans_complaint_id, t.trans_disposal_id AS trans_disposal_id, NULL::uuid AS trans_recurrence_prevention_id, NULL::uuid AS trans_order_id, NULL::uuid AS trans_purchase_id, NULL::uuid AS trans_unrecognized_id, NULL::uuid AS trans_shipping_order_id, false AS is_quotation, NULL::uuid AS trans_quotation_id, t.symbol AS target_symbol,
           t.update_user_id AS applicant_staff_id, t.update_user_history_id AS applicant_staff_history_id, t.update_at AS applied_at
    FROM tests.trans_disposal AS t WHERE t.remove IS FALSE AND t.approvals IS NOT NULL
    UNION ALL
    SELECT t.approvals AS trans_approval_pattern_id, false AS is_document, false AS is_complaint, false AS is_disposal, true AS is_recurrence_prevention, false AS is_order, false AS is_purchase, false AS is_unrecognized, false AS is_shipping_order, NULL::uuid AS mstr_document_id, NULL::uuid AS trans_complaint_id, NULL::uuid AS trans_disposal_id, t.trans_recurrence_prevention_id AS trans_recurrence_prevention_id, NULL::uuid AS trans_order_id, NULL::uuid AS trans_purchase_id, NULL::uuid AS trans_unrecognized_id, NULL::uuid AS trans_shipping_order_id, false AS is_quotation, NULL::uuid AS trans_quotation_id, t.symbol AS target_symbol,
           t.update_user_id AS applicant_staff_id, t.update_user_history_id AS applicant_staff_history_id, t.update_at AS applied_at
    FROM tests.trans_recurrence_prevention AS t WHERE t.remove IS FALSE AND t.approvals IS NOT NULL
    UNION ALL
    SELECT t.trans_approval_pattern_id AS trans_approval_pattern_id, false AS is_document, false AS is_complaint, false AS is_disposal, false AS is_recurrence_prevention, true AS is_order, false AS is_purchase, false AS is_unrecognized, false AS is_shipping_order, NULL::uuid AS mstr_document_id, NULL::uuid AS trans_complaint_id, NULL::uuid AS trans_disposal_id, NULL::uuid AS trans_recurrence_prevention_id, t.trans_order_id AS trans_order_id, NULL::uuid AS trans_purchase_id, NULL::uuid AS trans_unrecognized_id, NULL::uuid AS trans_shipping_order_id, false AS is_quotation, NULL::uuid AS trans_quotation_id, t.symbol AS target_symbol,
           t.update_user_id AS applicant_staff_id, t.update_user_history_id AS applicant_staff_history_id, t.update_at AS applied_at
    FROM tests.trans_order AS t WHERE t.remove IS FALSE AND t.trans_approval_pattern_id IS NOT NULL
    UNION ALL
    SELECT t.trans_approval_pattern_id AS trans_approval_pattern_id, false AS is_document, false AS is_complaint, false AS is_disposal, false AS is_recurrence_prevention, false AS is_order, true AS is_purchase, false AS is_unrecognized, false AS is_shipping_order, NULL::uuid AS mstr_document_id, NULL::uuid AS trans_complaint_id, NULL::uuid AS trans_disposal_id, NULL::uuid AS trans_recurrence_prevention_id, NULL::uuid AS trans_order_id, t.trans_purchase_id AS trans_purchase_id, NULL::uuid AS trans_unrecognized_id, NULL::uuid AS trans_shipping_order_id, false AS is_quotation, NULL::uuid AS trans_quotation_id, t.symbol AS target_symbol,
           t.update_user_id AS applicant_staff_id, t.update_user_history_id AS applicant_staff_history_id, COALESCE(t.register_at, t.update_at) AS applied_at
    FROM tests.trans_purchase AS t WHERE t.remove IS FALSE AND t.trans_approval_pattern_id IS NOT NULL
    UNION ALL
    SELECT t.trans_approval_pattern_id AS trans_approval_pattern_id, false AS is_document, false AS is_complaint, false AS is_disposal, false AS is_recurrence_prevention, false AS is_order, false AS is_purchase, true AS is_unrecognized, false AS is_shipping_order, NULL::uuid AS mstr_document_id, NULL::uuid AS trans_complaint_id, NULL::uuid AS trans_disposal_id, NULL::uuid AS trans_recurrence_prevention_id, NULL::uuid AS trans_order_id, NULL::uuid AS trans_purchase_id, t.trans_unrecognized_id AS trans_unrecognized_id, NULL::uuid AS trans_shipping_order_id, false AS is_quotation, NULL::uuid AS trans_quotation_id, t.symbol AS target_symbol,
           t.update_user_id AS applicant_staff_id, t.update_user_history_id AS applicant_staff_history_id, t.update_at AS applied_at
    FROM tests.trans_unrecognized AS t WHERE t.remove IS FALSE AND t.trans_approval_pattern_id IS NOT NULL
    UNION ALL
    SELECT t.trans_approval_pattern_id AS trans_approval_pattern_id, false AS is_document, false AS is_complaint, false AS is_disposal, false AS is_recurrence_prevention, false AS is_order, false AS is_purchase, false AS is_unrecognized, true AS is_shipping_order, NULL::uuid AS mstr_document_id, NULL::uuid AS trans_complaint_id, NULL::uuid AS trans_disposal_id, NULL::uuid AS trans_recurrence_prevention_id, NULL::uuid AS trans_order_id, NULL::uuid AS trans_purchase_id, NULL::uuid AS trans_unrecognized_id, t.trans_shipping_order_id AS trans_shipping_order_id, false AS is_quotation, NULL::uuid AS trans_quotation_id, t.symbol AS target_symbol,
           t.update_user_id AS applicant_staff_id, t.update_user_history_id AS applicant_staff_history_id, t.update_at AS applied_at
    FROM tests.trans_shipping_order AS t WHERE t.remove IS FALSE AND t.trans_approval_pattern_id IS NOT NULL
    UNION ALL
    SELECT t.trans_approval_pattern_id AS trans_approval_pattern_id, false AS is_document, false AS is_complaint, false AS is_disposal, false AS is_recurrence_prevention, false AS is_order, false AS is_purchase, false AS is_unrecognized, false AS is_shipping_order, NULL::uuid AS mstr_document_id, NULL::uuid AS trans_complaint_id, NULL::uuid AS trans_disposal_id, NULL::uuid AS trans_recurrence_prevention_id, NULL::uuid AS trans_order_id, NULL::uuid AS trans_purchase_id, NULL::uuid AS trans_unrecognized_id, NULL::uuid AS trans_shipping_order_id, true AS is_quotation, t.trans_quotation_id AS trans_quotation_id, t.symbol AS target_symbol,
           t.update_user_id AS applicant_staff_id, t.update_user_history_id AS applicant_staff_history_id, t.update_at AS applied_at
    FROM tests.trans_quotation AS t WHERE t.remove IS FALSE AND t.trans_approval_pattern_id IS NOT NULL
) AS src
INNER JOIN tests.trans_preapproval AS pre ON pre.trans_approval_pattern_id = src.trans_approval_pattern_id AND pre.remove IS FALSE
INNER JOIN tests.mstr_approval AS a ON a.mstr_approval_id = pre.mstr_approval_id
WHERE NOT EXISTS (SELECT 1 FROM tests.trans_approved AS r WHERE r.trans_preapproval_id = pre.trans_preapproval_id AND r.remove IS FALSE);


COMMENT ON VIEW tests.v_approval_pending IS '@primaryKey trans_preapproval_id
@foreignKey (trans_preapproval_id) references trans_preapproval (trans_preapproval_id)
@foreignKey (trans_approval_pattern_id) references trans_approval_pattern (trans_approval_pattern_id)
@foreignKey (mstr_approval_id) references mstr_approval (mstr_approval_id)
@foreignKey (mstr_document_id) references mstr_document (mstr_document_id)
@foreignKey (trans_complaint_id) references trans_complaint (trans_complaint_id)
@foreignKey (trans_disposal_id) references trans_disposal (trans_disposal_id)
@foreignKey (trans_recurrence_prevention_id) references trans_recurrence_prevention (trans_recurrence_prevention_id)
@foreignKey (trans_order_id) references trans_order (trans_order_id)
@foreignKey (trans_purchase_id) references trans_purchase (trans_purchase_id)
@foreignKey (trans_unrecognized_id) references trans_unrecognized (trans_unrecognized_id)
@foreignKey (trans_shipping_order_id) references trans_shipping_order (trans_shipping_order_id)
@foreignKey (trans_quotation_id) references trans_quotation (trans_quotation_id)
@foreignKey (applicant_staff_id) references info_staff (info_staff_id)
承認待ちの一覧(1 行 = 判断されていない承認の段 1 つ)。対象の区分は boolean の列(is_document・is_order…。ちょうど 1 つ true)で、対象の ID は区分ごとの列。申請者(applicant_staff_id)は対象の登録者(更新者)、申請日(applied_at)は対象の登録の日時。approver はログイン中の担当者(JWT の staff_id)がこの段の該当者か、actionable は順位が小さい段がすべて承認済みか。承認一覧は approver かつ actionable の行を出す。区分・順序の判定は、このビューだけで定義する';
COMMENT ON COLUMN tests.v_approval_pending.is_quotation IS '対象が見積';
COMMENT ON COLUMN tests.v_approval_pending.trans_quotation_id IS '対象の見積ID';

-- 5. 所有者・権限(既存の DB に当てるとき。09_grant_test.sql が全体に行う付け替えと権限を、新しい表・関数にも行う。06 に取り込んだあとは 09 が行うので不要)
DO $$
DECLARE
    v_owner text; v_t text;
BEGIN
    SELECT pg_get_userbyid(c.relowner) INTO v_owner FROM pg_class AS c WHERE c.oid = 'tests.trans_order'::regclass;
    FOREACH v_t IN ARRAY ARRAY['trans_quotation', 'trans_quotation_detail'] LOOP
        EXECUTE format('ALTER TABLE tests.%I OWNER TO %I', v_t, v_owner);
        IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'pms_user') THEN
            EXECUTE format('GRANT SELECT, INSERT, UPDATE, DELETE ON tests.%I TO pms_user', v_t);
        END IF;
        IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'pms_admin') THEN
            EXECUTE format('GRANT ALL ON tests.%I TO pms_admin', v_t);
        END IF;
    END LOOP;
    EXECUTE format('ALTER FUNCTION tests.trg_01_updatetimes_trans_quotation() OWNER TO %I', v_owner);
    EXECUTE format('ALTER FUNCTION tests.trg_01_updatetimes_trans_quotation_detail() OWNER TO %I', v_owner);
    EXECUTE format('ALTER FUNCTION tests.quotation_register(uuid, jsonb, date, uuid, boolean, varchar, uuid) OWNER TO %I', v_owner);
END $$;

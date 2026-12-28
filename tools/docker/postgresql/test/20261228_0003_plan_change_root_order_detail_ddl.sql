-- 20261228_0003 計画変更(MRP 未反映)のビューに、最上位の受注明細の列を足す
-- 指示: issue/202612.md#20261227_0001(再 MRP の挙動 ②。範囲なしの再 MRP の意味は変えず、未反映の変更を対象にする入口を足す)
-- 内容: v_plan_change_unreflected に root_trans_order_detail_id を最後の列として足す(既存の列・並びは変えない)。
--       受注明細の変更はその受注明細、発注明細・生産計画の変更は資材計画の親をたどった最上位の受注明細(mrp_root_order_detail)。
--       MRP 画面の「未反映の変更を対象にする」が、この列を再 MRP の範囲(p_order_detail_ids)に渡す。
--       あわせて mrp_commit: 範囲指定の再 MRP の確定で「反映済み」にする計画変更を、この列(最上位の受注明細)で決める
--       (これまでは受注明細の列だけで、範囲を指定して確定すると、発注明細の変更は反映済みにならなかった)。
-- 表・列の変更なし。PERO・06 へは同じ本文を入れる。
SET search_path TO tests, public;

CREATE OR REPLACE VIEW tests.v_plan_change_unreflected AS
-- MRP 未反映の計画変更  claude/131
-- 受注明細・発注明細・生産計画の変更で、MRP の提案から作られたものでなく(trans_mrp_suggestion_id が NULL)、
-- まだ反映した MRP 実行が無いもの(reflected_trans_mrp_run_id が NULL)。
-- 生産計画の変更は、その生産計画の受注明細にも数える (受注明細一覧のバッジ用)
SELECT
    pc.trans_plan_change_id
    , pc.symbol
    , pc.change_at
    , COALESCE(pc.trans_order_detail_id, op_od.trans_order_detail_id) AS trans_order_detail_id
    , pc.trans_purchase_detail_id
    , pc.trans_operations_plan_id
    , pc.staff_id
    -- 再 MRP の範囲(受注明細)に使う、いちばん上の受注明細(発注明細・生産計画の変更は、資材計画の親をたどる)
    , root.trans_order_detail_id AS root_trans_order_detail_id
    , root.symbol AS root_symbol
FROM tests.trans_plan_change AS pc
LEFT JOIN LATERAL (
    SELECT rp.trans_order_detail_id FROM tests.trans_operations_plan AS op
    INNER JOIN tests.trans_resource_plan AS rp ON rp.trans_resource_plan_id = op.trans_resource_plan_id
    WHERE op.trans_operations_plan_id = pc.trans_operations_plan_id
) AS op_od ON TRUE
LEFT JOIN LATERAL (
    SELECT od.trans_order_detail_id, od.symbol FROM tests.trans_order_detail AS od
    WHERE od.trans_order_detail_id = COALESCE(pc.trans_order_detail_id, tests.mrp_root_order_detail(COALESCE(
          (SELECT pd.trans_resource_plan_id FROM tests.trans_purchase_detail AS pd WHERE pd.trans_purchase_detail_id = pc.trans_purchase_detail_id),
          (SELECT op2.trans_resource_plan_id FROM tests.trans_operations_plan AS op2 WHERE op2.trans_operations_plan_id = pc.trans_operations_plan_id)
      )))
) AS root ON TRUE
WHERE pc.remove IS FALSE
  AND pc.reflected_trans_mrp_run_id IS NULL
  AND pc.trans_mrp_suggestion_id IS NULL
  AND (pc.trans_order_detail_id IS NOT NULL OR pc.trans_purchase_detail_id IS NOT NULL OR pc.trans_operations_plan_id IS NOT NULL);

COMMENT ON COLUMN tests.v_plan_change_unreflected.root_trans_order_detail_id IS '最上位の受注明細(再MRPの範囲に使う。発注明細・生産計画の変更は、資材計画の親をたどる。たどれないときは NULL)';
COMMENT ON COLUMN tests.v_plan_change_unreflected.root_symbol IS '最上位の受注明細のシンボル(画面の表示用)';

-- 範囲指定(p_order_detail_ids)の再 MRP の確定は、最上位の受注明細(root_trans_order_detail_id)で、反映した計画変更を決める
-- (発注明細・生産計画の変更も、範囲の受注明細の下にあれば反映済みになる)
CREATE OR REPLACE FUNCTION tests.mrp_commit(
    p_run_id uuid,
    p_staff_id uuid DEFAULT NULL,
    p_force boolean DEFAULT false
) RETURNS tests.trans_mrp_run AS $$
DECLARE
    v_run tests.trans_mrp_run;
    v_staff uuid := tests.mrp_staff(p_staff_id);
    v_staff_hist uuid;
    r record; t record;
    v_rp uuid; v_op uuid; v_pd uuid; v_po uuid; v_wp uuid; v_parent_op uuid;
    v_pr uuid; v_prod uuid; v_n integer; v_rec numeric; v_qty numeric; v_dh numeric; v_ids uuid[];
BEGIN
    v_staff_hist := tests.mrp_hist_staff(v_staff);
    IF v_staff_hist IS NULL THEN
        RAISE EXCEPTION 'mrp_commit: 担当者が見つかりません (%)', v_staff USING ERRCODE = 'MRP00';
    END IF;
    PERFORM pg_advisory_xact_lock(hashtext('tests.mrp'));

    SELECT * INTO v_run FROM tests.trans_mrp_run WHERE trans_mrp_run_id = p_run_id FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'mrp_commit: MRP実行が見つかりません (%)', p_run_id USING ERRCODE = 'MRP03';
    END IF;
    IF v_run.status <> 0 THEN
        RAISE EXCEPTION 'mrp_commit: このMRP実行は確定できません (status=%)', v_run.status
            USING ERRCODE = 'MRP03', HINT = '新しく計算した実行があると、それより前の未確定の実行は失効します';
    END IF;

    -- 計算後の更新チェック
    IF NOT p_force AND (
           EXISTS (SELECT 1 FROM tests.trans_order WHERE update_at > v_run.run_at)
        OR EXISTS (SELECT 1 FROM tests.trans_order_detail WHERE update_at > v_run.run_at)
        OR EXISTS (SELECT 1 FROM tests.trans_unrecognized_detail WHERE update_at > v_run.run_at)
        OR EXISTS (SELECT 1 FROM tests.trans_purchase_detail WHERE update_at > v_run.run_at)
        OR EXISTS (SELECT 1 FROM tests.trans_purchase_rec WHERE update_at > v_run.run_at)
        OR EXISTS (SELECT 1 FROM tests.trans_operations_plan WHERE update_at > v_run.run_at)
        OR EXISTS (SELECT 1 FROM tests.trans_work_plan WHERE update_at > v_run.run_at)
        OR EXISTS (SELECT 1 FROM tests.trans_work_record WHERE update_at > v_run.run_at)
        OR EXISTS (SELECT 1 FROM tests.trans_resource_plan WHERE update_at > v_run.run_at)
        OR EXISTS (SELECT 1 FROM tests.trans_visiter WHERE update_at > v_run.run_at)
        OR EXISTS (SELECT 1 FROM tests.trans_complaint_visiter WHERE update_at > v_run.run_at)
        OR EXISTS (SELECT 1 FROM tests.mstr_item_lot WHERE update_at > v_run.run_at)
        OR EXISTS (SELECT 1 FROM tests.mstr_item_tree WHERE update_at > v_run.run_at)
        OR EXISTS (SELECT 1 FROM tests.mstr_item_operation_task WHERE update_at > v_run.run_at)
        OR EXISTS (SELECT 1 FROM tests.mstr_task_location WHERE update_at > v_run.run_at)
        OR EXISTS (SELECT 1 FROM tests.mstr_equipment_available WHERE update_at > v_run.run_at)
        OR EXISTS (SELECT 1 FROM tests.mstr_outsource_available WHERE update_at > v_run.run_at)
        OR EXISTS (SELECT 1 FROM tests.mstr_item_supplier WHERE update_at > v_run.run_at)
        -- claude/133: キャンセル・停止・返品・支給・所有
        OR EXISTS (SELECT 1 FROM tests.trans_plan_change WHERE update_at > v_run.run_at)
        OR EXISTS (SELECT 1 FROM tests.trans_return_detail WHERE update_at > v_run.run_at)
        OR EXISTS (SELECT 1 FROM tests.trans_supply WHERE update_at > v_run.run_at)
        OR EXISTS (SELECT 1 FROM tests.trans_supply_detail WHERE update_at > v_run.run_at)
        OR EXISTS (SELECT 1 FROM tests.trans_supply_visiter WHERE update_at > v_run.run_at)
        OR EXISTS (SELECT 1 FROM tests.trans_visiter_owner WHERE update_at > v_run.run_at)
    ) THEN
        RAISE EXCEPTION 'mrp_commit: MRP計算後にデータが更新されています。再計算してください'
            USING ERRCODE = 'MRP02';
    END IF;

    SELECT COUNT(*) INTO v_n FROM tests.trans_mrp_suggestion WHERE trans_mrp_run_id = p_run_id AND decision = 0;
    IF v_n > 0 AND NOT p_force THEN
        RAISE EXCEPTION 'mrp_commit: ユーザーの判断が必要な提案が % 件あります', v_n
            USING ERRCODE = 'MRP01', HINT = '採用か却下を選ぶか、p_force で要判断を却下として確定してください';
    END IF;

    DROP TABLE IF EXISTS _mrp_eff, _mrp_po;
    CREATE TEMP TABLE _mrp_eff ON COMMIT DROP AS
    WITH RECURSIVE e AS (
        SELECT s.trans_mrp_suggestion_id AS id FROM tests.trans_mrp_suggestion AS s
        WHERE s.trans_mrp_run_id = p_run_id AND s.parent_trans_mrp_suggestion_id IS NULL AND s.decision = 1
        UNION ALL
        SELECT s.trans_mrp_suggestion_id FROM tests.trans_mrp_suggestion AS s
        INNER JOIN e ON s.parent_trans_mrp_suggestion_id = e.id
        WHERE s.decision = 1
    )
    SELECT id FROM e;
    CREATE TEMP TABLE _mrp_po (stakeholder_id uuid, po_id uuid) ON COMMIT DROP;

    -- 引当をやり直す資材計画: 未引当(引当実績なし)の引当予約と購買/生産引当予約を取り消す
    UPDATE tests.trans_purchase_rez AS z SET remove = TRUE, update_user_id = v_staff, update_user_history_id = v_staff_hist
    FROM tests.trans_inventory_request AS rq
    INNER JOIN tests.trans_mrp_suggestion AS s
        ON s.trans_resource_plan_id = rq.trans_resource_plan_id AND s.trans_mrp_run_id = p_run_id
       AND s.kind IN ('PLAN_UPDATE', 'PLAN_KEEP', 'PLAN_CANCEL')
    INNER JOIN _mrp_eff AS e ON e.id = s.trans_mrp_suggestion_id
    WHERE z.trans_purchase_rez_id = rq.trans_purchase_rez_id AND rq.remove IS FALSE AND z.remove IS FALSE
      AND NOT EXISTS (SELECT 1 FROM tests.trans_inventory_apply AS ap
                      WHERE ap.trans_inventory_request_id = rq.trans_inventory_request_id AND ap.remove IS FALSE);
    UPDATE tests.trans_product_rez AS z SET remove = TRUE, update_user_id = v_staff, update_user_history_id = v_staff_hist
    FROM tests.trans_inventory_request AS rq
    INNER JOIN tests.trans_mrp_suggestion AS s
        ON s.trans_resource_plan_id = rq.trans_resource_plan_id AND s.trans_mrp_run_id = p_run_id
       AND s.kind IN ('PLAN_UPDATE', 'PLAN_KEEP', 'PLAN_CANCEL')
    INNER JOIN _mrp_eff AS e ON e.id = s.trans_mrp_suggestion_id
    WHERE z.trans_product_rez_id = rq.trans_product_rez_id AND rq.remove IS FALSE AND z.remove IS FALSE
      AND NOT EXISTS (SELECT 1 FROM tests.trans_inventory_apply AS ap
                      WHERE ap.trans_inventory_request_id = rq.trans_inventory_request_id AND ap.remove IS FALSE);
    UPDATE tests.trans_inventory_request AS rq SET remove = TRUE, update_user_id = v_staff, update_user_history_id = v_staff_hist
    FROM tests.trans_mrp_suggestion AS s
    INNER JOIN _mrp_eff AS e ON e.id = s.trans_mrp_suggestion_id
    WHERE s.trans_resource_plan_id = rq.trans_resource_plan_id AND s.trans_mrp_run_id = p_run_id
      AND s.kind IN ('PLAN_UPDATE', 'PLAN_KEEP', 'PLAN_CANCEL')
      AND rq.remove IS FALSE
      AND NOT EXISTS (SELECT 1 FROM tests.trans_inventory_apply AS ap
                      WHERE ap.trans_inventory_request_id = rq.trans_inventory_request_id AND ap.remove IS FALSE);

    -- 提案を順に反映 (seq 順 = 親が先)
    FOR r IN
        SELECT s.* FROM tests.trans_mrp_suggestion AS s
        INNER JOIN _mrp_eff AS e ON e.id = s.trans_mrp_suggestion_id
        ORDER BY s.seq
    LOOP
        CASE r.kind
        WHEN 'PLAN_NEW' THEN
            v_parent_op := COALESCE(r.parent_trans_operations_plan_id,
                (SELECT p.trans_operations_plan_id FROM tests.trans_mrp_suggestion AS p
                  WHERE p.trans_mrp_suggestion_id = r.parent_trans_mrp_suggestion_id AND p.kind = 'PRODUCTION_NEW'));
            INSERT INTO tests.trans_resource_plan (
                trans_order_detail_id, trans_unrecognized_detail_id, register_at, quantity, inventory_resavation,
                deadline, item_history_id, item_id, parent_trans_operations_plan_id,
                update_user_id, update_user_history_id)
            VALUES (
                r.trans_order_detail_id, r.trans_unrecognized_detail_id, now(), r.quantity, COALESCE(r.allocated_quantity, 0),
                r.need_at, r.item_history_id, r.item_id, v_parent_op,
                v_staff, v_staff_hist)
            RETURNING trans_resource_plan_id INTO v_rp;
            UPDATE tests.trans_mrp_suggestion SET trans_resource_plan_id = v_rp, parent_trans_operations_plan_id = v_parent_op,
                   applied_at = now() WHERE trans_mrp_suggestion_id = r.trans_mrp_suggestion_id;

        WHEN 'PLAN_UPDATE' THEN
            UPDATE tests.trans_resource_plan
            SET quantity = r.quantity, inventory_resavation = COALESCE(r.allocated_quantity, 0),
                deadline = CASE WHEN r.plan_kind = 3 THEN deadline ELSE r.need_at END,
                update_user_id = v_staff, update_user_history_id = v_staff_hist
            WHERE trans_resource_plan_id = r.trans_resource_plan_id;
            UPDATE tests.trans_mrp_suggestion SET applied_at = now() WHERE trans_mrp_suggestion_id = r.trans_mrp_suggestion_id;

        WHEN 'PLAN_CANCEL' THEN
            UPDATE tests.trans_resource_plan
            SET remove = TRUE, update_user_id = v_staff, update_user_history_id = v_staff_hist
            WHERE trans_resource_plan_id = r.trans_resource_plan_id;
            UPDATE tests.trans_mrp_suggestion SET applied_at = now() WHERE trans_mrp_suggestion_id = r.trans_mrp_suggestion_id;

        WHEN 'PURCHASE_NEW' THEN
            IF r.stakeholder_id IS NULL THEN
                RAISE EXCEPTION 'mrp_commit: 仕入先が未設定の発注提案があります (seq=%)', r.seq
                    USING ERRCODE = 'MRP04';
            END IF;
            SELECT p.trans_resource_plan_id INTO v_rp FROM tests.trans_mrp_suggestion AS p
            WHERE p.trans_mrp_suggestion_id = r.parent_trans_mrp_suggestion_id;
            SELECT po_id INTO v_po FROM _mrp_po WHERE stakeholder_id = r.stakeholder_id;
            IF v_po IS NULL THEN
                INSERT INTO tests.trans_purchase (
                    stakeholder_history_id, stakeholder_id, register_at, purchase_order_date, deadline, remarks,
                    update_user_id, update_user_history_id)
                VALUES (
                    COALESCE(tests.mrp_hist_stakeholder(r.stakeholder_id), r.stakeholder_history_id), r.stakeholder_id,
                    now(), r.release_at, r.due_at, 'MRP',
                    v_staff, v_staff_hist)
                RETURNING trans_purchase_id INTO v_po;
                INSERT INTO _mrp_po VALUES (r.stakeholder_id, v_po);
            ELSE
                UPDATE tests.trans_purchase
                SET purchase_order_date = LEAST(purchase_order_date, r.release_at), deadline = GREATEST(deadline, r.due_at)
                WHERE trans_purchase_id = v_po;
            END IF;
            INSERT INTO tests.trans_purchase_detail (
                trans_purchase_id, trans_resource_plan_id, restocking_purchase, quantity, unit_price, period,
                item_history_id, item_id, remarks, update_user_id, update_user_history_id)
            VALUES (
                v_po, v_rp, COALESCE(r.plan_kind = 3, false), r.quantity,
                CASE WHEN r.asking_price THEN 0 ELSE COALESCE(r.cost, 0) END, r.due_at,
                r.item_history_id, r.item_id,
                CONCAT_WS(' ', 'MRP', CASE WHEN r.asking_price THEN '言い値(単価未定)' END,
                          (SELECT '仕入先品番:' || ms.supplier_item_code FROM tests.mstr_item_supplier AS ms
                            WHERE ms.mstr_item_id = r.item_id AND ms.mstr_stakeholder_id = r.stakeholder_id
                              AND ms.remove IS FALSE AND ms.supplier_item_code IS NOT NULL LIMIT 1)),
                v_staff, v_staff_hist)
            RETURNING trans_purchase_detail_id INTO v_pd;
            UPDATE tests.trans_mrp_suggestion SET trans_purchase_detail_id = v_pd, applied_at = now()
            WHERE trans_mrp_suggestion_id = r.trans_mrp_suggestion_id;
            v_po := NULL;

        WHEN 'PURCHASE_RESCHEDULE' THEN
            UPDATE tests.trans_purchase_detail
            SET period = r.due_at, update_user_id = v_staff, update_user_history_id = v_staff_hist
            WHERE trans_purchase_detail_id = r.trans_purchase_detail_id;
            UPDATE tests.trans_mrp_suggestion SET applied_at = now() WHERE trans_mrp_suggestion_id = r.trans_mrp_suggestion_id;

        WHEN 'PURCHASE_CANCEL' THEN
            -- claude/133: 発注数量は書き換えず、残りをキャンセル数量にする (契約は消さない)。計画変更を記録
            PERFORM tests.mrp_cancel_purchase_detail(r.trans_purchase_detail_id, r.trans_mrp_suggestion_id, p_run_id, v_staff, v_staff_hist,
                                                     'MRP: 需要が無くなった発注の取消');
            UPDATE tests.trans_mrp_suggestion SET applied_at = now() WHERE trans_mrp_suggestion_id = r.trans_mrp_suggestion_id;

        WHEN 'PRODUCTION_NEW' THEN
            SELECT p.trans_resource_plan_id INTO v_rp FROM tests.trans_mrp_suggestion AS p
            WHERE p.trans_mrp_suggestion_id = r.parent_trans_mrp_suggestion_id;
            INSERT INTO tests.trans_operations_plan (
                trans_resource_plan_id, deadline, quantity, update_user_id, update_user_history_id)
            VALUES (v_rp, r.due_at, r.quantity, v_staff, v_staff_hist)
            RETURNING trans_operations_plan_id INTO v_op;
            FOR t IN
                SELECT * FROM tests.trans_mrp_suggestion_task
                WHERE trans_mrp_suggestion_id = r.trans_mrp_suggestion_id
                ORDER BY sequence, start_at
            LOOP
                INSERT INTO tests.trans_work_plan (
                    trans_operations_plan_id, mstr_task_id, sequence, interval_plan, start_at, completion_at,
                    mstr_equipment_available_history_id, mstr_equipment_available_id,
                    mstr_outsource_available_history_id, mstr_outsource_available_id,
                    update_user_id, update_user_history_id)
                VALUES (
                    v_op, t.mstr_task_id, t.sequence, t.interval_plan, t.start_at, t.completion_at,
                    t.mstr_equipment_available_history_id, t.mstr_equipment_available_id,
                    t.mstr_outsource_available_history_id, t.mstr_outsource_available_id,
                    v_staff, v_staff_hist)
                RETURNING trans_work_plan_id INTO v_wp;
                UPDATE tests.trans_mrp_suggestion_task SET trans_work_plan_id = v_wp
                WHERE trans_mrp_suggestion_task_id = t.trans_mrp_suggestion_task_id;
            END LOOP;
            UPDATE tests.trans_mrp_suggestion SET trans_operations_plan_id = v_op, trans_resource_plan_id = v_rp, applied_at = now()
            WHERE trans_mrp_suggestion_id = r.trans_mrp_suggestion_id;

        WHEN 'PRODUCTION_RESCHEDULE' THEN
            UPDATE tests.trans_work_plan AS wp
            SET start_at = t2.start_at, completion_at = t2.completion_at,
                mstr_equipment_available_id = CASE WHEN t2.mstr_equipment_available_id IS NOT NULL
                                                   THEN t2.mstr_equipment_available_id ELSE wp.mstr_equipment_available_id END,
                mstr_equipment_available_history_id = CASE WHEN t2.mstr_equipment_available_id IS NOT NULL
                                                   THEN t2.mstr_equipment_available_history_id ELSE wp.mstr_equipment_available_history_id END,
                interval_plan = COALESCE(t2.interval_plan, wp.interval_plan),
                update_user_id = v_staff, update_user_history_id = v_staff_hist
            FROM tests.trans_mrp_suggestion_task AS t2
            WHERE t2.trans_mrp_suggestion_id = r.trans_mrp_suggestion_id
              AND wp.trans_work_plan_id = t2.trans_work_plan_id;
            -- 外注発注済みの工程: 外注発注の納期 = その発注の最後の工程の完了 ＋ デリバリー時間
            UPDATE tests.trans_purchase_detail AS x
            SET period = y.last_end, update_user_id = v_staff, update_user_history_id = v_staff_hist
            FROM (SELECT wp.trans_purchase_detail_id,
                         MAX(wp.completion_at + COALESCE(oa.delivery_interval, INTERVAL '0')) AS last_end
                  FROM tests.trans_work_plan AS wp
                  LEFT JOIN tests.mstr_outsource_available AS oa
                      ON oa.mstr_outsource_available_id = wp.mstr_outsource_available_id
                  WHERE wp.trans_operations_plan_id = r.trans_operations_plan_id AND wp.remove IS FALSE
                    AND wp.mstr_outsource_available_id IS NOT NULL AND wp.trans_purchase_detail_id IS NOT NULL
                  GROUP BY wp.trans_purchase_detail_id) AS y
            WHERE x.trans_purchase_detail_id = y.trans_purchase_detail_id AND x.remove IS FALSE
              AND x.period IS DISTINCT FROM y.last_end;
            UPDATE tests.trans_operations_plan
            SET deadline = r.due_at, update_user_id = v_staff, update_user_history_id = v_staff_hist
            WHERE trans_operations_plan_id = r.trans_operations_plan_id;
            UPDATE tests.trans_mrp_suggestion SET applied_at = now() WHERE trans_mrp_suggestion_id = r.trans_mrp_suggestion_id;

        WHEN 'PRODUCTION_UPDATE' THEN
            -- 生産数量の変更: 未着手の生産計画だけ。着手済みは変えない。計画変更に旧・新の数量を記録する
            IF NOT EXISTS (SELECT 1 FROM tests.trans_work_record AS wr
                           INNER JOIN tests.trans_work_plan AS wp ON wp.trans_work_plan_id = wr.trans_work_plan_id
                           WHERE wp.trans_operations_plan_id = r.trans_operations_plan_id AND wr.remove IS FALSE) THEN
                UPDATE tests.trans_operations_plan AS op
                SET quantity = r.quantity, update_user_id = v_staff, update_user_history_id = v_staff_hist
                WHERE op.trans_operations_plan_id = r.trans_operations_plan_id AND op.remove IS FALSE;
                INSERT INTO tests.trans_plan_change (trans_operations_plan_id, old_quantity, new_quantity, reason,
                                                     staff_history_id, staff_id, trans_mrp_suggestion_id, reflected_trans_mrp_run_id,
                                                     update_user_id, update_user_history_id)
                VALUES (r.trans_operations_plan_id, r.old_quantity, r.quantity, 'MRP: 需要が減った未着手の生産の数量の変更',
                        v_staff_hist, v_staff, r.trans_mrp_suggestion_id, p_run_id, v_staff, v_staff_hist);
                UPDATE tests.trans_mrp_suggestion SET applied_at = now() WHERE trans_mrp_suggestion_id = r.trans_mrp_suggestion_id;
            END IF;

        WHEN 'PRODUCTION_CANCEL' THEN
            IF EXISTS (SELECT 1 FROM tests.trans_work_record AS wr
                       INNER JOIN tests.trans_work_plan AS wp ON wp.trans_work_plan_id = wr.trans_work_plan_id
                       WHERE wp.trans_operations_plan_id = r.trans_operations_plan_id AND wr.remove IS FALSE) THEN
                -- 着手済み: 打ち切り (生産数量は書き換えない。仕掛品はキャンセル後の処置で扱う)  claude/133
                UPDATE tests.trans_operations_plan AS op
                SET discontinue = TRUE, update_user_id = v_staff, update_user_history_id = v_staff_hist
                WHERE op.trans_operations_plan_id = r.trans_operations_plan_id;
                INSERT INTO tests.trans_plan_change (trans_operations_plan_id, discontinue, reason, staff_history_id, staff_id,
                                                     trans_mrp_suggestion_id, reflected_trans_mrp_run_id,
                                                     update_user_id, update_user_history_id)
                VALUES (r.trans_operations_plan_id, TRUE, 'MRP: 需要が無くなった着手済みの生産の打ち切り', v_staff_hist, v_staff,
                        r.trans_mrp_suggestion_id, p_run_id, v_staff, v_staff_hist);
            ELSE
                -- 未入荷の外注発注も取り消す (キャンセル数量で記録)  claude/133
                FOR t IN
                    SELECT x.trans_purchase_detail_id FROM tests.trans_purchase_detail AS x
                    WHERE x.remove IS FALSE
                      AND x.trans_purchase_detail_id IN (
                          SELECT wp.trans_purchase_detail_id FROM tests.trans_work_plan AS wp
                          WHERE wp.trans_operations_plan_id = r.trans_operations_plan_id AND wp.remove IS FALSE)
                      AND NOT EXISTS (SELECT 1 FROM tests.trans_purchase_rec AS pr
                                      WHERE pr.trans_purchase_detail_id = x.trans_purchase_detail_id AND pr.remove IS FALSE)
                LOOP
                    PERFORM tests.mrp_cancel_purchase_detail(t.trans_purchase_detail_id, r.trans_mrp_suggestion_id, p_run_id,
                                                             v_staff, v_staff_hist, 'MRP: 取り消した生産の外注発注');
                END LOOP;
                INSERT INTO tests.trans_plan_change (trans_operations_plan_id, discontinue, reason, staff_history_id, staff_id,
                                                     trans_mrp_suggestion_id, reflected_trans_mrp_run_id,
                                                     update_user_id, update_user_history_id)
                VALUES (r.trans_operations_plan_id, TRUE, 'MRP: 需要が無くなった未着手の生産の取消', v_staff_hist, v_staff,
                        r.trans_mrp_suggestion_id, p_run_id, v_staff, v_staff_hist);
                UPDATE tests.trans_work_plan SET remove = TRUE, update_user_id = v_staff, update_user_history_id = v_staff_hist
                WHERE trans_operations_plan_id = r.trans_operations_plan_id AND remove IS FALSE;
                UPDATE tests.trans_operations_plan SET remove = TRUE, update_user_id = v_staff, update_user_history_id = v_staff_hist
                WHERE trans_operations_plan_id = r.trans_operations_plan_id;
            END IF;
            UPDATE tests.trans_mrp_suggestion SET applied_at = now() WHERE trans_mrp_suggestion_id = r.trans_mrp_suggestion_id;

        WHEN 'OUTSOURCE_NEW', 'OUTSOURCE_OPTION' THEN
            IF r.stakeholder_id IS NULL THEN
                RAISE EXCEPTION 'mrp_commit: 外注先が未設定の外注発注提案があります (seq=%)', r.seq
                    USING ERRCODE = 'MRP04';
            END IF;
            -- 対象の生産計画
            v_op := COALESCE(r.trans_operations_plan_id,
                (SELECT p.trans_operations_plan_id FROM tests.trans_mrp_suggestion AS p
                  WHERE p.trans_mrp_suggestion_id = r.parent_trans_mrp_suggestion_id));
            SELECT op.trans_resource_plan_id, COALESCE(NULLIF(op.quantity, 0), r.quantity) INTO v_rp, v_qty
            FROM tests.trans_operations_plan AS op WHERE op.trans_operations_plan_id = v_op;
            IF r.kind = 'OUTSOURCE_OPTION' THEN
                -- 内部で計画した工程を外部に切り替える (日程はそのまま。次の再MRPで見直す)
                SELECT EXTRACT(EPOCH FROM COALESCE(oa.delivery_interval, INTERVAL '0')) / 3600 INTO v_dh
                FROM tests.mstr_outsource_available AS oa WHERE oa.mstr_outsource_available_id = r.mstr_outsource_available_id;
                UPDATE tests.trans_mrp_suggestion_task AS tk
                SET mstr_equipment_available_id = NULL, mstr_equipment_available_history_id = NULL,
                    mstr_outsource_available_id = r.mstr_outsource_available_id,
                    mstr_outsource_available_history_id = r.mstr_outsource_available_history_id,
                    outsource_trans_mrp_suggestion_id = r.trans_mrp_suggestion_id, cost = r.cost
                WHERE tk.trans_mrp_suggestion_task_id = r.trans_mrp_suggestion_task_id
                RETURNING tk.trans_work_plan_id INTO v_wp;
                CONTINUE WHEN v_wp IS NULL;
                UPDATE tests.trans_work_plan
                SET mstr_equipment_available_id = NULL, mstr_equipment_available_history_id = NULL,
                    mstr_outsource_available_id = r.mstr_outsource_available_id,
                    mstr_outsource_available_history_id = r.mstr_outsource_available_history_id,
                    update_user_id = v_staff, update_user_history_id = v_staff_hist
                WHERE trans_work_plan_id = v_wp;
                SELECT wp.start_at, wp.completion_at + make_interval(secs => (COALESCE(v_dh, 0) * 3600)::double precision)
                INTO r.release_at, r.due_at FROM tests.trans_work_plan AS wp WHERE wp.trans_work_plan_id = v_wp;
            END IF;
            SELECT po_id INTO v_po FROM _mrp_po WHERE stakeholder_id = r.stakeholder_id;
            IF v_po IS NULL THEN
                INSERT INTO tests.trans_purchase (
                    stakeholder_history_id, stakeholder_id, register_at, purchase_order_date, deadline, remarks,
                    update_user_id, update_user_history_id)
                VALUES (
                    COALESCE(tests.mrp_hist_stakeholder(r.stakeholder_id), r.stakeholder_history_id), r.stakeholder_id,
                    now(), r.release_at, r.due_at, 'MRP', v_staff, v_staff_hist)
                RETURNING trans_purchase_id INTO v_po;
                INSERT INTO _mrp_po VALUES (r.stakeholder_id, v_po);
            ELSE
                UPDATE tests.trans_purchase
                SET purchase_order_date = LEAST(purchase_order_date, r.release_at), deadline = GREATEST(deadline, r.due_at)
                WHERE trans_purchase_id = v_po;
            END IF;
            INSERT INTO tests.trans_purchase_detail (
                trans_purchase_id, trans_resource_plan_id, restocking_purchase, quantity, unit_price, period,
                material_supply, paid_supply,
                item_history_id, item_id, remarks, update_user_id, update_user_history_id)
            VALUES (
                v_po, v_rp, FALSE, v_qty, COALESCE(r.cost, 0), r.due_at,
                -- 資材支給区分・有償支給区分: 対象の工程の利用可能外部から
                COALESCE((SELECT BOOL_OR(oa.material_supply) FROM tests.trans_mrp_suggestion_task AS tk
                          INNER JOIN tests.mstr_outsource_available AS oa
                              ON oa.mstr_outsource_available_id = COALESCE(tk.mstr_outsource_available_id, r.mstr_outsource_available_id)
                          WHERE tk.trans_mrp_suggestion_id = r.trans_mrp_suggestion_id
                             OR tk.outsource_trans_mrp_suggestion_id = r.trans_mrp_suggestion_id
                             OR tk.trans_mrp_suggestion_task_id = r.trans_mrp_suggestion_task_id), FALSE),
                COALESCE((SELECT BOOL_OR(oa.paid_supply) FROM tests.trans_mrp_suggestion_task AS tk
                          INNER JOIN tests.mstr_outsource_available AS oa
                              ON oa.mstr_outsource_available_id = COALESCE(tk.mstr_outsource_available_id, r.mstr_outsource_available_id)
                          WHERE tk.trans_mrp_suggestion_id = r.trans_mrp_suggestion_id
                             OR tk.outsource_trans_mrp_suggestion_id = r.trans_mrp_suggestion_id
                             OR tk.trans_mrp_suggestion_task_id = r.trans_mrp_suggestion_task_id), FALSE),
                r.item_history_id, r.item_id, 'MRP 外注加工', v_staff, v_staff_hist)
            RETURNING trans_purchase_detail_id INTO v_pd;
            -- 対象の生産計画明細に外注発注明細を付ける (外注発注明細から参照される = 外注加工)
            UPDATE tests.trans_work_plan AS wp
            SET trans_purchase_detail_id = v_pd, update_user_id = v_staff, update_user_history_id = v_staff_hist
            WHERE wp.trans_work_plan_id IN (
                SELECT tk.trans_work_plan_id FROM tests.trans_mrp_suggestion_task AS tk
                WHERE (tk.trans_mrp_suggestion_id = r.trans_mrp_suggestion_id
                       OR tk.outsource_trans_mrp_suggestion_id = r.trans_mrp_suggestion_id)
                  AND tk.trans_work_plan_id IS NOT NULL);
            UPDATE tests.trans_mrp_suggestion SET trans_purchase_detail_id = v_pd, trans_operations_plan_id = v_op,
                   trans_resource_plan_id = v_rp, applied_at = now()
            WHERE trans_mrp_suggestion_id = r.trans_mrp_suggestion_id;
            v_po := NULL;

        WHEN 'OUTSOURCE_CANCEL' THEN
            -- claude/133: 発注数量は書き換えず、残りをキャンセル数量にする。未入荷なら工程計画からも外す
            SELECT COALESCE(SUM(quantity), 0) INTO v_rec FROM tests.trans_purchase_rec
            WHERE trans_purchase_detail_id = r.trans_purchase_detail_id AND remove IS FALSE;
            PERFORM tests.mrp_cancel_purchase_detail(r.trans_purchase_detail_id, r.trans_mrp_suggestion_id, p_run_id, v_staff, v_staff_hist,
                                                     'MRP: 内部に戻した工程の外注発注の取消');
            IF v_rec = 0 THEN
                UPDATE tests.trans_work_plan SET trans_purchase_detail_id = NULL, update_user_id = v_staff, update_user_history_id = v_staff_hist
                WHERE trans_purchase_detail_id = r.trans_purchase_detail_id;
            END IF;
            UPDATE tests.trans_mrp_suggestion SET applied_at = now() WHERE trans_mrp_suggestion_id = r.trans_mrp_suggestion_id;

        ELSE
            NULL;   -- PLAN_KEEP / EXC_* は反映なし
        END CASE;
    END LOOP;

    -- ペギング → 引当予約 (在庫: 予約のみ / 発注: 購買引当予約 / 生産: 最終工程の生産引当予約)
    FOR r IN
        SELECT pg.*, ds.trans_resource_plan_id AS rp_id,
               ss.trans_purchase_detail_id AS new_pd, ss.trans_operations_plan_id AS new_op,
               (pg.supply_trans_mrp_suggestion_id IS NULL OR es.id IS NOT NULL) AS supply_ok
        FROM tests.trans_mrp_pegging AS pg
        INNER JOIN tests.trans_mrp_suggestion AS ds
            ON ds.trans_mrp_suggestion_id = pg.demand_trans_mrp_suggestion_id
        INNER JOIN _mrp_eff AS ed ON ed.id = ds.trans_mrp_suggestion_id
        LEFT JOIN tests.trans_mrp_suggestion AS ss
            ON ss.trans_mrp_suggestion_id = pg.supply_trans_mrp_suggestion_id
        LEFT JOIN _mrp_eff AS es ON es.id = pg.supply_trans_mrp_suggestion_id
        WHERE pg.trans_mrp_run_id = p_run_id AND pg.quantity > 0 AND pg.remove IS FALSE
          AND ds.kind IN ('PLAN_NEW', 'PLAN_UPDATE', 'PLAN_KEEP')
    LOOP
        CONTINUE WHEN NOT r.supply_ok OR r.rp_id IS NULL;
        -- 顧客支給 (claude/133): 支給明細を充てる資材計画につなぐ。支給予定(6)は引当予約を作らない
        IF r.trans_supply_detail_id IS NOT NULL THEN
            UPDATE tests.trans_supply_detail
            SET trans_resource_plan_id = r.rp_id, update_user_id = v_staff, update_user_history_id = v_staff_hist
            WHERE trans_supply_detail_id = r.trans_supply_detail_id AND trans_resource_plan_id IS NULL;
        END IF;
        CONTINUE WHEN r.supply_kind = 6;
        v_pr := NULL; v_prod := NULL;
        -- 元の資材計画が取消済みの既存供給は、新しい需要に付け替える
        IF r.supply_kind = 2 THEN
            UPDATE tests.trans_purchase_detail AS x SET trans_resource_plan_id = r.rp_id,
                   update_user_id = v_staff, update_user_history_id = v_staff_hist
            WHERE x.trans_purchase_detail_id = r.trans_purchase_detail_id AND x.restocking_purchase IS NOT TRUE
              AND (x.trans_resource_plan_id IS NULL OR NOT EXISTS (
                   SELECT 1 FROM tests.trans_resource_plan AS y
                   WHERE y.trans_resource_plan_id = x.trans_resource_plan_id AND y.remove IS FALSE));
        ELSIF r.supply_kind = 3 THEN
            UPDATE tests.trans_operations_plan AS x SET trans_resource_plan_id = r.rp_id,
                   update_user_id = v_staff, update_user_history_id = v_staff_hist
            WHERE x.trans_operations_plan_id = r.trans_operations_plan_id
              AND NOT EXISTS (
                   SELECT 1 FROM tests.trans_resource_plan AS y
                   WHERE y.trans_resource_plan_id = x.trans_resource_plan_id AND y.remove IS FALSE);
        END IF;
        IF r.supply_kind IN (2, 4) THEN
            v_pd := COALESCE(r.trans_purchase_detail_id, r.new_pd);
            CONTINUE WHEN v_pd IS NULL;
            INSERT INTO tests.trans_purchase_rez (trans_purchase_detail_id, update_user_id, update_user_history_id)
            VALUES (v_pd, v_staff, v_staff_hist)
            RETURNING trans_purchase_rez_id INTO v_pr;
        ELSIF r.supply_kind IN (3, 5) THEN
            v_op := COALESCE(r.trans_operations_plan_id, r.new_op);
            v_wp := NULL;
            SELECT wp.trans_work_plan_id INTO v_wp FROM tests.trans_work_plan AS wp
            WHERE wp.trans_operations_plan_id = v_op AND wp.remove IS FALSE
            ORDER BY wp.sequence DESC NULLS LAST, wp.completion_at DESC NULLS LAST LIMIT 1;
            IF v_wp IS NOT NULL THEN
                INSERT INTO tests.trans_product_rez (trans_work_plan_id, update_user_id, update_user_history_id)
                VALUES (v_wp, v_staff, v_staff_hist)
                RETURNING trans_product_rez_id INTO v_prod;
            END IF;
        END IF;
        INSERT INTO tests.trans_inventory_request (
            register_at, register_plan_at, trans_purchase_rez_id, trans_product_rez_id, quantity,
            staff_history_id, staff_id, trans_resource_plan_id, update_user_id, update_user_history_id)
        VALUES (
            now(), COALESCE(r.need_at, now()), v_pr, v_prod, r.quantity,
            v_staff_hist, v_staff, r.rp_id, v_staff, v_staff_hist);
    END LOOP;

    -- 反映した計画変更 (claude/133): 再MRPで、計算より前に登録された未反映の計画変更
    --   範囲指定なら、その受注明細(生産計画の変更はその受注明細)の分だけ。受注MRPは既存の計画を凍結するので反映しない
    IF v_run.run_mode = 2 THEN
        SELECT array_agg(x::uuid) INTO v_ids
        FROM jsonb_array_elements_text(CASE WHEN jsonb_typeof(v_run.params->'order_detail_ids') = 'array'
                                            THEN v_run.params->'order_detail_ids' END) AS x;
        UPDATE tests.trans_plan_change AS pc
        SET reflected_trans_mrp_run_id = p_run_id, update_user_id = v_staff, update_user_history_id = v_staff_hist
        FROM tests.v_plan_change_unreflected AS u
        WHERE u.trans_plan_change_id = pc.trans_plan_change_id AND u.change_at <= v_run.run_at
          AND (v_ids IS NULL OR u.root_trans_order_detail_id = ANY (v_ids));
    END IF;

    UPDATE tests.trans_mrp_run
    SET status = 1, committed_at = now(), update_user_id = v_staff, update_user_history_id = v_staff_hist
    WHERE trans_mrp_run_id = p_run_id;
    SELECT * INTO v_run FROM tests.trans_mrp_run WHERE trans_mrp_run_id = p_run_id;
    RETURN v_run;
END
$$ LANGUAGE plpgsql VOLATILE;


-- 20261216_0002 シミュレーションの条件を取り出すビュー(v_sim_*)と simulation_snapshot の DDL(差分)
-- 決定: issue/202612.md#20261215_0001 の 5.1。読み取り専用(表は増えない)。
-- 既存の DB に当てるときだけ使う(取り込み後は 06 に入る)。\getenv db_test_svr DB_TEST_SVR / \connect :"db_test_svr" で当てる。
\getenv db_test_svr DB_TEST_SVR
\connect :"db_test_svr"
SET search_path TO tests, public;

-- 1. 設備 × 日: 稼働の開始・稼働時間・休日。設備が使える工程(task_ids)
CREATE OR REPLACE VIEW tests.v_sim_equipment_day AS
SELECT
    wc.mstr_work_calendar_id
    , wc.symbol
    , wc.mstr_equipment_id AS equipment_id
    , e.code AS equipment_code
    , wc.work_date
    , wc.start_time
    , ROUND(EXTRACT(EPOCH FROM wc.work_interval) / 3600, 2) AS work_hours
    , COALESCE(wc.holiday, FALSE) AS holiday
    , ARRAY(
        SELECT DISTINCT tl.mstr_task_id
        FROM tests.mstr_equipment_available AS ea
        INNER JOIN tests.mstr_task_location AS tl
            ON tl.mstr_task_location_id = ea.mstr_task_location_id AND tl.remove IS FALSE
        WHERE ea.mstr_equipment_id = e.mstr_equipment_id AND ea.remove IS FALSE
        ORDER BY 1
      ) AS task_ids
FROM tests.mstr_work_calendar AS wc
INNER JOIN tests.mstr_equipment AS e ON e.mstr_equipment_id = wc.mstr_equipment_id AND e.remove IS FALSE
WHERE wc.remove IS FALSE;

COMMENT ON VIEW tests.v_sim_equipment_day IS '@primaryKey mstr_work_calendar_id
@unique symbol
@foreignKey (equipment_id) references mstr_equipment (mstr_equipment_id)
シミュレーション用: 設備 × 日の稼働(開始・稼働時間・休日)と、設備が使える工程';
COMMENT ON COLUMN tests.v_sim_equipment_day.equipment_id IS '設備ID';
COMMENT ON COLUMN tests.v_sim_equipment_day.equipment_code IS '設備コード';
COMMENT ON COLUMN tests.v_sim_equipment_day.work_date IS '稼働日';
COMMENT ON COLUMN tests.v_sim_equipment_day.start_time IS '稼働開始';
COMMENT ON COLUMN tests.v_sim_equipment_day.work_hours IS '稼働時間(時間)';
COMMENT ON COLUMN tests.v_sim_equipment_day.holiday IS '休日';
COMMENT ON COLUMN tests.v_sim_equipment_day.task_ids IS '設備が使える工程(工程ID)';

-- 2. 品目 × 工程: 工程の順・標準時間・使える設備・外注
CREATE OR REPLACE VIEW tests.v_sim_item_route AS
SELECT
    iot.mstr_item_operation_task_id
    , iot.symbol
    , iot.mstr_item_id AS item_id
    , i.code AS item_code
    , iot.sequence
    , ot.mstr_task_id AS task_id
    , t.code AS task_code
    , t.mstr_task_group_id AS task_group_id
    , tests.mrp_task_hours(iot.mstr_item_id, ot.mstr_task_id) AS standard_hours
    , ARRAY(
        SELECT DISTINCT ea.mstr_equipment_id
        FROM tests.mstr_task_location AS tl
        INNER JOIN tests.mstr_equipment_available AS ea
            ON ea.mstr_task_location_id = tl.mstr_task_location_id AND ea.remove IS FALSE
        WHERE tl.mstr_task_id = ot.mstr_task_id AND tl.remove IS FALSE
        ORDER BY 1
      ) AS equipment_ids
    , EXISTS (SELECT 1 FROM tests.mstr_task_location AS tl
              INNER JOIN tests.mstr_outsource_available AS oa
                  ON oa.mstr_task_location_id = tl.mstr_task_location_id AND oa.remove IS FALSE
              WHERE tl.mstr_task_id = ot.mstr_task_id AND tl.remove IS FALSE) AS outsourceable
    , (NOT EXISTS (SELECT 1 FROM tests.mstr_task_location AS tl
                   INNER JOIN tests.mstr_equipment_available AS ea
                       ON ea.mstr_task_location_id = tl.mstr_task_location_id AND ea.remove IS FALSE
                   WHERE tl.mstr_task_id = ot.mstr_task_id AND tl.remove IS FALSE)
       AND EXISTS (SELECT 1 FROM tests.mstr_task_location AS tl
                   INNER JOIN tests.mstr_outsource_available AS oa
                       ON oa.mstr_task_location_id = tl.mstr_task_location_id AND oa.remove IS FALSE
                   WHERE tl.mstr_task_id = ot.mstr_task_id AND tl.remove IS FALSE)) AS fully_outsourced
    , (SELECT MIN(EXTRACT(EPOCH FROM ea.delivery_interval) / 3600)
       FROM tests.mstr_task_location AS tl
       INNER JOIN tests.mstr_equipment_available AS ea
           ON ea.mstr_task_location_id = tl.mstr_task_location_id AND ea.remove IS FALSE
       WHERE tl.mstr_task_id = ot.mstr_task_id AND tl.remove IS FALSE) AS equipment_delivery_hours
    , (SELECT MIN(EXTRACT(EPOCH FROM oa.delivery_interval) / 3600)
       FROM tests.mstr_task_location AS tl
       INNER JOIN tests.mstr_outsource_available AS oa
           ON oa.mstr_task_location_id = tl.mstr_task_location_id AND oa.remove IS FALSE
       WHERE tl.mstr_task_id = ot.mstr_task_id AND tl.remove IS FALSE) AS outsource_delivery_hours
    , (SELECT MIN(c.cost)
       FROM tests.mstr_item_task_cost AS c
       INNER JOIN tests.mstr_task_location AS tl
           ON tl.mstr_task_location_id = c.mstr_task_location_id AND tl.remove IS FALSE
       WHERE c.mstr_item_id = iot.mstr_item_id AND tl.mstr_task_id = ot.mstr_task_id AND c.remove IS FALSE) AS task_cost
FROM tests.mstr_item_operation_task AS iot
INNER JOIN tests.mstr_operation_task AS ot
    ON ot.mstr_operation_task_id = iot.mstr_operation_task_id AND ot.remove IS FALSE
INNER JOIN tests.mstr_task AS t ON t.mstr_task_id = ot.mstr_task_id AND t.remove IS FALSE
INNER JOIN tests.mstr_item AS i ON i.mstr_item_id = iot.mstr_item_id AND i.remove IS FALSE
WHERE iot.remove IS FALSE;

COMMENT ON VIEW tests.v_sim_item_route IS '@primaryKey mstr_item_operation_task_id
@unique symbol
@foreignKey (item_id) references mstr_item (mstr_item_id)
@foreignKey (task_id) references mstr_task (mstr_task_id)
シミュレーション用: 品目 × 工程(順・標準時間・使える設備・外注)';
COMMENT ON COLUMN tests.v_sim_item_route.item_id IS '品目ID';
COMMENT ON COLUMN tests.v_sim_item_route.item_code IS '品目コード';
COMMENT ON COLUMN tests.v_sim_item_route.sequence IS '工程の順';
COMMENT ON COLUMN tests.v_sim_item_route.task_id IS '工程ID';
COMMENT ON COLUMN tests.v_sim_item_route.task_code IS '工程コード';
COMMENT ON COLUMN tests.v_sim_item_route.task_group_id IS '工程区分ID';
COMMENT ON COLUMN tests.v_sim_item_route.standard_hours IS '標準時間(時間。MRP の mrp_task_hours と同じ)';
COMMENT ON COLUMN tests.v_sim_item_route.equipment_ids IS '使える設備ID';
COMMENT ON COLUMN tests.v_sim_item_route.outsourceable IS '外注できる';
COMMENT ON COLUMN tests.v_sim_item_route.fully_outsourced IS '完全委託(使える設備が無く、外注だけ)';
COMMENT ON COLUMN tests.v_sim_item_route.equipment_delivery_hours IS '設備のデリバリー時間(時間。最短)';
COMMENT ON COLUMN tests.v_sim_item_route.outsource_delivery_hours IS '外注のデリバリー時間(時間。最短)';
COMMENT ON COLUMN tests.v_sim_item_route.task_cost IS '工程の単価(工程場所が複数のときは最小)';

-- 3. 部品表: 親 → 子の員数
CREATE OR REPLACE VIEW tests.v_sim_item_bom AS
SELECT
    tr.mstr_item_tree_id
    , tr.symbol
    , tr.parent_mstr_item_id AS parent_item_id
    , tr.mstr_item_id AS child_item_id
    , tr.quantity
    , EXISTS (SELECT 1 FROM tests.mstr_item_operation_task AS iot
              WHERE iot.mstr_item_id = tr.mstr_item_id AND iot.remove IS FALSE) AS child_has_route
    , EXISTS (SELECT 1 FROM tests.mstr_item_supplier AS s
              WHERE s.mstr_item_id = tr.mstr_item_id AND s.remove IS FALSE) AS child_has_supplier
FROM tests.mstr_item_tree AS tr
WHERE tr.remove IS FALSE AND tr.parent_mstr_item_id IS NOT NULL;

COMMENT ON VIEW tests.v_sim_item_bom IS '@primaryKey mstr_item_tree_id
@unique symbol
@foreignKey (parent_item_id) references mstr_item (mstr_item_id)
@foreignKey (child_item_id) references mstr_item (mstr_item_id)
シミュレーション用: 部品表(親 → 子の員数)';
COMMENT ON COLUMN tests.v_sim_item_bom.parent_item_id IS '親の品目ID';
COMMENT ON COLUMN tests.v_sim_item_bom.child_item_id IS '子の品目ID';
COMMENT ON COLUMN tests.v_sim_item_bom.quantity IS '員数';
COMMENT ON COLUMN tests.v_sim_item_bom.child_has_route IS '子に工程がある(自社で作る)';
COMMENT ON COLUMN tests.v_sim_item_bom.child_has_supplier IS '子に仕入先がある(買う)';

-- 4. 品目 × 仕入先: 納期・単価・言い値(単価が無いのと区別するため、言い値は boolean)
CREATE OR REPLACE VIEW tests.v_sim_item_supplier AS
SELECT
    s.mstr_item_supplier_id
    , s.symbol
    , s.mstr_item_id AS item_id
    , s.mstr_stakeholder_id AS supplier_id
    , COALESCE(s.priority, 1) AS priority
    , ROUND(EXTRACT(EPOCH FROM s.delivery_time) / 3600, 2) AS delivery_hours
    , ROUND(EXTRACT(EPOCH FROM s.quality_inspection_time) / 3600, 2) AS inspection_hours
    , s.minimum_lot_size
    , s.cost
    , COALESCE(s.asking_price, FALSE) AS asking_price
FROM tests.mstr_item_supplier AS s
WHERE s.remove IS FALSE;

COMMENT ON VIEW tests.v_sim_item_supplier IS '@primaryKey mstr_item_supplier_id
@unique symbol
@foreignKey (item_id) references mstr_item (mstr_item_id)
@foreignKey (supplier_id) references mstr_stakeholder (mstr_stakeholder_id)
シミュレーション用: 品目 × 仕入先(納期・単価・言い値)';
COMMENT ON COLUMN tests.v_sim_item_supplier.item_id IS '品目ID';
COMMENT ON COLUMN tests.v_sim_item_supplier.supplier_id IS '仕入先ID';
COMMENT ON COLUMN tests.v_sim_item_supplier.priority IS '優先順位';
COMMENT ON COLUMN tests.v_sim_item_supplier.delivery_hours IS '納期(時間)';
COMMENT ON COLUMN tests.v_sim_item_supplier.inspection_hours IS '受入検査(時間)';
COMMENT ON COLUMN tests.v_sim_item_supplier.minimum_lot_size IS '最小ロット';
COMMENT ON COLUMN tests.v_sim_item_supplier.cost IS '単価(仕入先の通貨のまま)';
COMMENT ON COLUMN tests.v_sim_item_supplier.asking_price IS '言い値(単価は毎回確認する。原価に使わない)';

-- 5. 未出荷の受注明細: 残・停止・納期(MRP が見る順)・金額
CREATE OR REPLACE VIEW tests.v_sim_open_order AS
SELECT
    b.trans_order_detail_id
    , b.symbol
    , b.trans_order_id
    , o.order_number
    , o.stakeholder_id AS customer_id
    , b.item_id
    , i.code AS item_code
    , b.remaining_quantity
    , b.open_quantity
    , b.stop
    , b.customer_property
    , COALESCE(od.deadline, o.deadline, od.delivery_date, o.delivery_date) AS due_at
    , a.currency_code
    , a.amount
    , a.amount_base
    , COALESCE(a.provisional, FALSE) AS provisional
FROM tests.v_order_detail_balance AS b
INNER JOIN tests.trans_order_detail AS od ON od.trans_order_detail_id = b.trans_order_detail_id
INNER JOIN tests.trans_order AS o ON o.trans_order_id = od.trans_order_id AND o.remove IS FALSE
INNER JOIN tests.mstr_item AS i ON i.mstr_item_id = b.item_id
LEFT JOIN tests.v_order_detail_amount AS a ON a.trans_order_detail_id = b.trans_order_detail_id
WHERE b.remaining_quantity > 0 AND NOT b.cancel_closed;

COMMENT ON VIEW tests.v_sim_open_order IS '@primaryKey trans_order_detail_id
@unique symbol
@foreignKey (trans_order_detail_id) references trans_order_detail (trans_order_detail_id)
@foreignKey (trans_order_id) references trans_order (trans_order_id)
@foreignKey (customer_id) references mstr_stakeholder (mstr_stakeholder_id)
@foreignKey (item_id) references mstr_item (mstr_item_id)
シミュレーション用: 未出荷の受注明細(残・停止・納期・金額)';
COMMENT ON COLUMN tests.v_sim_open_order.order_number IS '受注番号';
COMMENT ON COLUMN tests.v_sim_open_order.customer_id IS '顧客ID';
COMMENT ON COLUMN tests.v_sim_open_order.item_id IS '品目ID';
COMMENT ON COLUMN tests.v_sim_open_order.item_code IS '品目コード';
COMMENT ON COLUMN tests.v_sim_open_order.remaining_quantity IS '残(停止中も数える)';
COMMENT ON COLUMN tests.v_sim_open_order.open_quantity IS '生産・出荷の対象の残(停止中は 0)';
COMMENT ON COLUMN tests.v_sim_open_order.stop IS '停止';
COMMENT ON COLUMN tests.v_sim_open_order.customer_property IS '顧客の所有';
COMMENT ON COLUMN tests.v_sim_open_order.due_at IS 'MRP が見る納期(明細の完了期限 → 受注の完了期限 → 明細の出荷納期 → 受注の出荷納期)';
COMMENT ON COLUMN tests.v_sim_open_order.currency_code IS '通貨コード';
COMMENT ON COLUMN tests.v_sim_open_order.amount IS '金額(取引の通貨のまま)';
COMMENT ON COLUMN tests.v_sim_open_order.amount_base IS '基準通貨の金額(目安。レートが無ければ NULL)';
COMMENT ON COLUMN tests.v_sim_open_order.provisional IS '仮のレート';

-- 6. 生産計画の進み: 工程ごとの予定と実績(終わっていない計画だけ)
CREATE OR REPLACE VIEW tests.v_sim_plan AS
SELECT
    wp.trans_work_plan_id
    , wp.symbol
    , op.trans_operations_plan_id
    , rp.item_id
    , tests.mrp_root_order_detail(rp.trans_resource_plan_id) AS root_order_detail_id
    , COALESCE(op.quantity, 0) AS quantity
    , op.deadline
    , COALESCE(wp.sequence, 1) AS sequence
    , wp.mstr_task_id AS task_id
    , ROUND(EXTRACT(EPOCH FROM wp.interval_plan) / 3600, 2) AS planned_hours
    , COALESCE(wr.qty, 0) AS done_quantity
    , wp.start_at
    , wp.completion_at
    , ea.mstr_equipment_id AS equipment_id
    , (wp.trans_purchase_detail_id IS NOT NULL) AS is_outsource
FROM tests.trans_work_plan AS wp
INNER JOIN tests.trans_operations_plan AS op
    ON op.trans_operations_plan_id = wp.trans_operations_plan_id AND op.remove IS FALSE
    AND op.stop IS NOT TRUE AND op.discontinue IS NOT TRUE
INNER JOIN tests.trans_resource_plan AS rp
    ON rp.trans_resource_plan_id = op.trans_resource_plan_id AND rp.remove IS FALSE
LEFT JOIN tests.mstr_equipment_available AS ea
    ON ea.mstr_equipment_available_id = wp.mstr_equipment_available_id
LEFT JOIN LATERAL (
    SELECT SUM(r.qty) AS qty
    FROM tests.trans_work_record AS r
    WHERE r.trans_work_plan_id = wp.trans_work_plan_id AND r.remove IS FALSE
) AS wr ON TRUE
WHERE wp.remove IS FALSE
  AND COALESCE(wr.qty, 0) < COALESCE(op.quantity, 0);

COMMENT ON VIEW tests.v_sim_plan IS '@primaryKey trans_work_plan_id
@unique symbol
@foreignKey (trans_work_plan_id) references trans_work_plan (trans_work_plan_id)
@foreignKey (trans_operations_plan_id) references trans_operations_plan (trans_operations_plan_id)
@foreignKey (item_id) references mstr_item (mstr_item_id)
@foreignKey (task_id) references mstr_task (mstr_task_id)
シミュレーション用: 終わっていない生産計画の工程(予定・実績の数量)。停止・打ち切りは含まない';
COMMENT ON COLUMN tests.v_sim_plan.trans_operations_plan_id IS '生産計画ID';
COMMENT ON COLUMN tests.v_sim_plan.item_id IS '品目ID';
COMMENT ON COLUMN tests.v_sim_plan.root_order_detail_id IS '最上位の受注明細ID';
COMMENT ON COLUMN tests.v_sim_plan.quantity IS '計画数量';
COMMENT ON COLUMN tests.v_sim_plan.deadline IS '完了期限';
COMMENT ON COLUMN tests.v_sim_plan.sequence IS '工程順';
COMMENT ON COLUMN tests.v_sim_plan.task_id IS '工程ID';
COMMENT ON COLUMN tests.v_sim_plan.planned_hours IS '予定作業時間(時間)';
COMMENT ON COLUMN tests.v_sim_plan.done_quantity IS '実績の数量';
COMMENT ON COLUMN tests.v_sim_plan.start_at IS '開始予定';
COMMENT ON COLUMN tests.v_sim_plan.completion_at IS '完了予定';
COMMENT ON COLUMN tests.v_sim_plan.equipment_id IS '割り当てた設備ID';
COMMENT ON COLUMN tests.v_sim_plan.is_outsource IS '外注';

-- 7. 仕掛・在庫のロット: 場所・数量・仕上がりか・押さえ・社外の所有
CREATE OR REPLACE VIEW tests.v_sim_wip AS
SELECT
    vi.trans_visiter_id
    , vi.symbol
    , vi.item_id
    , l.mstr_location_id AS location_id
    , vi.quantity
    , vi.finished
    , vi.held
    , EXISTS (SELECT 1 FROM tests.trans_visiter_owner AS ow
              WHERE ow.trans_visiter_id = vi.trans_visiter_id AND ow.remove IS FALSE
                AND ow.owner_stakeholder_id IS NOT NULL) AS external_owned
FROM tests.v_mrp_visiter_item AS vi
INNER JOIN tests.v_visiter_lot AS l ON l.trans_visiter_id = vi.trans_visiter_id
WHERE vi.quantity > 0 AND vi.item_id IS NOT NULL AND vi.item_count = 1;

COMMENT ON VIEW tests.v_sim_wip IS '@primaryKey trans_visiter_id
@unique symbol
@foreignKey (trans_visiter_id) references trans_visiter (trans_visiter_id)
@foreignKey (item_id) references mstr_item (mstr_item_id)
シミュレーション用: 仕掛・在庫のロット(数量・場所・押さえ・社外の所有)';
COMMENT ON COLUMN tests.v_sim_wip.item_id IS '品目ID';
COMMENT ON COLUMN tests.v_sim_wip.location_id IS '場所ID';
COMMENT ON COLUMN tests.v_sim_wip.quantity IS '数量';
COMMENT ON COLUMN tests.v_sim_wip.finished IS '仕上がり(最後の工程を終えた物・購入品)。false は仕掛';
COMMENT ON COLUMN tests.v_sim_wip.held IS '押さえ(仮止め・未完了の異常あり)。使えない';
COMMENT ON COLUMN tests.v_sim_wip.external_owned IS '社外の所有(顧客・発注先)。使える在庫に数えない';

-- 8. これから届くもの: 発注(購入・外注)と顧客の支給予定
CREATE OR REPLACE VIEW tests.v_sim_supply AS
SELECT
    pb.trans_purchase_detail_id AS source_id
    , pb.symbol
    , pb.item_id
    , p.stakeholder_id AS supplier_id
    , pb.open_quantity AS quantity
    , COALESCE(pd.period, p.deadline) AS due_at
    , (NOT pb.is_outsource) AS is_purchase
    , pb.is_outsource
    , FALSE AS is_customer_supply
FROM tests.v_purchase_detail_balance AS pb
INNER JOIN tests.trans_purchase_detail AS pd ON pd.trans_purchase_detail_id = pb.trans_purchase_detail_id
INNER JOIN tests.trans_purchase AS p ON p.trans_purchase_id = pd.trans_purchase_id AND p.remove IS FALSE
WHERE pb.open_quantity > 0 AND NOT pb.cancel_closed
UNION ALL
SELECT
    sb.trans_supply_detail_id
    , sb.symbol
    , sb.item_id
    , sb.stakeholder_id
    , sb.remaining_quantity
    , sb.scheduled_at
    , FALSE
    , FALSE
    , TRUE
FROM tests.v_supply_detail_balance AS sb
WHERE sb.receive AND sb.remaining_quantity > 0;

COMMENT ON VIEW tests.v_sim_supply IS '@primaryKey source_id
@unique symbol
@foreignKey (item_id) references mstr_item (mstr_item_id)
@foreignKey (supplier_id) references mstr_stakeholder (mstr_stakeholder_id)
シミュレーション用: これから届くもの(購入・外注の戻り・顧客の支給予定)';
COMMENT ON COLUMN tests.v_sim_supply.source_id IS '元のID(発注明細・支給明細)';
COMMENT ON COLUMN tests.v_sim_supply.item_id IS '品目ID';
COMMENT ON COLUMN tests.v_sim_supply.supplier_id IS '仕入先・外注先・顧客のID';
COMMENT ON COLUMN tests.v_sim_supply.quantity IS '届く数量(未受入)';
COMMENT ON COLUMN tests.v_sim_supply.due_at IS '届く予定';
COMMENT ON COLUMN tests.v_sim_supply.is_purchase IS '購入';
COMMENT ON COLUMN tests.v_sim_supply.is_outsource IS '外注の戻り';
COMMENT ON COLUMN tests.v_sim_supply.is_customer_supply IS '顧客の支給予定';

-- 9. 統計(実績から求める。根拠のない仮定は置かない): 工程の実績 ÷ 標準・不良率
CREATE OR REPLACE VIEW tests.v_sim_calibration_task AS
WITH rec AS (
    SELECT
        rp.item_id
        , wp.mstr_task_id AS task_id
        , wr.trans_work_record_id
        , wr.qty
        , EXTRACT(EPOCH FROM (wr.stop_at - wr.start_at)) / 3600 AS actual_hours
        , tests.mrp_task_hours(rp.item_id, wp.mstr_task_id) AS std_hours
    FROM tests.trans_work_record AS wr
    INNER JOIN tests.trans_work_plan AS wp ON wp.trans_work_plan_id = wr.trans_work_plan_id
    INNER JOIN tests.trans_operations_plan AS op ON op.trans_operations_plan_id = wp.trans_operations_plan_id
    INNER JOIN tests.trans_resource_plan AS rp ON rp.trans_resource_plan_id = op.trans_resource_plan_id
    WHERE wr.remove IS FALSE AND COALESCE(wr.qty, 0) > 0 AND wr.stop_at > wr.start_at
), bad AS (
    SELECT cw.trans_work_record_id, SUM(cw.quantity) AS q
    FROM tests.trans_complaint_work AS cw
    INNER JOIN tests.trans_complaint AS c ON c.trans_complaint_id = cw.trans_complaint_id AND c.remove IS FALSE
    WHERE cw.remove IS FALSE
    GROUP BY cw.trans_work_record_id
)
SELECT
    r.item_id
    , r.task_id
    , i.symbol
    , COUNT(*)::integer AS record_count
    , SUM(r.qty) AS quantity
    , AVG(r.actual_hours / (r.std_hours * r.qty)) FILTER (WHERE r.std_hours > 0) AS time_ratio_mean
    , STDDEV_SAMP(r.actual_hours / (r.std_hours * r.qty)) FILTER (WHERE r.std_hours > 0) AS time_ratio_stddev
    , COALESCE(SUM(b.q), 0) AS defect_quantity
    , COALESCE(SUM(b.q), 0) / NULLIF(SUM(r.qty), 0) AS defect_rate
FROM rec AS r
INNER JOIN tests.mstr_item AS i ON i.mstr_item_id = r.item_id
LEFT JOIN bad AS b ON b.trans_work_record_id = r.trans_work_record_id
GROUP BY r.item_id, r.task_id, i.symbol;

COMMENT ON VIEW tests.v_sim_calibration_task IS '@primaryKey item_id,task_id
@foreignKey (item_id) references mstr_item (mstr_item_id)
@foreignKey (task_id) references mstr_task (mstr_task_id)
シミュレーション用の統計: 品目 × 工程の実績時間 ÷ 標準時間(平均・ばらつき)と不良率';
COMMENT ON COLUMN tests.v_sim_calibration_task.symbol IS '品目のリニアシンボル';
COMMENT ON COLUMN tests.v_sim_calibration_task.record_count IS '実績の件数';
COMMENT ON COLUMN tests.v_sim_calibration_task.quantity IS '実績の数量';
COMMENT ON COLUMN tests.v_sim_calibration_task.time_ratio_mean IS '実績時間 ÷ 標準時間の平均(1 件が 1 個あたりの比)';
COMMENT ON COLUMN tests.v_sim_calibration_task.time_ratio_stddev IS '同じく標本標準偏差(2 件未満は NULL)';
COMMENT ON COLUMN tests.v_sim_calibration_task.defect_quantity IS '不良の数量(作業の異常)';
COMMENT ON COLUMN tests.v_sim_calibration_task.defect_rate IS '不良率(不良の数量 ÷ 実績の数量)';

-- 10. 統計: 仕入先の遅れ(受入日が納期を過ぎた割合・平均の遅れの日数)
CREATE OR REPLACE VIEW tests.v_sim_calibration_supplier AS
SELECT
    p.stakeholder_id AS supplier_id
    , s.symbol
    , COUNT(*)::integer AS receipt_count
    , COUNT(*) FILTER (WHERE r.receive_at::date > COALESCE(pd.period, p.deadline)::date)::integer AS late_count
    , (COUNT(*) FILTER (WHERE r.receive_at::date > COALESCE(pd.period, p.deadline)::date))::numeric / COUNT(*) AS late_rate
    , AVG((r.receive_at::date - COALESCE(pd.period, p.deadline)::date))
        FILTER (WHERE r.receive_at::date > COALESCE(pd.period, p.deadline)::date) AS late_days_mean
FROM tests.trans_purchase_rec AS r
INNER JOIN tests.trans_purchase_detail AS pd ON pd.trans_purchase_detail_id = r.trans_purchase_detail_id
INNER JOIN tests.trans_purchase AS p ON p.trans_purchase_id = pd.trans_purchase_id
INNER JOIN tests.mstr_stakeholder AS s ON s.mstr_stakeholder_id = p.stakeholder_id
WHERE r.remove IS FALSE AND COALESCE(pd.period, p.deadline) IS NOT NULL
GROUP BY p.stakeholder_id, s.symbol;

COMMENT ON VIEW tests.v_sim_calibration_supplier IS '@primaryKey supplier_id
@foreignKey (supplier_id) references mstr_stakeholder (mstr_stakeholder_id)
シミュレーション用の統計: 仕入先ごとの遅れ(受入が納期を過ぎた割合・平均の遅れの日数)';
COMMENT ON COLUMN tests.v_sim_calibration_supplier.symbol IS '仕入先のリニアシンボル';
COMMENT ON COLUMN tests.v_sim_calibration_supplier.receipt_count IS '受入の件数';
COMMENT ON COLUMN tests.v_sim_calibration_supplier.late_count IS '遅れた受入の件数';
COMMENT ON COLUMN tests.v_sim_calibration_supplier.late_rate IS '遅れた割合';
COMMENT ON COLUMN tests.v_sim_calibration_supplier.late_days_mean IS '遅れた受入の平均の遅れ(日)';

-- 11. 統計: 受注の到着(週ごとの明細数・数量)とキャンセル・停止(顧客ごと)
CREATE OR REPLACE VIEW tests.v_sim_calibration_arrival AS
SELECT
    date_trunc('week', o.order_processing_date)::date AS week_start
    , COUNT(*)::integer AS detail_count
    , SUM(od.quantity) AS quantity
FROM tests.trans_order_detail AS od
INNER JOIN tests.trans_order AS o ON o.trans_order_id = od.trans_order_id AND o.remove IS FALSE
WHERE od.remove IS FALSE AND o.order_processing_date IS NOT NULL
GROUP BY date_trunc('week', o.order_processing_date)::date;

COMMENT ON VIEW tests.v_sim_calibration_arrival IS '@primaryKey week_start
シミュレーション用の統計: 受注の到着(週ごとの明細数・数量)';
COMMENT ON COLUMN tests.v_sim_calibration_arrival.week_start IS '週の開始日(月曜)';
COMMENT ON COLUMN tests.v_sim_calibration_arrival.detail_count IS '受注明細の件数';
COMMENT ON COLUMN tests.v_sim_calibration_arrival.quantity IS '数量';

CREATE OR REPLACE VIEW tests.v_sim_calibration_cancel AS
SELECT
    o.stakeholder_id AS customer_id
    , COUNT(*)::integer AS detail_count
    , SUM(od.quantity) AS quantity
    , SUM(od.cancel_quantity) AS cancel_quantity
    , SUM(od.cancel_quantity) / NULLIF(SUM(od.quantity), 0) AS cancel_rate
    , COUNT(*) FILTER (WHERE od.stop)::integer AS stop_count
FROM tests.trans_order_detail AS od
INNER JOIN tests.trans_order AS o ON o.trans_order_id = od.trans_order_id AND o.remove IS FALSE
WHERE od.remove IS FALSE AND o.stakeholder_id IS NOT NULL
GROUP BY o.stakeholder_id;

COMMENT ON VIEW tests.v_sim_calibration_cancel IS '@primaryKey customer_id
@foreignKey (customer_id) references mstr_stakeholder (mstr_stakeholder_id)
シミュレーション用の統計: 顧客ごとのキャンセル率・停止の件数';
COMMENT ON COLUMN tests.v_sim_calibration_cancel.customer_id IS '顧客ID';
COMMENT ON COLUMN tests.v_sim_calibration_cancel.detail_count IS '受注明細の件数';
COMMENT ON COLUMN tests.v_sim_calibration_cancel.quantity IS '数量';
COMMENT ON COLUMN tests.v_sim_calibration_cancel.cancel_quantity IS 'キャンセル数量';
COMMENT ON COLUMN tests.v_sim_calibration_cancel.cancel_rate IS 'キャンセル率(数量)';
COMMENT ON COLUMN tests.v_sim_calibration_cancel.stop_count IS '停止の件数';

-- 12. 統計: 設備の異常(設備に起因する異常の件数)。復旧時間は、データに無いため出さない
CREATE OR REPLACE VIEW tests.v_sim_calibration_equipment AS
SELECT
    e.mstr_equipment_id AS equipment_id
    , e.symbol
    , COUNT(DISTINCT ce.trans_complaint_id)::integer AS complaint_count
    , (SELECT COUNT(*)::integer FROM tests.mstr_work_calendar AS wc
       WHERE wc.mstr_equipment_id = e.mstr_equipment_id AND wc.remove IS FALSE
         AND wc.holiday IS NOT TRUE AND wc.work_date < CURRENT_DATE) AS worked_days
FROM tests.mstr_equipment AS e
LEFT JOIN tests.trans_complaint_equipment AS ce ON ce.equipment_id = e.mstr_equipment_id AND ce.remove IS FALSE
WHERE e.remove IS FALSE
GROUP BY e.mstr_equipment_id, e.symbol;

COMMENT ON VIEW tests.v_sim_calibration_equipment IS '@primaryKey equipment_id
@unique symbol
@foreignKey (equipment_id) references mstr_equipment (mstr_equipment_id)
シミュレーション用の統計: 設備ごとの異常の件数と稼働した日数(故障の間隔を求める元。復旧時間は記録が無い)';
COMMENT ON COLUMN tests.v_sim_calibration_equipment.complaint_count IS '設備の異常の件数';
COMMENT ON COLUMN tests.v_sim_calibration_equipment.worked_days IS '稼働した日数(今日より前の、休日でない日)';

-- 13. 条件を 1 回で取り出す(読み取り専用。1 回の呼び出し = 1 つの一貫した読み取り)
CREATE OR REPLACE FUNCTION tests.simulation_snapshot(
    p_order_detail_ids uuid[] DEFAULT NULL,
    p_candidate jsonb DEFAULT NULL,
    p_horizon_days integer DEFAULT 365
) RETURNS jsonb AS $$
DECLARE
    v_h integer := COALESCE(p_horizon_days, 365);
BEGIN
    IF v_h < 1 OR v_h > 3660 THEN
        RAISE EXCEPTION '期間は 1〜3660 日で指定してください(%)', v_h USING ERRCODE = 'OPR02';
    END IF;
    IF p_candidate IS NOT NULL AND jsonb_typeof(p_candidate) <> 'array' THEN
        RAISE EXCEPTION '候補は配列で渡してください' USING ERRCODE = 'OPR02';
    END IF;
    RETURN jsonb_build_object(
        'generated_at', to_jsonb(now()),
        'horizon_days', v_h,
        'candidate', COALESCE(p_candidate, '[]'::jsonb),
        'settings', COALESCE((SELECT a.settings -> 'simulation' FROM tests.info_app AS a WHERE a.remove IS FALSE LIMIT 1), '{}'::jsonb),
        'equipment_day', COALESCE((SELECT jsonb_agg(to_jsonb(x) ORDER BY x.equipment_id, x.work_date)
            FROM tests.v_sim_equipment_day AS x
            WHERE x.work_date BETWEEN CURRENT_DATE AND CURRENT_DATE + v_h), '[]'::jsonb),
        'item_route', COALESCE((SELECT jsonb_agg(to_jsonb(x) ORDER BY x.item_id, x.sequence) FROM tests.v_sim_item_route AS x), '[]'::jsonb),
        'item_bom', COALESCE((SELECT jsonb_agg(to_jsonb(x) ORDER BY x.parent_item_id, x.child_item_id) FROM tests.v_sim_item_bom AS x), '[]'::jsonb),
        'item_supplier', COALESCE((SELECT jsonb_agg(to_jsonb(x) ORDER BY x.item_id, x.priority) FROM tests.v_sim_item_supplier AS x), '[]'::jsonb),
        'open_order', COALESCE((SELECT jsonb_agg(to_jsonb(x) ORDER BY x.due_at, x.symbol)
            FROM tests.v_sim_open_order AS x
            WHERE p_order_detail_ids IS NULL OR x.trans_order_detail_id = ANY (p_order_detail_ids)), '[]'::jsonb),
        'plan', COALESCE((SELECT jsonb_agg(to_jsonb(x) ORDER BY x.trans_operations_plan_id, x.sequence) FROM tests.v_sim_plan AS x), '[]'::jsonb),
        'wip', COALESCE((SELECT jsonb_agg(to_jsonb(x) ORDER BY x.item_id, x.symbol) FROM tests.v_sim_wip AS x), '[]'::jsonb),
        'supply', COALESCE((SELECT jsonb_agg(to_jsonb(x) ORDER BY x.due_at, x.symbol) FROM tests.v_sim_supply AS x), '[]'::jsonb),
        'calibration', jsonb_build_object(
            'task', COALESCE((SELECT jsonb_agg(to_jsonb(x) ORDER BY x.item_id, x.task_id) FROM tests.v_sim_calibration_task AS x), '[]'::jsonb),
            'supplier', COALESCE((SELECT jsonb_agg(to_jsonb(x) ORDER BY x.supplier_id) FROM tests.v_sim_calibration_supplier AS x), '[]'::jsonb),
            'arrival', COALESCE((SELECT jsonb_agg(to_jsonb(x) ORDER BY x.week_start) FROM tests.v_sim_calibration_arrival AS x), '[]'::jsonb),
            'cancel', COALESCE((SELECT jsonb_agg(to_jsonb(x) ORDER BY x.customer_id) FROM tests.v_sim_calibration_cancel AS x), '[]'::jsonb),
            'equipment', COALESCE((SELECT jsonb_agg(to_jsonb(x) ORDER BY x.equipment_id) FROM tests.v_sim_calibration_equipment AS x), '[]'::jsonb)
        )
    );
END;
$$ LANGUAGE plpgsql STABLE;

COMMENT ON FUNCTION tests.simulation_snapshot(uuid[], jsonb, integer) IS 'シミュレーションの条件を 1 回で取り出す(読み取り専用)。p_order_detail_ids = 対象の受注明細(NULL は全部)。p_candidate = まだ登録していない候補の注文(配列)をそのまま返す。p_horizon_days = 期間(日。標準は 365)。errcode OPR02 = 引数が不正';

-- 14. 所有者・権限(既存の DB に当てるとき。取り込み後の 06 では 09 が付ける)
DO $$
DECLARE
    v_owner text; v_v text;
BEGIN
    SELECT pg_get_userbyid(c.relowner) INTO v_owner FROM pg_class AS c WHERE c.oid = 'tests.v_order_detail_balance'::regclass;
    FOREACH v_v IN ARRAY ARRAY['v_sim_equipment_day', 'v_sim_item_route', 'v_sim_item_bom', 'v_sim_item_supplier',
                               'v_sim_open_order', 'v_sim_plan', 'v_sim_wip', 'v_sim_supply',
                               'v_sim_calibration_task', 'v_sim_calibration_supplier', 'v_sim_calibration_arrival',
                               'v_sim_calibration_cancel', 'v_sim_calibration_equipment'] LOOP
        EXECUTE format('ALTER VIEW tests.%I OWNER TO %I', v_v, v_owner);
        IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'pms_user') THEN
            EXECUTE format('GRANT SELECT ON tests.%I TO pms_user', v_v);
        END IF;
        IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'pms_admin') THEN
            EXECUTE format('GRANT ALL ON tests.%I TO pms_admin', v_v);
        END IF;
    END LOOP;
    EXECUTE format('ALTER FUNCTION tests.simulation_snapshot(uuid[], jsonb, integer) OWNER TO %I', v_owner);
END $$;

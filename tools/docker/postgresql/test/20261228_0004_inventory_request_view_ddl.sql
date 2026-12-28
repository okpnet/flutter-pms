-- 20261228_0004 引当予約の読み取り専用のビュー v_inventory_request
-- 指示: issue/20261228_0001.md(引当予約 stockrez の読み取り専用の台帳。採択済み)
-- 内容: 引当予約(trans_inventory_request)1 件 = 1 行。引当元(購買引当・生産引当・在庫)は boolean、
--       引当先の資材計画の品目・購買明細・作業指示・ロットの symbol・引当済み(trans_inventory_apply あり)を持つ。
--       引当予約は MRP の確定(mrp_commit)が作るため、画面からは書かない(読み取り専用)。表・列の変更なし。
-- PERO・06 へは同じ本文を入れる。
SET search_path TO tests, public;

CREATE VIEW tests.v_inventory_request AS
SELECT
    rq.trans_inventory_request_id
    , rq.symbol
    , rq.register_at
    , rq.register_plan_at
    , rq.quantity
    , rq.remarks
    , rq.trans_visiter_id
    , v.symbol AS visiter_symbol
    , rq.trans_resource_plan_id
    , rp.item_id
    , pr.trans_purchase_detail_id
    , wr.trans_work_plan_id
    , (rq.trans_purchase_rez_id IS NOT NULL) AS from_purchase
    , (rq.trans_product_rez_id IS NOT NULL) AS from_production
    , EXISTS (SELECT 1 FROM tests.trans_inventory_apply AS ap
              WHERE ap.trans_inventory_request_id = rq.trans_inventory_request_id AND ap.remove IS FALSE) AS applied
FROM tests.trans_inventory_request AS rq
LEFT JOIN tests.trans_visiter AS v ON v.trans_visiter_id = rq.trans_visiter_id
LEFT JOIN tests.trans_resource_plan AS rp ON rp.trans_resource_plan_id = rq.trans_resource_plan_id
LEFT JOIN tests.trans_purchase_rez AS pr ON pr.trans_purchase_rez_id = rq.trans_purchase_rez_id
LEFT JOIN tests.trans_product_rez AS wr ON wr.trans_product_rez_id = rq.trans_product_rez_id
WHERE rq.remove IS FALSE;

COMMENT ON VIEW tests.v_inventory_request IS '@primaryKey trans_inventory_request_id
@unique symbol
@foreignKey (trans_inventory_request_id) references trans_inventory_request (trans_inventory_request_id)
@foreignKey (trans_visiter_id) references trans_visiter (trans_visiter_id)
@foreignKey (trans_resource_plan_id) references trans_resource_plan (trans_resource_plan_id)
@foreignKey (item_id) references mstr_item (mstr_item_id)
@foreignKey (trans_purchase_detail_id) references trans_purchase_detail (trans_purchase_detail_id)
@foreignKey (trans_work_plan_id) references trans_work_plan (trans_work_plan_id)
引当予約(読み取り専用)';

COMMENT ON COLUMN tests.v_inventory_request.symbol IS '引当予約のシンボル';

COMMENT ON COLUMN tests.v_inventory_request.visiter_symbol IS '引当元のロット(棚ビジター)のシンボル';

COMMENT ON COLUMN tests.v_inventory_request.item_id IS '引当先の資材計画の品目ID';

COMMENT ON COLUMN tests.v_inventory_request.trans_purchase_detail_id IS '購買引当の発注明細ID';

COMMENT ON COLUMN tests.v_inventory_request.trans_work_plan_id IS '生産引当の作業指示ID';

COMMENT ON COLUMN tests.v_inventory_request.from_purchase IS '購買引当か';

COMMENT ON COLUMN tests.v_inventory_request.from_production IS '生産引当か';

COMMENT ON COLUMN tests.v_inventory_request.applied IS '引当済みか(引当実績あり)';

-- 工場 1(工場用装置の受注生産)のシナリオ用マスタ。ローカルの検証用 DB(07_dummy.sql の後)に流す。
--   psql -d test_avocado -f factory1_seed.sql      (文字コード: PGCLIENTENCODING=UTF8)
-- 題材: 搬送コンベア装置 CV-100。設計・部品加工・組立は社内。溶接・表面処理は外注。材料・工具・購入部品は購入品。
--   CV-100 搬送コンベア装置 [内製] 設計 → 組立 → 検査
--     ├ FR-110 フレーム ×1 [内製] 機械加工 → 溶接(外注) → 表面処理(外注) → 検査
--     │   └ MT-SS400 形鋼 ×12(本)
--     ├ UN-120 駆動ユニット ×1 [内製] 機械加工 → 組立
--     │   ├ MT-MOTOR 減速モーター ×1
--     │   └ MT-SHAFT 軸材 ×2
--     └ CB-130 制御盤 ×1 [購入]
--   TL-EM10 エンドミル(工具・購入品。機械加工で消耗)
-- 07_dummy.sql の品目・種別・単位・ロットを引いて使う。
CREATE OR REPLACE FUNCTION pg_temp.nm(p_ja varchar, p_en varchar DEFAULT NULL) RETURNS uuid AS $$
DECLARE d uuid; a uuid;
BEGIN
    INSERT INTO tests.shared_dictionary (remarks) VALUES (NULL) RETURNING shared_dictionary_id INTO d;
    INSERT INTO tests.shared_dictionary_value (shared_dictionary_id, shared_language_code_id, dictionary_value)
    SELECT d, l.shared_language_code_id, v.val
    FROM (VALUES ('ja', p_ja), ('en', p_en)) AS v(code, val)
    INNER JOIN tests.shared_language_code AS l ON l.code = v.code AND l.remove IS FALSE
    WHERE v.val IS NOT NULL;
    INSERT INTO tests.shared_appellations (shared_dictionary_name_id) VALUES (d) RETURNING shared_appellations_id INTO a;
    RETURN a;
END $$ LANGUAGE plpgsql;
CREATE TEMP TABLE _id (k text PRIMARY KEY, v uuid NOT NULL);
CREATE OR REPLACE FUNCTION pg_temp.id(p_k text) RETURNS uuid AS $$
DECLARE v uuid;
BEGIN SELECT _id.v INTO v FROM _id WHERE _id.k = p_k;
  IF v IS NULL THEN RAISE EXCEPTION 'seed: % が無い', p_k; END IF; RETURN v; END $$ LANGUAGE plpgsql;

BEGIN;
DO $$
DECLARE r record; v uuid; tl uuid; ot uuid; unit_u uuid; unit_p uuid; k_prd uuid; k_semi uuid; k_mat uuid; k_eq uuid; lot uuid; cur uuid;
BEGIN
  IF EXISTS (SELECT 1 FROM tests.mstr_item WHERE code = 'CV-100') THEN RAISE EXCEPTION 'factory1 は登録済み'; END IF;
  SELECT shared_unit_id, mstr_item_kind_id, mstr_item_lot_id INTO unit_u, k_prd, lot FROM tests.mstr_item WHERE code='P-100';
  SELECT shared_unit_id, mstr_item_kind_id INTO unit_p, k_semi FROM tests.mstr_item WHERE code='CS-110';
  SELECT mstr_item_kind_id INTO k_mat FROM tests.mstr_item WHERE code='PCB-130';
  SELECT mstr_item_kind_id INTO k_eq FROM tests.mstr_item WHERE code='EQ-LS01';
  SELECT mstr_currency_id INTO cur FROM tests.mstr_currency WHERE code='JPY';

  -- 品目(購入品フラグ catalog = 購入できる品目)
  FOR r IN SELECT * FROM (VALUES
    ('CV100','CV-100','搬送コンベア装置','Conveyor system',k_prd,unit_u,lot,false),
    ('FR110','FR-110','フレーム','Frame',k_semi,unit_p,lot,false),
    ('UN120','UN-120','駆動ユニット','Drive unit',k_semi,unit_p,lot,false),
    ('CB130','CB-130','制御盤','Control panel',k_mat,unit_p,lot,true),
    ('SS400','MT-SS400','形鋼 SS400 L50','Angle steel SS400',k_mat,unit_p,lot,true),
    ('MOTOR','MT-MOTOR','減速モーター 0.75kW','Gear motor',k_mat,unit_p,lot,true),
    ('SHAFT','MT-SHAFT','軸材 S45C φ30','Shaft S45C',k_mat,unit_p,lot,true),
    ('EM10','TL-EM10','エンドミル φ10(工具)','End mill 10',k_mat,unit_p,lot,true),
    ('EQ_MC01','EQ-MC01','マシニングセンタ','Machining center',k_eq,unit_u,NULL,false),
    ('EQ_CAD','EQ-CAD01','設計用 CAD 端末','CAD station',k_eq,unit_u,NULL,false)
  ) AS t(k,code,ja,en,kind,unit,lt,cat) LOOP
    INSERT INTO tests.mstr_item (mstr_item_kind_id, code, names, shared_unit_id, mstr_item_lot_id, catalog_item)
    VALUES (r.kind, r.code, pg_temp.nm(r.ja,r.en), r.unit, r.lt, r.cat) RETURNING mstr_item_id INTO v;
    INSERT INTO _id VALUES (r.k, v);
  END LOOP;

  -- 部品表
  FOR r IN SELECT * FROM (VALUES
    ('CV100','FR110',1::numeric),('CV100','UN120',1),('CV100','CB130',1),
    ('FR110','SS400',12),('UN120','MOTOR',1),('UN120','SHAFT',2)
  ) AS t(p,c,q) LOOP
    INSERT INTO tests.mstr_item_tree (parent_mstr_item_id, mstr_item_id, names, quantity)
    VALUES (pg_temp.id(r.p), pg_temp.id(r.c), pg_temp.nm(r.p||' ← '||r.c), r.q);
  END LOOP;

  -- 利害関係者(顧客は新規。購入先・外注先)
  FOR r IN SELECT * FROM (VALUES
    ('C_HOKUTO','C101','北斗食品機械株式会社',true,false),
    ('S_STEEL','S101','大和鋼材株式会社',false,true),
    ('S_MOTOR','S102','東洋モーター販売',false,true),
    ('S_CTRL','S103','関西制御機器株式会社',false,true),
    ('S_TOOL','S104','工具の山田',false,true),
    ('V_WELD','V101','溶接ワークス株式会社',false,true),
    ('V_SURF','V102','表面処理センター株式会社',false,true)
  ) AS t(k,code,ja,c,s) LOOP
    INSERT INTO tests.mstr_stakeholder (code, names, is_customer, is_supplier, mstr_currency_id)
    VALUES (r.code, pg_temp.nm(r.ja), r.c, r.s, cur) RETURNING mstr_stakeholder_id INTO v;
    INSERT INTO _id VALUES (r.k, v);
  END LOOP;

  -- 設備
  INSERT INTO tests.mstr_equipment (mstr_item_id, code) VALUES (pg_temp.id('EQ_MC01'),'MC01') RETURNING mstr_equipment_id INTO v; INSERT INTO _id VALUES ('E_MC01', v);
  INSERT INTO tests.mstr_equipment (mstr_item_id, code) VALUES (pg_temp.id('EQ_CAD'),'CAD01') RETURNING mstr_equipment_id INTO v; INSERT INTO _id VALUES ('E_CAD', v);

  -- 工程(この工場専用。既存の溶接・塗装などとは別にする)
  FOR r IN SELECT * FROM (VALUES
    ('T_DSGN','F1DSGN','設計'),('T_MACH','F1MACH','機械加工'),('T_WELDX','F1WELD','溶接(外注)'),
    ('T_SURFX','F1SURF','表面処理(外注)'),('T_ASSY','F1ASSY','装置組立'),('T_INSP','F1INSP','出荷検査')
  ) AS t(k,code,ja) LOOP
    INSERT INTO tests.mstr_task (code, names) VALUES (r.code, pg_temp.nm(r.ja)) RETURNING mstr_task_id INTO v;
    INSERT INTO _id VALUES (r.k, v);
  END LOOP;
  -- 内部の工程場所(設備)。組立・検査は既存の組立ライン・検査台を使う
  FOR r IN SELECT * FROM (VALUES
    ('TL_DSGN','T_DSGN',(SELECT mstr_equipment_id FROM tests.mstr_equipment WHERE code='CAD01'),'00:00:00'::interval),
    ('TL_MACH','T_MACH',(SELECT mstr_equipment_id FROM tests.mstr_equipment WHERE code='MC01'),'02:00:00'),
    ('TL_ASSY','T_ASSY',(SELECT mstr_equipment_id FROM tests.mstr_equipment WHERE code='AS01'),'00:00:00'),
    ('TL_INSP','T_INSP',(SELECT mstr_equipment_id FROM tests.mstr_equipment WHERE code='IN01'),'00:00:00')
  ) AS t(k,task,eq,dlv) LOOP
    INSERT INTO tests.mstr_task_location (mstr_task_id, priority) VALUES (pg_temp.id(r.task), 1) RETURNING mstr_task_location_id INTO tl;
    INSERT INTO _id VALUES (r.k, tl);
    INSERT INTO tests.mstr_equipment_available (mstr_task_location_id, mstr_equipment_id, delivery_interval) VALUES (tl, r.eq, r.dlv);
  END LOOP;
  -- 外部の工程場所(外注先。溶接は材料支給あり・無償、表面処理は材料支給あり)
  FOR r IN SELECT * FROM (VALUES
    ('TL_WELDX','T_WELDX','V_WELD','72:00:00'::interval),('TL_SURFX','T_SURFX','V_SURF','120:00:00')
  ) AS t(k,task,vendor,dlv) LOOP
    INSERT INTO tests.mstr_task_location (mstr_task_id, priority) VALUES (pg_temp.id(r.task), 1) RETURNING mstr_task_location_id INTO tl;
    INSERT INTO _id VALUES (r.k, tl);
    INSERT INTO tests.mstr_outsource_available (mstr_task_location_id, mstr_stakeholder_id, delivery_interval, material_supply, paid_supply)
    VALUES (tl, pg_temp.id(r.vendor), r.dlv, true, false);
  END LOOP;

  -- 工程運用(ルーティング)と標準時間
  FOR r IN SELECT * FROM (VALUES ('OP_CV','搬送コンベア装置 製作'),('OP_FR','フレーム 加工'),('OP_UN','駆動ユニット 加工')) AS t(k,ja) LOOP
    INSERT INTO tests.mstr_operation (names) VALUES (pg_temp.nm(r.ja)) RETURNING mstr_operation_id INTO v;
    INSERT INTO _id VALUES (r.k, v);
  END LOOP;
  FOR r IN SELECT * FROM (VALUES
    ('OP_CV','T_DSGN',1,'CV100','40:00:00'::interval),('OP_CV','T_ASSY',2,'CV100','24:00:00'),('OP_CV','T_INSP',3,'CV100','08:00:00'),
    ('OP_FR','T_MACH',1,'FR110','06:00:00'),('OP_FR','T_WELDX',2,'FR110','24:00:00'),('OP_FR','T_SURFX',3,'FR110','24:00:00'),
    ('OP_UN','T_MACH',1,'UN120','04:00:00'),('OP_UN','T_ASSY',2,'UN120','04:00:00')
  ) AS t(op,task,seq,item,iv) LOOP
    SELECT o.mstr_operation_task_id INTO ot FROM tests.mstr_operation_task o
     WHERE o.mstr_operation_id = pg_temp.id(r.op) AND o.mstr_task_id = pg_temp.id(r.task) AND o.sequence = r.seq;
    IF ot IS NULL THEN
      INSERT INTO tests.mstr_operation_task (mstr_operation_id, mstr_task_id, sequence, names)
      VALUES (pg_temp.id(r.op), pg_temp.id(r.task), r.seq, pg_temp.nm(r.task)) RETURNING mstr_operation_task_id INTO ot;
    END IF;
    INSERT INTO tests.mstr_item_operation_task (mstr_operation_task_id, mstr_item_id, sequence, default_interval)
    VALUES (ot, pg_temp.id(r.item), r.seq, r.iv);
  END LOOP;
  -- 外注単価
  INSERT INTO tests.mstr_item_task_cost (mstr_item_id, mstr_task_location_id, cost) VALUES
    (pg_temp.id('FR110'), pg_temp.id('TL_WELDX'), 48000), (pg_temp.id('FR110'), pg_temp.id('TL_SURFX'), 36000);
  -- 品目仕入先
  INSERT INTO tests.mstr_item_supplier (mstr_item_id, mstr_stakeholder_id, priority, supplier_item_code, delivery_time, quality_inspection_time, minimum_lot_size, cost, asking_price, remarks) VALUES
    (pg_temp.id('SS400'), pg_temp.id('S_STEEL'), 1,'SS400-L50','120:00:00','02:00:00',12,4200,false,NULL),
    (pg_temp.id('MOTOR'), pg_temp.id('S_MOTOR'), 1,'GM-075','336:00:00','04:00:00',1,68000,false,NULL),
    (pg_temp.id('SHAFT'), pg_temp.id('S_STEEL'), 1,'S45C-30','96:00:00','01:00:00',2,5200,false,NULL),
    (pg_temp.id('CB130'), pg_temp.id('S_CTRL'), 1,'CP-1300','504:00:00','08:00:00',1,0,true,'仕様ごとに都度見積'),
    (pg_temp.id('EM10'),  pg_temp.id('S_TOOL'), 1,'EM-10-4F','48:00:00','00:00:00',5,3800,false,NULL);
END $$;
COMMIT;

-- 工場 2(パン工場。OEM)のシナリオ用マスタ。ローカルの検証用 DB(07_dummy.sql の後)に流す。
--   psql -d test_avocado -f factory2_seed.sql      (文字コード: PGCLIENTENCODING=UTF8)
-- 題材: 食パン BR-200(OEM。顧客ブランドで製造)。仕込み・発酵・焼成・包装はすべて社内。材料・包材は購入品(小麦粉は顧客支給の想定。支給の画面が無い間は購入品として進める)。
--   BR-200 食パン(1 斤) [内製] 焼成 → 包装・検査
--     ├ DG-210 生地 ×1 [内製] 仕込み → 発酵
--     │   ├ MT-FLOUR 強力粉 ×0.3(kg) ├ MT-YEAST イースト ×0.006 ├ MT-SUGAR 砂糖 ×0.02 └ MT-SALT 塩 ×0.005
--     └ PK-220 包装袋 ×1 [購入]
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
  IF EXISTS (SELECT 1 FROM tests.mstr_item WHERE code = 'BR-200') THEN RAISE EXCEPTION 'factory2 は登録済み'; END IF;
  SELECT shared_unit_id, mstr_item_kind_id, mstr_item_lot_id INTO unit_u, k_prd, lot FROM tests.mstr_item WHERE code='P-100';
  SELECT shared_unit_id, mstr_item_kind_id INTO unit_p, k_semi FROM tests.mstr_item WHERE code='CS-110';
  SELECT mstr_item_kind_id INTO k_mat FROM tests.mstr_item WHERE code='PCB-130';
  SELECT mstr_item_kind_id INTO k_eq FROM tests.mstr_item WHERE code='EQ-LS01';
  SELECT mstr_currency_id INTO cur FROM tests.mstr_currency WHERE code='JPY';

  FOR r IN SELECT * FROM (VALUES
    ('BR200','BR-200','食パン 1 斤(OEM)','Sandwich bread (OEM)',k_prd,unit_u,lot,false),
    ('DG210','DG-210','パン生地','Bread dough',k_semi,unit_p,lot,false),
    ('PK220','PK-220','包装袋(顧客ブランド)','Packaging bag',k_mat,unit_p,lot,true),
    ('FLOUR','MT-FLOUR','強力粉','Bread flour',k_mat,unit_p,lot,true),
    ('YEAST','MT-YEAST','イースト','Yeast',k_mat,unit_p,lot,true),
    ('SUGAR','MT-SUGAR','砂糖','Sugar',k_mat,unit_p,lot,true),
    ('SALT','MT-SALT','塩','Salt',k_mat,unit_p,lot,true),
    ('EQ_MIX','EQ-MX01','ミキサー','Mixer',k_eq,unit_u,NULL,false),
    ('EQ_FRM','EQ-FM01','発酵庫','Proofer',k_eq,unit_u,NULL,false),
    ('EQ_OVN','EQ-OV01','オーブン','Oven',k_eq,unit_u,NULL,false)
  ) AS t(k,code,ja,en,kind,unit,lt,cat) LOOP
    INSERT INTO tests.mstr_item (mstr_item_kind_id, code, names, shared_unit_id, mstr_item_lot_id, catalog_item)
    VALUES (r.kind, r.code, pg_temp.nm(r.ja,r.en), r.unit, r.lt, r.cat) RETURNING mstr_item_id INTO v;
    INSERT INTO _id VALUES (r.k, v);
  END LOOP;

  FOR r IN SELECT * FROM (VALUES
    ('BR200','DG210',1::numeric),('BR200','PK220',1),
    ('DG210','FLOUR',0.3),('DG210','YEAST',0.006),('DG210','SUGAR',0.02),('DG210','SALT',0.005)
  ) AS t(p,c,q) LOOP
    INSERT INTO tests.mstr_item_tree (parent_mstr_item_id, mstr_item_id, names, quantity)
    VALUES (pg_temp.id(r.p), pg_temp.id(r.c), pg_temp.nm(r.p||' ← '||r.c), r.q);
  END LOOP;

  FOR r IN SELECT * FROM (VALUES
    ('C_MIRAI','C201','みらいスーパー株式会社(OEM 委託元)',true,false),
    ('S_FLOUR','S201','東海製粉株式会社',false,true),
    ('S_YEAST','S202','オリエンタル酵母',false,true),
    ('S_SUGAR','S203','日の出製糖',false,true),
    ('S_PACK','S204','パッケージ丸山',false,true)
  ) AS t(k,code,ja,c,s) LOOP
    INSERT INTO tests.mstr_stakeholder (code, names, is_customer, is_supplier, mstr_currency_id)
    VALUES (r.code, pg_temp.nm(r.ja), r.c, r.s, cur) RETURNING mstr_stakeholder_id INTO v;
    INSERT INTO _id VALUES (r.k, v);
  END LOOP;

  INSERT INTO tests.mstr_equipment (mstr_item_id, code) VALUES (pg_temp.id('EQ_MIX'),'MX01') RETURNING mstr_equipment_id INTO v; INSERT INTO _id VALUES ('E_MIX', v);
  INSERT INTO tests.mstr_equipment (mstr_item_id, code) VALUES (pg_temp.id('EQ_FRM'),'FM01') RETURNING mstr_equipment_id INTO v; INSERT INTO _id VALUES ('E_FRM', v);
  INSERT INTO tests.mstr_equipment (mstr_item_id, code) VALUES (pg_temp.id('EQ_OVN'),'OV01') RETURNING mstr_equipment_id INTO v; INSERT INTO _id VALUES ('E_OVN', v);

  FOR r IN SELECT * FROM (VALUES
    ('T_MIX','F2MIX','仕込み'),('T_PROOF','F2PRF','発酵'),('T_BAKE','F2BAKE','焼成'),('T_PACK','F2PACK','包装・検査')
  ) AS t(k,code,ja) LOOP
    INSERT INTO tests.mstr_task (code, names) VALUES (r.code, pg_temp.nm(r.ja)) RETURNING mstr_task_id INTO v;
    INSERT INTO _id VALUES (r.k, v);
  END LOOP;
  FOR r IN SELECT * FROM (VALUES
    ('TL_MIX','T_MIX','E_MIX','00:00:00'::interval),('TL_PROOF','T_PROOF','E_FRM','00:00:00'),
    ('TL_BAKE','T_BAKE','E_OVN','00:00:00'),('TL_PACK','T_PACK',NULL,'00:00:00')
  ) AS t(k,task,eq,dlv) LOOP
    INSERT INTO tests.mstr_task_location (mstr_task_id, priority) VALUES (pg_temp.id(r.task), 1) RETURNING mstr_task_location_id INTO tl;
    INSERT INTO _id VALUES (r.k, tl);
    INSERT INTO tests.mstr_equipment_available (mstr_task_location_id, mstr_equipment_id, delivery_interval)
    VALUES (tl, COALESCE(CASE WHEN r.eq IS NULL THEN NULL ELSE pg_temp.id(r.eq) END, (SELECT mstr_equipment_id FROM tests.mstr_equipment WHERE code='IN01')), r.dlv);
  END LOOP;

  FOR r IN SELECT * FROM (VALUES ('OP_BR','食パン 焼成・包装'),('OP_DG','パン生地 仕込み')) AS t(k,ja) LOOP
    INSERT INTO tests.mstr_operation (names) VALUES (pg_temp.nm(r.ja)) RETURNING mstr_operation_id INTO v;
    INSERT INTO _id VALUES (r.k, v);
  END LOOP;
  FOR r IN SELECT * FROM (VALUES
    ('OP_BR','T_BAKE',1,'BR200','01:00:00'::interval),('OP_BR','T_PACK',2,'BR200','00:30:00'),
    ('OP_DG','T_MIX',1,'DG210','00:30:00'),('OP_DG','T_PROOF',2,'DG210','02:00:00')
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

  INSERT INTO tests.mstr_item_supplier (mstr_item_id, mstr_stakeholder_id, priority, supplier_item_code, delivery_time, quality_inspection_time, minimum_lot_size, cost, asking_price, remarks) VALUES
    (pg_temp.id('FLOUR'), pg_temp.id('S_FLOUR'), 1,'BF-25K','48:00:00','01:00:00',25,320,false,'25kg 袋'),
    (pg_temp.id('YEAST'), pg_temp.id('S_YEAST'), 1,'YS-500','72:00:00','00:30:00',1,2400,false,NULL),
    (pg_temp.id('SUGAR'), pg_temp.id('S_SUGAR'), 1,'SG-20K','48:00:00','00:30:00',20,260,false,NULL),
    (pg_temp.id('SALT'),  pg_temp.id('S_SUGAR'), 1,'SL-10K','48:00:00','00:30:00',10,180,false,NULL),
    (pg_temp.id('PK220'), pg_temp.id('S_PACK'), 1,'PK-BR200','120:00:00','00:30:00',500,12,false,'顧客ブランドの印刷');
END $$;
COMMIT;

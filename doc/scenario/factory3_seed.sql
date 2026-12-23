-- 工場 3(10 人規模の町工場。少量多品種の金属部品加工)のシナリオ用マスタ。ローカルの検証用 DB(07_dummy.sql の後)に流す。
--   psql -d test_avocado -f factory3_seed.sql      (文字コード: PGCLIENTENCODING=UTF8)
-- 題材: 旋盤・フライスの 2 台で、シャフト受け SP-310(旋盤 → フライス → 検査)とブラケット SP-320(フライス → メッキ(外注) → 検査)を作る。
--   材料(丸棒・板材)は購入品。メッキだけ外注。特急の割り込みと設備の不調が日常。10 人で兼務するため、検査は作業者が行う(専用の設備を持たない)。
--   SP-310 シャフト受け ← MT-BAR 丸棒 S45C φ40 ×0.5(本)
--   SP-320 ブラケット   ← MT-PLT 板材 SS400 t6 ×0.25(枚)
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
DECLARE r record; v uuid; tl uuid; ot uuid; unit_u uuid; unit_p uuid; k_prd uuid; k_mat uuid; k_eq uuid; lot uuid; cur uuid;
BEGIN
  IF EXISTS (SELECT 1 FROM tests.mstr_item WHERE code = 'SP-310') THEN RAISE EXCEPTION 'factory3 は登録済み'; END IF;
  SELECT shared_unit_id, mstr_item_kind_id, mstr_item_lot_id INTO unit_u, k_prd, lot FROM tests.mstr_item WHERE code='P-100';
  SELECT shared_unit_id INTO unit_p FROM tests.mstr_item WHERE code='CS-110';
  SELECT mstr_item_kind_id INTO k_mat FROM tests.mstr_item WHERE code='PCB-130';
  SELECT mstr_item_kind_id INTO k_eq FROM tests.mstr_item WHERE code='EQ-LS01';
  SELECT mstr_currency_id INTO cur FROM tests.mstr_currency WHERE code='JPY';

  FOR r IN SELECT * FROM (VALUES
    ('SP310','SP-310','シャフト受け','Shaft holder',k_prd,unit_u,lot,false),
    ('SP320','SP-320','ブラケット','Bracket',k_prd,unit_u,lot,false),
    ('BAR','MT-BAR','丸棒 S45C φ40','Round bar S45C',k_mat,unit_p,lot,true),
    ('PLT','MT-PLT','板材 SS400 t6','Plate SS400 t6',k_mat,unit_p,lot,true),
    ('EQ_LTH','EQ-LT01','普通旋盤','Lathe',k_eq,unit_u,NULL,false),
    ('EQ_MIL','EQ-ML01','フライス盤','Milling machine',k_eq,unit_u,NULL,false)
  ) AS t(k,code,ja,en,kind,unit,lt,cat) LOOP
    INSERT INTO tests.mstr_item (mstr_item_kind_id, code, names, shared_unit_id, mstr_item_lot_id, catalog_item)
    VALUES (r.kind, r.code, pg_temp.nm(r.ja,r.en), r.unit, r.lt, r.cat) RETURNING mstr_item_id INTO v;
    INSERT INTO _id VALUES (r.k, v);
  END LOOP;

  FOR r IN SELECT * FROM (VALUES ('SP310','BAR',0.5::numeric),('SP320','PLT',0.25)) AS t(p,c,q) LOOP
    INSERT INTO tests.mstr_item_tree (parent_mstr_item_id, mstr_item_id, names, quantity)
    VALUES (pg_temp.id(r.p), pg_temp.id(r.c), pg_temp.nm(r.p||' ← '||r.c), r.q);
  END LOOP;

  FOR r IN SELECT * FROM (VALUES
    ('C_YAMADA','C301','山田機械株式会社',true,false),
    ('C_SUZUKI','C302','鈴木製作所',true,false),
    ('S_BAR','S301','中部鋼材店',false,true),
    ('V_PLATE','V301','ミナミメッキ工業',false,true)
  ) AS t(k,code,ja,c,s) LOOP
    INSERT INTO tests.mstr_stakeholder (code, names, is_customer, is_supplier, mstr_currency_id)
    VALUES (r.code, pg_temp.nm(r.ja), r.c, r.s, cur) RETURNING mstr_stakeholder_id INTO v;
    INSERT INTO _id VALUES (r.k, v);
  END LOOP;

  INSERT INTO tests.mstr_equipment (mstr_item_id, code) VALUES (pg_temp.id('EQ_LTH'),'LT01') RETURNING mstr_equipment_id INTO v; INSERT INTO _id VALUES ('E_LTH', v);
  INSERT INTO tests.mstr_equipment (mstr_item_id, code) VALUES (pg_temp.id('EQ_MIL'),'ML01') RETURNING mstr_equipment_id INTO v; INSERT INTO _id VALUES ('E_MIL', v);

  FOR r IN SELECT * FROM (VALUES
    ('T_TURN','F3TURN','旋盤加工'),('T_MILL','F3MILL','フライス加工'),('T_PLATEX','F3PLATE','メッキ(外注)'),('T_CHK','F3CHK','検査')
  ) AS t(k,code,ja) LOOP
    INSERT INTO tests.mstr_task (code, names) VALUES (r.code, pg_temp.nm(r.ja)) RETURNING mstr_task_id INTO v;
    INSERT INTO _id VALUES (r.k, v);
  END LOOP;
  FOR r IN SELECT * FROM (VALUES
    ('TL_TURN','T_TURN','E_LTH'),('TL_MILL','T_MILL','E_MIL')
  ) AS t(k,task,eq) LOOP
    INSERT INTO tests.mstr_task_location (mstr_task_id, priority) VALUES (pg_temp.id(r.task), 1) RETURNING mstr_task_location_id INTO tl;
    INSERT INTO _id VALUES (r.k, tl);
    INSERT INTO tests.mstr_equipment_available (mstr_task_location_id, mstr_equipment_id, delivery_interval) VALUES (tl, pg_temp.id(r.eq), '00:00:00'::interval);
  END LOOP;
  -- 検査は既存の検査台(IN01)
  INSERT INTO tests.mstr_task_location (mstr_task_id, priority) VALUES (pg_temp.id('T_CHK'), 1) RETURNING mstr_task_location_id INTO tl;
  INSERT INTO _id VALUES ('TL_CHK', tl);
  INSERT INTO tests.mstr_equipment_available (mstr_task_location_id, mstr_equipment_id, delivery_interval)
  VALUES (tl, (SELECT mstr_equipment_id FROM tests.mstr_equipment WHERE code='IN01'), '00:00:00'::interval);
  -- 外部の工程場所(メッキ。材料支給なし)
  INSERT INTO tests.mstr_task_location (mstr_task_id, priority) VALUES (pg_temp.id('T_PLATEX'), 1) RETURNING mstr_task_location_id INTO tl;
  INSERT INTO _id VALUES ('TL_PLATEX', tl);
  INSERT INTO tests.mstr_outsource_available (mstr_task_location_id, mstr_stakeholder_id, delivery_interval, material_supply, paid_supply)
  VALUES (tl, pg_temp.id('V_PLATE'), '72:00:00'::interval, false, false);

  FOR r IN SELECT * FROM (VALUES ('OP_310','シャフト受け 加工'),('OP_320','ブラケット 加工')) AS t(k,ja) LOOP
    INSERT INTO tests.mstr_operation (names) VALUES (pg_temp.nm(r.ja)) RETURNING mstr_operation_id INTO v;
    INSERT INTO _id VALUES (r.k, v);
  END LOOP;
  FOR r IN SELECT * FROM (VALUES
    ('OP_310','T_TURN',1,'SP310','00:40:00'::interval),('OP_310','T_MILL',2,'SP310','00:30:00'),('OP_310','T_CHK',3,'SP310','00:10:00'),
    ('OP_320','T_MILL',1,'SP320','00:30:00'),('OP_320','T_PLATEX',2,'SP320','24:00:00'),('OP_320','T_CHK',3,'SP320','00:10:00')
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
  INSERT INTO tests.mstr_item_task_cost (mstr_item_id, mstr_task_location_id, cost) VALUES (pg_temp.id('SP320'), pg_temp.id('TL_PLATEX'), 180);

  INSERT INTO tests.mstr_item_supplier (mstr_item_id, mstr_stakeholder_id, priority, supplier_item_code, delivery_time, quality_inspection_time, minimum_lot_size, cost, asking_price, remarks) VALUES
    (pg_temp.id('BAR'), pg_temp.id('S_BAR'), 1,'S45C-40','72:00:00','01:00:00',10,2800,false,NULL),
    (pg_temp.id('PLT'), pg_temp.id('S_BAR'), 1,'SS400-6','72:00:00','01:00:00',5,4600,false,NULL);
END $$;
COMMIT;

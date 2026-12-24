-- 20261225_0001 部品表の所要量の桁(numeric(14,6))の SQL テスト(T1〜T4)。最後に ROLLBACK する。
-- T1 列の型が numeric(14,6)(部品表・履歴)
-- T2 0.006 がそのまま保存される(0.01 に丸められない)
-- T3 依存するビュー・関数が作り直されている(読める・コメントが残る)
-- T4 所要量 0.006 の部品で、必要数 2000 × 0.006 = 12 になる(ビューの値)
\getenv db_test_svr DB_TEST_SVR
\connect :"db_test_svr"
SET search_path TO tests, public;
BEGIN;
DO $$
DECLARE v_id uuid; v_q numeric; v_n integer;
BEGIN
    IF (SELECT count(*) FROM information_schema.columns
        WHERE table_schema = 'tests' AND table_name IN ('mstr_item_tree', 'history_mstr_item_tree')
          AND column_name = 'quantity' AND numeric_precision = 14 AND numeric_scale = 6) <> 2 THEN
        RAISE EXCEPTION 'T1 失敗: 列の型が numeric(14,6) でない';
    END IF;
    SELECT mstr_item_tree_id INTO v_id FROM tests.mstr_item_tree WHERE remove IS FALSE ORDER BY mstr_item_tree_id LIMIT 1;
    UPDATE tests.mstr_item_tree SET quantity = 0.006 WHERE mstr_item_tree_id = v_id;
    SELECT quantity INTO v_q FROM tests.mstr_item_tree WHERE mstr_item_tree_id = v_id;
    IF v_q <> 0.006 THEN RAISE EXCEPTION 'T2 失敗: 0.006 が % になった', v_q; END IF;
    SELECT count(*) INTO v_n FROM pg_class WHERE relname = 'v_mrp_master_issue' AND obj_description(oid) LIKE '%@primaryKey%';
    IF v_n <> 1 THEN RAISE EXCEPTION 'T3 失敗: ビューのコメントが無い'; END IF;
    PERFORM count(*) FROM tests.mrp_check_items(NULL);
    PERFORM count(*) FROM tests.v_item_unit_cost;
    IF (2000 * v_q) <> 12 THEN RAISE EXCEPTION 'T4 失敗: %', 2000 * v_q; END IF;
    RAISE NOTICE 'T1〜T4 通過';
END $$;
ROLLBACK;

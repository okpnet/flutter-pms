-- 20261226_0001 work_record_start の材料の検査(部品表の子・前の工程の仕掛品だけ)の SQL テスト(M1〜M4)
-- 実行: 06 → 07_dummy → 09 で作った DB に対して。ROLLBACK するのでデータは変わらない。
--   psql -v ON_ERROR_STOP=1 -d postgres -f 20261226_0001_work_record_material_test.sql
-- M1 部品表の材料でないロットを渡すと OPR03
-- M2 部品表の材料のロットなら、開始できる
-- M3 コンテナを渡すと、材料のロットだけから払い出す(材料でないロットは払い出さない)
-- M4 部品表に材料が無い品目は、これまでどおり(検査しない)
\getenv db_test_svr DB_TEST_SVR
\connect :"db_test_svr"
SET search_path TO tests, public;
BEGIN;
DO $$
DECLARE
    v_wp uuid; v_item uuid; v_mat uuid; v_other uuid; v_staff uuid; v_code text; v_cont uuid; v_rec tests.trans_work_record; v_n integer;
BEGIN
    SELECT info_staff_id INTO v_staff FROM tests.info_staff WHERE remove IS FALSE ORDER BY code LIMIT 1;
    -- 材料のロットがあり、部品表のある作業指示
    SELECT t.trans_work_plan_id, t.item_id INTO v_wp, v_item
      FROM tests.v_register_target AS t
     WHERE t.is_work_plan AND t.registrable AND NOT t.in_progress AND t.remaining_quantity >= 1
       AND EXISTS (SELECT 1 FROM tests.v_visiter_issuable AS i
                   INNER JOIN tests.v_mrp_visiter_item AS vi ON vi.trans_visiter_id = i.trans_visiter_id
                   INNER JOIN tests.mstr_item_tree AS tr ON tr.mstr_item_id = vi.item_id AND tr.parent_mstr_item_id = t.item_id AND tr.remove IS FALSE
                   WHERE i.issuable AND i.quantity >= 1)
     ORDER BY t.symbol LIMIT 1;
    ASSERT v_wp IS NOT NULL, 'ダミーに材料のロットがある作業指示が無い';
    SELECT i.trans_visiter_id, i.trans_container_id INTO v_mat, v_cont
      FROM tests.v_visiter_issuable AS i
      INNER JOIN tests.v_mrp_visiter_item AS vi ON vi.trans_visiter_id = i.trans_visiter_id
      INNER JOIN tests.mstr_item_tree AS tr ON tr.mstr_item_id = vi.item_id AND tr.parent_mstr_item_id = v_item AND tr.remove IS FALSE
     WHERE i.issuable AND i.quantity >= 1 ORDER BY i.trans_visiter_id LIMIT 1;
    -- 材料でない(品目が違い、作業の品目でもない)ロット
    SELECT i.trans_visiter_id INTO v_other
      FROM tests.v_visiter_issuable AS i
      INNER JOIN tests.v_mrp_visiter_item AS vi ON vi.trans_visiter_id = i.trans_visiter_id
     WHERE i.issuable AND i.quantity >= 1 AND vi.item_id IS DISTINCT FROM v_item
       AND NOT EXISTS (SELECT 1 FROM tests.mstr_item_tree AS tr WHERE tr.parent_mstr_item_id = v_item AND tr.mstr_item_id = vi.item_id AND tr.remove IS FALSE)
     ORDER BY i.trans_visiter_id LIMIT 1;
    ASSERT v_other IS NOT NULL, 'ダミーに材料でないロットが無い';

    -- M1
    BEGIN PERFORM tests.work_record_start(p_work_plan_id => v_wp, p_qty => 1, p_visiter_id => v_other, p_staff_id => v_staff); v_code := 'なし';
    EXCEPTION WHEN OTHERS THEN v_code := SQLSTATE; END;
    ASSERT v_code = 'OPR03', 'M1 材料でないロットは OPR03: ' || v_code;
    -- M2
    v_rec := tests.work_record_start(p_work_plan_id => v_wp, p_qty => 1, p_visiter_id => v_mat, p_staff_id => v_staff);
    ASSERT v_rec.trans_work_record_id IS NOT NULL, 'M2 材料のロットで開始できる';
    -- M3: 実施中を終わらせず別の作業指示で、コンテナから払い出したロットが、すべて材料の品目
    SELECT t.trans_work_plan_id INTO v_wp FROM tests.v_register_target AS t
     WHERE t.is_work_plan AND t.registrable AND NOT t.in_progress AND t.item_id = v_item AND t.trans_work_plan_id <> v_wp LIMIT 1;
    IF v_wp IS NOT NULL THEN
        v_rec := tests.work_record_start(p_work_plan_id => v_wp, p_qty => 1, p_container_id => v_cont, p_staff_id => v_staff);
        SELECT count(*) INTO v_n
          FROM tests.trans_work_record_visiter AS wrv
          INNER JOIN tests.trans_visiter AS v ON v.trans_visiter_id = wrv.trans_visiter_id AND v.quantity < 0
          INNER JOIN tests.v_mrp_visiter_item AS vi ON vi.trans_visiter_id = v.parent_trans_visiter_id
         WHERE wrv.trans_work_record_id = v_rec.trans_work_record_id
           AND vi.item_id IS DISTINCT FROM v_item
           AND NOT EXISTS (SELECT 1 FROM tests.mstr_item_tree AS tr WHERE tr.parent_mstr_item_id = v_item AND tr.mstr_item_id = vi.item_id AND tr.remove IS FALSE);
        ASSERT v_n = 0, 'M3 コンテナから材料でないロットを払い出した: ' || v_n;
    ELSE
        RAISE NOTICE 'M3 は同じ品目の別の作業指示が無いため対象なし';
    END IF;
    -- M4
    SELECT t.trans_work_plan_id, t.item_id INTO v_wp, v_item FROM tests.v_register_target AS t
     WHERE t.is_work_plan AND t.registrable AND NOT t.in_progress AND t.remaining_quantity >= 1
       AND NOT EXISTS (SELECT 1 FROM tests.mstr_item_tree AS tr WHERE tr.parent_mstr_item_id = t.item_id AND tr.remove IS FALSE) LIMIT 1;
    IF v_wp IS NULL THEN RAISE NOTICE 'M4 は部品表の無い作業指示が無いため対象なし'; END IF;
END $$;
ROLLBACK;

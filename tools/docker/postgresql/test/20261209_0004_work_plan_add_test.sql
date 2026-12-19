-- 20261209_0004 作業指示の追加の関数 work_plan_add の SQL テスト。
-- 決定: issue/202612.md#20261202_0002 の A(作業指示の新規登録)。同じ形の関数: work_plan_reorder・work_plan_replace(20261202_0001)
-- 実行: 06 → 07_dummy → 09 で作った DB に対して。1 つのトランザクションで行い、最後に ROLLBACK する。
--   psql -v ON_ERROR_STOP=1 -d postgres -f 20261209_0004_work_plan_add_test.sql
-- A1 生産計画の工程順の最後(有効な作業指示の最大 + 1)に足す。新しい symbol が付く。生産計画の版(revision)が +1
-- A2 続けて 2 回足すと、工程順は 1 ずつ増え、版は +2。論理削除した作業指示の工程順は数えない
-- A3 設備を指定すると、その履歴 ID が入る。設備と外注先の両方を指定すると OPR02
-- A4 生産計画が無い・作業が無いは OPR01。打ち切り済みの生産計画は OPR03
-- A5 作業実績のある作業指示があっても足せ、その位置・工程順は変わらない
\getenv db_test_svr DB_TEST_SVR
\connect :"db_test_svr"
SET search_path TO tests, public;

BEGIN;

DO $$
DECLARE
    v_staff uuid;
    v_op uuid; v_task uuid; v_rev integer; v_rev2 integer; v_max integer;
    v_a tests.trans_work_plan; v_b tests.trans_work_plan;
    v_rec uuid; v_rec_op uuid; v_rec_seq integer; v_rec_seq2 integer;
    v_ea uuid; v_oa uuid; v_disc uuid;
BEGIN
    SELECT s.info_staff_id INTO v_staff FROM tests.info_staff AS s WHERE s.remove IS FALSE ORDER BY s.update_at LIMIT 1;
    IF v_staff IS NULL THEN RAISE EXCEPTION '準備 担当者が無い(07_dummy)'; END IF;
    -- 打ち切りでなく、作業指示のある生産計画
    SELECT o.trans_operations_plan_id INTO v_op FROM tests.trans_operations_plan AS o
     WHERE o.remove IS FALSE AND COALESCE(o.discontinue, false) = false
       AND EXISTS (SELECT 1 FROM tests.trans_work_plan AS w WHERE w.trans_operations_plan_id = o.trans_operations_plan_id AND w.remove IS FALSE)
     ORDER BY o.symbol LIMIT 1;
    IF v_op IS NULL THEN RAISE EXCEPTION '準備 作業指示のある生産計画が無い(07_dummy)'; END IF;
    SELECT mstr_task_id INTO v_task FROM tests.mstr_task WHERE remove IS FALSE ORDER BY code LIMIT 1;
    IF v_task IS NULL THEN RAISE EXCEPTION '準備 作業が無い(07_dummy)'; END IF;

    -- A1
    SELECT COALESCE(revision, 1) INTO v_rev FROM tests.trans_operations_plan WHERE trans_operations_plan_id = v_op;
    SELECT MAX(sequence) INTO v_max FROM tests.trans_work_plan WHERE trans_operations_plan_id = v_op AND remove IS FALSE;
    v_a := tests.work_plan_add(v_op, v_task, p_staff_id := v_staff);
    IF v_a.sequence <> v_max + 1 THEN RAISE EXCEPTION 'A1 工程順が最後でない(% / 期待 %)', v_a.sequence, v_max + 1; END IF;
    IF COALESCE(v_a.symbol, '') = '' THEN RAISE EXCEPTION 'A1 symbol が付いていない'; END IF;
    IF v_a.mstr_task_id <> v_task OR v_a.trans_operations_plan_id <> v_op THEN RAISE EXCEPTION 'A1 作業・生産計画が合わない'; END IF;
    SELECT COALESCE(revision, 1) INTO v_rev2 FROM tests.trans_operations_plan WHERE trans_operations_plan_id = v_op;
    IF v_rev2 <> v_rev + 1 THEN RAISE EXCEPTION 'A1 版が +1 になっていない(% → %)', v_rev, v_rev2; END IF;
    RAISE NOTICE 'A1 ok(工程順 %、版 % → %)', v_a.sequence, v_rev, v_rev2;

    -- A2
    v_b := tests.work_plan_add(v_op, v_task, p_remarks := 'A2', p_staff_id := v_staff);
    IF v_b.sequence <> v_a.sequence + 1 THEN RAISE EXCEPTION 'A2 工程順が 1 増えていない(% → %)', v_a.sequence, v_b.sequence; END IF;
    IF v_b.symbol = v_a.symbol THEN RAISE EXCEPTION 'A2 symbol が重複'; END IF;
    SELECT COALESCE(revision, 1) INTO v_rev2 FROM tests.trans_operations_plan WHERE trans_operations_plan_id = v_op;
    IF v_rev2 <> v_rev + 2 THEN RAISE EXCEPTION 'A2 版が +2 になっていない(%)', v_rev2; END IF;
    UPDATE tests.trans_work_plan SET remove = true WHERE trans_work_plan_id = v_b.trans_work_plan_id;
    v_b := tests.work_plan_add(v_op, v_task, p_staff_id := v_staff);
    IF v_b.sequence <> v_a.sequence + 1 THEN RAISE EXCEPTION 'A2 論理削除した工程順を数えている(%)', v_b.sequence; END IF;
    RAISE NOTICE 'A2 ok';

    -- A3
    SELECT mstr_equipment_available_id INTO v_ea FROM tests.mstr_equipment_available WHERE remove IS FALSE LIMIT 1;
    SELECT mstr_outsource_available_id INTO v_oa FROM tests.mstr_outsource_available WHERE remove IS FALSE LIMIT 1;
    IF v_ea IS NOT NULL THEN
        v_a := tests.work_plan_add(v_op, v_task, p_equipment_available_id := v_ea, p_staff_id := v_staff);
        IF v_a.mstr_equipment_available_id <> v_ea OR v_a.mstr_equipment_available_history_id IS NULL THEN
            RAISE EXCEPTION 'A3 設備の ID・履歴 ID が入っていない';
        END IF;
        IF v_oa IS NOT NULL THEN
            BEGIN
                PERFORM tests.work_plan_add(v_op, v_task, p_equipment_available_id := v_ea, p_outsource_available_id := v_oa, p_staff_id := v_staff);
                RAISE EXCEPTION 'A3 設備と外注先の両方を指定できた';
            EXCEPTION WHEN SQLSTATE 'OPR02' THEN NULL;
            END;
        END IF;
        RAISE NOTICE 'A3 ok';
    ELSE
        RAISE NOTICE 'A3 を省く: 使える設備が無い';
    END IF;

    -- A4
    BEGIN
        PERFORM tests.work_plan_add(gen_random_uuid(), v_task, p_staff_id := v_staff);
        RAISE EXCEPTION 'A4 生産計画が無いのに追加できた';
    EXCEPTION WHEN SQLSTATE 'OPR01' THEN NULL;
    END;
    BEGIN
        PERFORM tests.work_plan_add(v_op, gen_random_uuid(), p_staff_id := v_staff);
        RAISE EXCEPTION 'A4 作業が無いのに追加できた';
    EXCEPTION WHEN SQLSTATE 'OPR01' THEN NULL;
    END;
    v_disc := v_op;
    UPDATE tests.trans_operations_plan SET discontinue = true WHERE trans_operations_plan_id = v_disc;
    BEGIN
        PERFORM tests.work_plan_add(v_disc, v_task, p_staff_id := v_staff);
        RAISE EXCEPTION 'A4 打ち切り済みの生産計画に追加できた';
    EXCEPTION WHEN SQLSTATE 'OPR03' THEN NULL;
    END;
    UPDATE tests.trans_operations_plan SET discontinue = false WHERE trans_operations_plan_id = v_disc;
    RAISE NOTICE 'A4 ok';

    -- A5
    SELECT w.trans_work_plan_id, w.trans_operations_plan_id, w.sequence INTO v_rec, v_rec_op, v_rec_seq
      FROM tests.trans_work_plan AS w
     WHERE w.remove IS FALSE
       AND EXISTS (SELECT 1 FROM tests.trans_work_record AS r WHERE r.trans_work_plan_id = w.trans_work_plan_id AND r.remove IS NOT TRUE)
       AND NOT EXISTS (SELECT 1 FROM tests.trans_operations_plan AS o WHERE o.trans_operations_plan_id = w.trans_operations_plan_id AND COALESCE(o.discontinue, false))
     ORDER BY w.symbol LIMIT 1;
    IF v_rec IS NULL THEN RAISE EXCEPTION '準備 作業実績のある作業指示が無い(07_dummy)'; END IF;
    v_a := tests.work_plan_add(v_rec_op, v_task, p_staff_id := v_staff);
    SELECT sequence INTO v_rec_seq2 FROM tests.trans_work_plan WHERE trans_work_plan_id = v_rec;
    IF v_rec_seq2 <> v_rec_seq THEN RAISE EXCEPTION 'A5 実績のある作業指示の工程順が変わった(% → %)', v_rec_seq, v_rec_seq2; END IF;
    IF v_a.sequence <= v_rec_seq THEN RAISE EXCEPTION 'A5 追加した作業指示が最後でない'; END IF;
    RAISE NOTICE 'A5 ok';
END $$;

ROLLBACK;

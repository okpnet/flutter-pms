-- 20261202_0001 作業指示(trans_work_plan)のガード(作業実績があるものは変えられない)と、並べ替えの関数 work_plan_reorder の SQL テスト。
-- 決定: issue/202612.md#20261202_0001。調査: packages/features/production_plan/doc/log/20261202_0001.md
-- 実行: 06 → 07_dummy → 09 で作った DB に対して(06 に取り込み済み。DDL は不要)。
-- 1 つのトランザクションで行い、最後に ROLLBACK する(DB は変わらない)。失敗すると RAISE EXCEPTION で止まる。
--   psql -v ON_ERROR_STOP=1 -d postgres -f 20261202_0001_work_plan_guard_test.sql
-- G1 有効な作業実績がある作業指示は、作業・工程順・生産計画の変更、論理削除、削除が止まる(OPR03)。日程・間隔・備考は変えられる(MRP の再計画のため)
-- G2 作業実績が無い作業指示は、すべて変えられる
-- G3 作業実績を論理削除すると(有効な実績が 0 件)、変えられる
-- R1 work_plan_reorder: 渡した並びで、工程順を 1 から振り直し、並びで返す。作業実績のある作業指示の位置は変えない
-- R2 作業実績がある作業指示を動かすと OPR03
-- R3 並びが過不足なく一致しないとき(足りない・重複・余分・空・NULL)は OPR02
-- R4 生産計画が無いときは OPR01。打ち切り済みは OPR03
-- R6 生産計画の版(revision): 並びが変わった並べ替えは +1(変わらなければ +0)。直接の工程順の変更は +1、日程・備考の変更は +0
-- R7 work_plan_replace: 新しい行(新しい symbol)を同じ工程順の位置に足し、変更前を論理削除し、版を +1。作業実績・打ち切り・無い対象・設備と外注の両方指定はエラー
-- R5 振り直しのあとは、作業実績のある作業指示の工程順を、直接は変えられない(設定は、その呼び出しの中だけ)
\getenv db_test_svr DB_TEST_SVR
\connect :"db_test_svr"
SET search_path TO tests, public;

BEGIN;

DO $$
DECLARE
    v_staff uuid;
    v_rec uuid; v_op uuid; v_other uuid; v_task uuid; v_seq integer;
    v_w3 uuid; v_w4 uuid; v_wr uuid;
    v_ids uuid[]; v_back uuid[]; v_move uuid[]; v_n integer; v_p integer; v_q integer; v_rec_seq integer; v_rev integer; v_new tests.trans_work_plan; v_ea uuid; v_oa uuid;
BEGIN
    SELECT s.info_staff_id INTO v_staff FROM tests.info_staff AS s WHERE s.remove IS FALSE ORDER BY s.update_at LIMIT 1;
    IF v_staff IS NULL THEN RAISE EXCEPTION '準備 担当者が無い(07_dummy)'; END IF;
    -- 作業実績のある作業指示(07_dummy の作業実績)と、その生産計画の、もう 1 つの作業指示
    SELECT w.trans_work_plan_id, w.trans_operations_plan_id, w.mstr_task_id INTO v_rec, v_op, v_task
      FROM tests.trans_work_plan AS w
     WHERE w.remove IS FALSE
       AND EXISTS (SELECT 1 FROM tests.trans_work_record AS r WHERE r.trans_work_plan_id = w.trans_work_plan_id AND r.remove IS NOT TRUE)
     ORDER BY w.symbol LIMIT 1;
    IF v_rec IS NULL THEN RAISE EXCEPTION '準備 作業実績のある作業指示が無い(07_dummy)'; END IF;
    SELECT w.trans_work_plan_id INTO v_other FROM tests.trans_work_plan AS w
     WHERE w.trans_operations_plan_id = v_op AND w.remove IS FALSE AND w.trans_work_plan_id <> v_rec
     ORDER BY w.sequence, w.symbol LIMIT 1;
    IF v_other IS NULL THEN RAISE EXCEPTION '準備 同じ生産計画に、もう 1 つの作業指示が無い(07_dummy)'; END IF;
    -- 作業実績の無い作業指示を、あと 2 つ足す(同じ生産計画の最後)
    SELECT COALESCE(MAX(sequence), 0) INTO v_seq FROM tests.trans_work_plan WHERE trans_operations_plan_id = v_op AND remove IS FALSE;
    INSERT INTO tests.trans_work_plan (trans_operations_plan_id, mstr_task_id, sequence, update_user_id)
    VALUES (v_op, v_task, v_seq + 1, v_staff) RETURNING trans_work_plan_id INTO v_w3;
    INSERT INTO tests.trans_work_plan (trans_operations_plan_id, mstr_task_id, sequence, update_user_id)
    VALUES (v_op, v_task, v_seq + 2, v_staff) RETURNING trans_work_plan_id INTO v_w4;

    -- G1: 作業実績がある作業指示
    BEGIN
        UPDATE tests.trans_work_plan SET mstr_task_id = (SELECT mstr_task_id FROM tests.mstr_task WHERE mstr_task_id <> v_task AND remove IS FALSE LIMIT 1)
         WHERE trans_work_plan_id = v_rec;
        RAISE EXCEPTION 'G1 作業を変えられた';
    EXCEPTION WHEN SQLSTATE 'OPR03' THEN NULL;
    END;
    BEGIN
        UPDATE tests.trans_work_plan SET sequence = 99 WHERE trans_work_plan_id = v_rec;
        RAISE EXCEPTION 'G1 工程順を変えられた';
    EXCEPTION WHEN SQLSTATE 'OPR03' THEN NULL;
    END;
    BEGIN
        UPDATE tests.trans_work_plan SET remove = true WHERE trans_work_plan_id = v_rec;
        RAISE EXCEPTION 'G1 論理削除できた';
    EXCEPTION WHEN SQLSTATE 'OPR03' THEN NULL;
    END;
    BEGIN
        DELETE FROM tests.trans_work_plan WHERE trans_work_plan_id = v_rec;
        RAISE EXCEPTION 'G1 削除できた';
    EXCEPTION WHEN SQLSTATE 'OPR03' THEN NULL;
    END;
    BEGIN
        UPDATE tests.trans_work_plan SET trans_operations_plan_id = (SELECT trans_operations_plan_id FROM tests.trans_operations_plan WHERE trans_operations_plan_id <> v_op AND remove IS FALSE LIMIT 1)
         WHERE trans_work_plan_id = v_rec;
        -- 別の生産計画が無いとき(NULL)は、NOT NULL 違反になる。ガードに当たらない場合は失敗とする
        RAISE EXCEPTION 'G1 生産計画を変えられた';
    EXCEPTION WHEN SQLSTATE 'OPR03' THEN NULL; WHEN not_null_violation THEN NULL;
    END;
    -- 日程・間隔・備考は変えられる(MRP の再計画のため)
    UPDATE tests.trans_work_plan SET start_at = now(), completion_at = now() + interval '1 hour', interval_plan = interval '2 hours', remarks = 'G1'
     WHERE trans_work_plan_id = v_rec;
    IF (SELECT remarks FROM tests.trans_work_plan WHERE trans_work_plan_id = v_rec) IS DISTINCT FROM 'G1' THEN
        RAISE EXCEPTION 'G1 日程・備考を変えられなかった';
    END IF;

    -- G2: 作業実績が無い作業指示は、すべて変えられる
    SELECT revision INTO v_rev FROM tests.trans_operations_plan WHERE trans_operations_plan_id = v_op;
    IF v_rev IS NULL THEN RAISE EXCEPTION 'R6 生産計画の版が NULL'; END IF;
    UPDATE tests.trans_work_plan SET remarks = 'G2' WHERE trans_work_plan_id = v_w4;
    IF (SELECT revision FROM tests.trans_operations_plan WHERE trans_operations_plan_id = v_op) <> v_rev THEN
        RAISE EXCEPTION 'R6 備考の変更で版が上がった';
    END IF;
    UPDATE tests.trans_work_plan SET sequence = v_seq + 5 WHERE trans_work_plan_id = v_w4;
    IF (SELECT revision FROM tests.trans_operations_plan WHERE trans_operations_plan_id = v_op) <> v_rev + 1 THEN
        RAISE EXCEPTION 'R6 直接の工程順の変更で版が 1 つ上がらない';
    END IF;
    UPDATE tests.trans_work_plan SET sequence = v_seq + 2 WHERE trans_work_plan_id = v_w4;
    IF (SELECT sequence FROM tests.trans_work_plan WHERE trans_work_plan_id = v_w4) <> v_seq + 2 THEN
        RAISE EXCEPTION 'G2 作業実績の無い作業指示の工程順を変えられなかった';
    END IF;

    -- G3: 作業実績を論理削除すると、変えられる
    INSERT INTO tests.trans_work_record (trans_work_plan_id, nth_time, qty, update_user_id)
    VALUES (v_w4, 1, 1, v_staff) RETURNING trans_work_record_id INTO v_wr;
    BEGIN
        UPDATE tests.trans_work_plan SET sequence = v_seq + 9 WHERE trans_work_plan_id = v_w4;
        RAISE EXCEPTION 'G3 有効な実績があるのに変えられた';
    EXCEPTION WHEN SQLSTATE 'OPR03' THEN NULL;
    END;
    UPDATE tests.trans_work_record SET remove = true WHERE trans_work_record_id = v_wr;
    UPDATE tests.trans_work_plan SET sequence = v_seq + 2 WHERE trans_work_plan_id = v_w4;

    -- R1: 並べ替え。いまの並び = [実績のある作業指示, もう 1 つ, 足した 2 つ]。実績のある作業指示を先頭のまま、残りを入れ替える
    SELECT array_agg(w.trans_work_plan_id ORDER BY w.sequence, w.start_at NULLS LAST, w.trans_work_plan_id) INTO v_ids
      FROM tests.trans_work_plan AS w WHERE w.trans_operations_plan_id = v_op AND w.remove IS FALSE;
    v_n := cardinality(v_ids);
    IF v_n < 4 THEN RAISE EXCEPTION 'R1 準備 作業指示が 4 つ未満 (%)', v_n; END IF;
    SELECT sequence INTO v_rec_seq FROM tests.trans_work_plan WHERE trans_work_plan_id = v_rec;
    SELECT revision INTO v_rev FROM tests.trans_operations_plan WHERE trans_operations_plan_id = v_op;
    -- 足した 2 つ(最後の 2 件。作業実績なし)を入れ替える。実績のある作業指示の位置は、そのまま
    v_back := v_ids[1:v_n - 2] || v_ids[v_n] || v_ids[v_n - 1];
    SELECT array_agg(r.trans_work_plan_id ORDER BY r.sequence) INTO v_ids FROM tests.work_plan_reorder(v_op, v_back, v_staff) AS r;
    IF v_ids IS DISTINCT FROM v_back THEN RAISE EXCEPTION 'R1 返った並びが、渡した並びと違う'; END IF;
    IF (SELECT array_agg(w.sequence ORDER BY w.sequence) FROM tests.trans_work_plan AS w WHERE w.trans_operations_plan_id = v_op AND w.remove IS FALSE)
       IS DISTINCT FROM (SELECT array_agg(g) FROM generate_series(1, v_n) AS g) THEN
        RAISE EXCEPTION 'R1 工程順が 1 から通し番号になっていない';
    END IF;
    IF (SELECT revision FROM tests.trans_operations_plan WHERE trans_operations_plan_id = v_op) <> v_rev + 1 THEN
        RAISE EXCEPTION 'R6 並べ替えで版が 1 つだけ上がらない';
    END IF;
    -- 同じ並びでもう一度: 変わらないので版は上がらない
    PERFORM tests.work_plan_reorder(v_op, v_back, v_staff);
    IF (SELECT revision FROM tests.trans_operations_plan WHERE trans_operations_plan_id = v_op) <> v_rev + 1 THEN
        RAISE EXCEPTION 'R6 変わらない並べ替えで版が上がった';
    END IF;
    IF array_position(v_back, v_rec) <> array_position(v_ids, v_rec) THEN RAISE EXCEPTION 'R1 実績のある作業指示の位置が変わった(並び)'; END IF;
    IF (SELECT update_user_id FROM tests.trans_work_plan WHERE trans_work_plan_id = v_back[v_n]) IS DISTINCT FROM v_staff THEN
        RAISE EXCEPTION 'R1 更新者が入らない';
    END IF;

    -- R2: 実績のある作業指示を動かすと OPR03
    BEGIN
        v_p := array_position(v_back, v_rec);
        v_q := CASE WHEN v_p = 1 THEN 2 ELSE 1 END;
        v_move := v_back;
        v_move[v_p] := v_back[v_q];
        v_move[v_q] := v_back[v_p];
        PERFORM tests.work_plan_reorder(v_op, v_move, v_staff);
        RAISE EXCEPTION 'R2 実績のある作業指示を動かせた';
    EXCEPTION WHEN SQLSTATE 'OPR03' THEN NULL;
    END;

    -- R3: 並びが一致しないとき OPR02(足りない・重複・余分・空・NULL)
    BEGIN
        PERFORM tests.work_plan_reorder(v_op, v_back[1:v_n - 1], v_staff);
        RAISE EXCEPTION 'R3 足りない並びを受け付けた';
    EXCEPTION WHEN SQLSTATE 'OPR02' THEN NULL;
    END;
    BEGIN
        PERFORM tests.work_plan_reorder(v_op, v_back[1:v_n - 1] || v_back[2], v_staff);
        RAISE EXCEPTION 'R3 重複した並びを受け付けた';
    EXCEPTION WHEN SQLSTATE 'OPR02' THEN NULL;
    END;
    BEGIN
        PERFORM tests.work_plan_reorder(v_op, v_back[1:v_n - 1] || gen_random_uuid(), v_staff);
        RAISE EXCEPTION 'R3 余分な ID の並びを受け付けた';
    EXCEPTION WHEN SQLSTATE 'OPR02' THEN NULL;
    END;
    BEGIN
        PERFORM tests.work_plan_reorder(v_op, ARRAY[]::uuid[], v_staff);
        RAISE EXCEPTION 'R3 空の並びを受け付けた';
    EXCEPTION WHEN SQLSTATE 'OPR02' THEN NULL;
    END;
    BEGIN
        PERFORM tests.work_plan_reorder(v_op, NULL, v_staff);
        RAISE EXCEPTION 'R3 NULL の並びを受け付けた';
    EXCEPTION WHEN SQLSTATE 'OPR02' THEN NULL;
    END;

    -- R5: 振り直しのあとも、実績のある作業指示の工程順は、直接は変えられない
    BEGIN
        UPDATE tests.trans_work_plan SET sequence = 77 WHERE trans_work_plan_id = v_rec;
        RAISE EXCEPTION 'R5 振り直しのあと、直接変えられた';
    EXCEPTION WHEN SQLSTATE 'OPR03' THEN NULL;
    END;

    -- R7: 差し替え(作業実績の無い作業指示 v_w3)
    SELECT revision INTO v_rev FROM tests.trans_operations_plan WHERE trans_operations_plan_id = v_op;
    SELECT w.sequence INTO v_seq FROM tests.trans_work_plan AS w WHERE w.trans_work_plan_id = v_w3;
    v_new := tests.work_plan_replace(v_w3, v_task, NULL, NULL, interval '3 hours', 'R7', v_staff);
    IF v_new.trans_work_plan_id = v_w3 OR v_new.symbol IS NULL OR v_new.symbol = '' OR v_new.symbol = (SELECT symbol FROM tests.trans_work_plan WHERE trans_work_plan_id = v_w3) THEN
        RAISE EXCEPTION 'R7 新しい行(新しい symbol)になっていない';
    END IF;
    IF v_new.sequence IS DISTINCT FROM v_seq OR v_new.remove IS TRUE OR v_new.interval_plan IS DISTINCT FROM interval '3 hours' OR v_new.remarks IS DISTINCT FROM 'R7' THEN
        RAISE EXCEPTION 'R7 新しい行の工程順・間隔・備考が違う';
    END IF;
    IF (SELECT remove FROM tests.trans_work_plan WHERE trans_work_plan_id = v_w3) IS NOT TRUE THEN
        RAISE EXCEPTION 'R7 変更前の行が論理削除されていない';
    END IF;
    IF (SELECT revision FROM tests.trans_operations_plan WHERE trans_operations_plan_id = v_op) <> v_rev + 1 THEN
        RAISE EXCEPTION 'R7 差し替えで版が 1 つだけ上がらない';
    END IF;
    IF (SELECT count(*) FROM tests.trans_work_plan WHERE trans_operations_plan_id = v_op AND remove IS FALSE) <> v_n THEN
        RAISE EXCEPTION 'R7 有効な作業指示の数が変わった';
    END IF;
    BEGIN
        PERFORM tests.work_plan_replace(v_rec, v_task, NULL, NULL, NULL, NULL, v_staff);
        RAISE EXCEPTION 'R7 作業実績のある作業指示を差し替えられた';
    EXCEPTION WHEN SQLSTATE 'OPR03' THEN NULL;
    END;
    BEGIN
        PERFORM tests.work_plan_replace(v_w3, v_task, NULL, NULL, NULL, NULL, v_staff);
        RAISE EXCEPTION 'R7 論理削除済みの作業指示を差し替えられた';
    EXCEPTION WHEN SQLSTATE 'OPR01' THEN NULL;
    END;
    BEGIN
        PERFORM tests.work_plan_replace(v_new.trans_work_plan_id, gen_random_uuid(), NULL, NULL, NULL, NULL, v_staff);
        RAISE EXCEPTION 'R7 無い作業で差し替えられた';
    EXCEPTION WHEN SQLSTATE 'OPR01' THEN NULL;
    END;
    SELECT mstr_equipment_available_id INTO v_ea FROM tests.mstr_equipment_available WHERE remove IS FALSE LIMIT 1;
    SELECT mstr_outsource_available_id INTO v_oa FROM tests.mstr_outsource_available WHERE remove IS FALSE LIMIT 1;
    IF v_ea IS NOT NULL AND v_oa IS NOT NULL THEN
        BEGIN
            PERFORM tests.work_plan_replace(v_new.trans_work_plan_id, v_task, v_ea, v_oa, NULL, NULL, v_staff);
            RAISE EXCEPTION 'R7 設備と外注先の両方を受け付けた';
        EXCEPTION WHEN SQLSTATE 'OPR02' THEN NULL;
        END;
    END IF;

    -- R4: 生産計画が無い(OPR01)・打ち切り済み(OPR03)
    BEGIN
        PERFORM tests.work_plan_reorder(gen_random_uuid(), ARRAY[]::uuid[], v_staff);
        RAISE EXCEPTION 'R4 無い生産計画を受け付けた';
    EXCEPTION WHEN SQLSTATE 'OPR01' THEN NULL;
    END;
    UPDATE tests.trans_operations_plan SET discontinue = true WHERE trans_operations_plan_id = v_op;
    BEGIN
        PERFORM tests.work_plan_reorder(v_op, v_back, v_staff);
        RAISE EXCEPTION 'R4 打ち切り済みの生産計画を並べ替えられた';
    EXCEPTION WHEN SQLSTATE 'OPR03' THEN NULL;
    END;
    BEGIN
        PERFORM tests.work_plan_replace(v_new.trans_work_plan_id, v_task, NULL, NULL, NULL, NULL, v_staff);
        RAISE EXCEPTION 'R4 打ち切り済みの生産計画の作業指示を差し替えられた';
    EXCEPTION WHEN SQLSTATE 'OPR03' THEN NULL;
    END;
END $$;

ROLLBACK;

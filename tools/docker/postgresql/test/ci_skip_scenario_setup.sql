-- CI 用の使い捨て DB に、工程スキップの場面を 1 つ作る(警告の画面の確認用。COMMIT する)。
-- *_test.sql ではない(SQL テストは ROLLBACK するため、通信テストが使えるデータを残す別の用意)。
-- 実行: psql -v ON_ERROR_STOP=1 --no-psqlrc -d postgres -f ci_skip_scenario_setup.sql(DB_TEST_SVR を環境変数で渡す)
-- 場面: 生産計画に 2 つ以上の作業指示があり、前の工程に実績が無いまま、後の工程に実績を登録する。
--   出荷指示(出荷オーダー明細)がある受注明細の生産計画を優先する。後の工程には外注の発注明細をつなぐ(あれば)。
\getenv db_test_svr DB_TEST_SVR
\connect :"db_test_svr"
SET search_path TO tests, public;
BEGIN;
DO $$
DECLARE
    v_n integer; v_so uuid; v_later uuid; v_op uuid; v_st uuid; v_sh uuid; v_pd uuid; v_od uuid;
BEGIN
    -- 0. ダミーの生産計画は受注明細につながっていないため、作業指示が 2 つ以上あり、実績が無く、最上位の資材計画に
    --    受注明細が無いものを 1 つ選び、受注明細(出荷指示のあるものを優先)へ付ける(使い捨て DB だけ)
    BEGIN
        UPDATE tests.trans_resource_plan SET trans_unrecognized_detail_id = NULL, trans_order_detail_id = (
            SELECT d.trans_order_detail_id FROM tests.trans_order_detail AS d WHERE d.remove IS FALSE
             ORDER BY (SELECT count(*) FROM tests.trans_shipping_order_detail AS s WHERE s.trans_order_detail_id = d.trans_order_detail_id AND s.remove IS FALSE) DESC,
                      d.trans_order_detail_id LIMIT 1)
         WHERE trans_resource_plan_id = (
            SELECT rp.trans_resource_plan_id FROM tests.trans_resource_plan AS rp
             INNER JOIN tests.trans_operations_plan AS op ON op.trans_resource_plan_id = rp.trans_resource_plan_id
             WHERE rp.remove IS FALSE AND rp.parent_trans_operations_plan_id IS NULL
               AND rp.trans_order_detail_id IS NULL
               AND (SELECT count(*) FROM tests.trans_work_plan AS w WHERE w.trans_operations_plan_id = op.trans_operations_plan_id AND w.remove IS FALSE) >= 2
               AND NOT EXISTS (SELECT 1 FROM tests.trans_work_plan AS w INNER JOIN tests.trans_work_record AS r ON r.trans_work_plan_id = w.trans_work_plan_id AND r.remove IS FALSE
                                WHERE w.trans_operations_plan_id = op.trans_operations_plan_id)
               AND NOT EXISTS (SELECT 1 FROM tests.v_work_plan_skip AS q WHERE q.trans_operations_plan_id <> op.trans_operations_plan_id
                                AND q.skipped_before AND q.trans_order_detail_id IS NOT NULL)
             ORDER BY rp.trans_resource_plan_id LIMIT 1);
        GET DIAGNOSTICS v_n = ROW_COUNT;
        RAISE NOTICE '資材計画を受注明細へ付けた件数: %', v_n;
    EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE '資材計画を受注明細へ付けられなかった: %', SQLERRM;
    END;

    -- 前の工程に実績が無く、自分にも実績が無い作業指示(出荷指示のある受注明細を優先)
    SELECT w.trans_work_plan_id, w.trans_operations_plan_id INTO v_later, v_op
      FROM tests.trans_work_plan AS w
     WHERE w.remove IS FALSE
       AND EXISTS (SELECT 1 FROM tests.v_work_plan_skip AS q WHERE q.trans_work_plan_id = w.trans_work_plan_id AND q.trans_order_detail_id IS NOT NULL)
       AND NOT EXISTS (SELECT 1 FROM tests.trans_work_record AS r WHERE r.trans_work_plan_id = w.trans_work_plan_id AND r.remove IS FALSE)
       AND EXISTS (SELECT 1 FROM tests.trans_work_plan AS p
                    WHERE p.trans_operations_plan_id = w.trans_operations_plan_id AND p.remove IS FALSE
                      AND COALESCE(p.sequence, 1) < COALESCE(w.sequence, 1)
                      AND NOT EXISTS (SELECT 1 FROM tests.trans_work_record AS r WHERE r.trans_work_plan_id = p.trans_work_plan_id AND r.remove IS FALSE))
     ORDER BY (SELECT count(*) FROM tests.v_work_plan_skip AS k
                INNER JOIN tests.trans_shipping_order_detail AS s ON s.trans_order_detail_id = k.trans_order_detail_id AND s.remove IS FALSE
                WHERE k.trans_work_plan_id = w.trans_work_plan_id) DESC,
              w.trans_work_plan_id
     LIMIT 1;
    IF v_later IS NULL THEN
        RAISE NOTICE 'スキップの場面を作れる作業指示がダミーに無い(作業指示 %, 受注明細つき %, 前が未実施 %)', (SELECT count(*) FROM tests.trans_work_plan), (SELECT count(*) FROM tests.v_work_plan_skip WHERE trans_order_detail_id IS NOT NULL), (SELECT count(*) FROM tests.v_work_plan_skip WHERE skipped_before);
        RETURN;
    END IF;

    SELECT h.history_id, h.info_staff_id INTO v_sh, v_st FROM tests.history_info_staff AS h ORDER BY h.revision DESC LIMIT 1;
    INSERT INTO tests.trans_work_record (trans_work_plan_id, nth_time, start_at, stop_at, qty, staff_history_id, staff_id)
    VALUES (v_later, 1, now(), now(), 1, v_sh, v_st);

    -- 外注の受入の警告用に、後の工程へ発注明細をつなぐ(つなげないときは作業指示のまま)
    BEGIN
        SELECT d.trans_purchase_detail_id INTO v_pd FROM tests.trans_purchase_detail AS d WHERE d.remove IS FALSE ORDER BY d.trans_purchase_detail_id LIMIT 1;
        IF v_pd IS NOT NULL THEN
            UPDATE tests.trans_work_plan SET trans_purchase_detail_id = v_pd WHERE trans_work_plan_id = v_later;
        END IF;
    EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE '発注明細をつなげなかった: %', SQLERRM;
    END;

    SELECT k.trans_order_detail_id INTO v_od FROM tests.v_work_plan_skip AS k WHERE k.trans_work_plan_id = v_later;

    -- 出荷指示の警告用: スキップのある受注明細に出荷指示が無ければ、出荷オーダーと出荷指示を作る(使い捨て DB だけ)
    IF v_od IS NOT NULL AND NOT EXISTS (SELECT 1 FROM tests.trans_shipping_order_detail AS s WHERE s.trans_order_detail_id = v_od AND s.remove IS FALSE) THEN
        BEGIN
            INSERT INTO tests.trans_shipping_order (trans_order_id, estimated_shipping_date, code, estimated_arrival_date)
            SELECT d.trans_order_id, now() + interval '7 days', 'CI-SKIP', current_date + 8 FROM tests.trans_order_detail AS d WHERE d.trans_order_detail_id = v_od
            RETURNING trans_shipping_order_id INTO v_so;
            INSERT INTO tests.trans_shipping_order_detail (trans_shipping_order_id, trans_order_detail_id, shipping_quantity)
            VALUES (v_so, v_od, 1);
        EXCEPTION WHEN OTHERS THEN
            RAISE NOTICE '出荷指示を作れなかった: %', SQLERRM;
        END;
    END IF;
    RAISE NOTICE 'スキップの場面: work_plan=% op=% order_detail=% purchase_detail=% has_skip=%',
        v_later, v_op, v_od, v_pd, (SELECT has_skip FROM tests.v_order_detail_skip WHERE trans_order_detail_id = v_od);
END $$;
COMMIT;

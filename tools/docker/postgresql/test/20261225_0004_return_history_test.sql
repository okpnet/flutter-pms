-- 20261225_0004 返品の履歴のビュー v_return_history の SQL テスト(R1〜R4)
-- 実行: 06 → 07_dummy → 09 で作った DB に対して。1 つのトランザクションで行い、最後に ROLLBACK する。
--   psql -v ON_ERROR_STOP=1 -d postgres -f 20261225_0004_return_history_test.sql
-- R1 返品の登録(顧客から・仕入先へ)が、1 明細 1 行で出る。返品日・相手先・区分の向き(receive)が伝票・区分のとおり
-- R2 取り消した明細・伝票は出ない
-- R3 返品日で並べ替えられる(新しい順の先頭が、あとから返品日を新しくした伝票)
-- R4 一般ユーザーが読める(権限)
\getenv db_test_svr DB_TEST_SVR
\connect :"db_test_svr"
SET search_path TO tests, public;

BEGIN;

DO $$
DECLARE
    v_staff uuid; v_item uuid; v_stk uuid; v_kr uuid; v_ks uuid;
    v_r1 tests.trans_return; v_r2 tests.trans_return; v_n integer; v_recv boolean; v_first uuid;
BEGIN
    SELECT info_staff_id INTO v_staff FROM tests.history_info_staff ORDER BY update_at LIMIT 1;
    SELECT mstr_item_id INTO v_item FROM tests.mstr_item WHERE remove IS FALSE ORDER BY mstr_item_id LIMIT 1;
    SELECT mstr_stakeholder_id INTO v_stk FROM tests.mstr_stakeholder WHERE remove IS FALSE ORDER BY mstr_stakeholder_id LIMIT 1;
    SELECT mstr_return_kind_id INTO v_kr FROM tests.mstr_return_kind WHERE remove IS FALSE AND receive IS TRUE ORDER BY mstr_return_kind_id LIMIT 1;
    SELECT mstr_return_kind_id INTO v_ks FROM tests.mstr_return_kind WHERE remove IS FALSE AND receive IS FALSE ORDER BY mstr_return_kind_id LIMIT 1;
    ASSERT v_kr IS NOT NULL AND v_ks IS NOT NULL, '返品区分(顧客から・仕入先へ)が無い';

    v_r1 := tests.return_register(v_kr, v_stk,
        jsonb_build_array(jsonb_build_object('item_id', v_item, 'quantity', 2, 'replacement', true),
                          jsonb_build_object('item_id', v_item, 'quantity', 3)),
        NULL, NULL, NULL, NULL, '不良', 'RH-1', timestamp '2026-01-10 00:00', v_staff);
    v_r2 := tests.return_register(v_ks, v_stk,
        jsonb_build_array(jsonb_build_object('item_id', v_item, 'quantity', 5)),
        NULL, NULL, NULL, NULL, NULL, 'RH-2', timestamp '2026-02-20 00:00', v_staff);

    -- R1
    SELECT count(*) INTO v_n FROM tests.v_return_history WHERE trans_return_id = v_r1.trans_return_id;
    ASSERT v_n = 2, 'R1 明細ごとに 1 行';
    SELECT receive INTO v_recv FROM tests.v_return_history WHERE trans_return_id = v_r1.trans_return_id LIMIT 1;
    ASSERT v_recv IS TRUE, 'R1 顧客からは receive = true';
    SELECT receive INTO v_recv FROM tests.v_return_history WHERE trans_return_id = v_r2.trans_return_id;
    ASSERT v_recv IS FALSE, 'R1 仕入先へは receive = false';
    ASSERT EXISTS (SELECT 1 FROM tests.v_return_history WHERE trans_return_id = v_r1.trans_return_id AND code = 'RH-1'
                   AND return_at = timestamp '2026-01-10 00:00' AND stakeholder_id = v_stk AND reason = '不良' AND replacement IS TRUE AND quantity = 2), 'R1 伝票・明細の値';

    -- R3 返品日の新しい順
    SELECT trans_return_id INTO v_first FROM tests.v_return_history WHERE trans_return_id IN (v_r1.trans_return_id, v_r2.trans_return_id)
        ORDER BY return_at DESC LIMIT 1;
    ASSERT v_first = v_r2.trans_return_id, 'R3 新しい返品日が先';

    -- R2 取り消し
    UPDATE tests.trans_return_detail SET remove = true WHERE trans_return_id = v_r1.trans_return_id AND quantity = 3;
    SELECT count(*) INTO v_n FROM tests.v_return_history WHERE trans_return_id = v_r1.trans_return_id;
    ASSERT v_n = 1, 'R2 取り消した明細は出ない';
    UPDATE tests.trans_return SET remove = true WHERE trans_return_id = v_r2.trans_return_id;
    SELECT count(*) INTO v_n FROM tests.v_return_history WHERE trans_return_id = v_r2.trans_return_id;
    ASSERT v_n = 0, 'R2 取り消した伝票は出ない';
END $$;

-- R4 一般ユーザーが読める
SET LOCAL ROLE pms_user;
SELECT count(*) FROM tests.v_return_history;
RESET ROLE;

ROLLBACK;
\echo 'v_return_history: R1〜R4 OK'

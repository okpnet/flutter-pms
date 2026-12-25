-- 20261225_0006 受注明細の残・発注明細の残の item_search_text の SQL テスト(R1〜R2)
-- 実行: 06 → 07_dummy → 09 で作った DB に対して。読み取りだけ(データは変えない)。
--   psql -v ON_ERROR_STOP=1 -d postgres -f 20261225_0006_detail_search_test.sql
-- R1 両方のビューの item_search_text が、関数 item_search_text(item_id) と一致する
-- R2 名称の一部で行を探せる(部分一致・大文字小文字を区別しない)
\getenv db_test_svr DB_TEST_SVR
\connect :"db_test_svr"
SET search_path TO tests, public;

DO $$
DECLARE
    v_n integer; v_item uuid; v_code text;
BEGIN
    ASSERT NOT EXISTS (SELECT 1 FROM tests.v_order_detail_balance WHERE item_search_text IS DISTINCT FROM tests.item_search_text(item_id)), 'R1 受注明細の残';
    ASSERT NOT EXISTS (SELECT 1 FROM tests.v_purchase_detail_balance WHERE item_search_text IS DISTINCT FROM tests.item_search_text(item_id)), 'R1 発注明細の残';

    SELECT b.item_id INTO v_item FROM tests.v_order_detail_balance AS b LIMIT 1;
    ASSERT v_item IS NOT NULL, 'ダミーに受注明細が無い';
    SELECT i.code INTO v_code FROM tests.mstr_item AS i WHERE i.mstr_item_id = v_item;
    SELECT count(*) INTO v_n FROM tests.v_order_detail_balance WHERE item_search_text ILIKE '%' || lower(v_code) || '%';
    ASSERT v_n >= 1, 'R2 受注明細を品目コードで探せる';
    SELECT count(*) INTO v_n FROM tests.v_order_detail_balance WHERE item_search_text ILIKE '%存在しない語ZZZ%';
    ASSERT v_n = 0, 'R2 無い語は 0 件';
    RAISE NOTICE '20261225_0006 OK';
END
$$;

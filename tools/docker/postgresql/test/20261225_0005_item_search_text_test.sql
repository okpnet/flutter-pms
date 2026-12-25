-- 20261225_0005 item_search_text(品目の検索用の文字)の SQL テスト(R1〜R4)
-- 実行: 06 → 07_dummy → 09 で作った DB に対して。読み取りだけ(データは変えない)。
--   psql -v ON_ERROR_STOP=1 -d postgres -f 20261225_0005_item_search_text_test.sql
-- R1 関数は、品目コードと、全言語の名称・読みを含む。品目が無ければ NULL
-- R2 ロットの評価(v_visiter_valuation)・支給明細の残・出荷実績の金額・返品の履歴に、同じ文字の列がある(品目ごとに一致)
-- R3 名称の一部で、ビューの行を探せる(部分一致・大文字小文字を区別しない)
-- R4 一般ユーザーが読める(権限)
\getenv db_test_svr DB_TEST_SVR
\connect :"db_test_svr"
SET search_path TO tests, public;

DO $$
DECLARE
    v_item uuid; v_code text; v_text text; v_name text; v_n integer;
BEGIN
    SELECT vv.item_id, vv.item_code INTO v_item, v_code FROM tests.v_visiter_valuation AS vv ORDER BY vv.symbol LIMIT 1;
    ASSERT v_item IS NOT NULL, 'ダミーにロットが無い';

    -- R1
    v_text := tests.item_search_text(v_item);
    ASSERT v_text LIKE v_code || '%', 'R1 品目コードを含む';
    SELECT dv.dictionary_value INTO v_name
      FROM tests.mstr_item AS i
      INNER JOIN tests.shared_appellations AS a ON a.shared_appellations_id = i.names
      INNER JOIN tests.shared_dictionary_value AS dv ON dv.shared_dictionary_id = a.shared_dictionary_name_id AND dv.remove IS FALSE
     WHERE i.mstr_item_id = v_item ORDER BY dv.dictionary_value LIMIT 1;
    ASSERT v_name IS NOT NULL AND position(v_name IN v_text) > 0, 'R1 名称を含む';
    ASSERT tests.item_search_text('00000000-0000-0000-0000-000000000000') IS NULL, 'R1 品目が無ければ NULL';

    -- R2
    ASSERT NOT EXISTS (SELECT 1 FROM tests.v_visiter_valuation WHERE item_search_text IS DISTINCT FROM tests.item_search_text(item_id)), 'R2 ロットの評価';
    ASSERT NOT EXISTS (SELECT 1 FROM tests.v_supply_detail_balance WHERE item_search_text IS DISTINCT FROM tests.item_search_text(item_id)), 'R2 支給明細の残';
    ASSERT NOT EXISTS (SELECT 1 FROM tests.v_shipping_record_amount WHERE item_search_text IS DISTINCT FROM tests.item_search_text(item_id)), 'R2 出荷実績の金額';

    ASSERT NOT EXISTS (SELECT 1 FROM tests.v_return_history WHERE item_search_text IS DISTINCT FROM tests.item_search_text(item_id)), 'R2 返品の履歴';

    -- R3
    SELECT count(*) INTO v_n FROM tests.v_visiter_valuation WHERE item_search_text ILIKE '%' || upper(substr(v_name, 1, 2)) || '%';
    ASSERT v_n >= 1, 'R3 名称の一部で探せる';
    SELECT count(*) INTO v_n FROM tests.v_visiter_valuation WHERE item_search_text ILIKE '%存在しない語ZZZ%';
    ASSERT v_n = 0, 'R3 合わない語は出ない';
END $$;

-- R4
SET ROLE pms_user;
SELECT count(*) FROM tests.v_visiter_valuation WHERE item_search_text IS NOT NULL;
SELECT count(*) FROM tests.v_supply_detail_balance WHERE item_search_text IS NOT NULL;
SELECT count(*) FROM tests.v_shipping_record_amount WHERE item_search_text IS NOT NULL;
SELECT count(*) FROM tests.v_return_history WHERE item_search_text IS NOT NULL;
RESET ROLE;
\echo 'item_search_text: R1〜R4 OK'

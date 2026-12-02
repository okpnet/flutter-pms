-- 20261201_0001 レポートマスタ(mstr_report)の SQL テスト(R1〜R8)。issue/202612.md#20261201_0002
-- 実行: 06 → 07_dummy → 09 で作った DB に対して(06 に取り込み済み。DDL は不要)。
-- 1 つのトランザクションで行い、最後に ROLLBACK する(DB は変わらない。作ったロールも戻る)。失敗すると RAISE EXCEPTION で止まる。
--   psql -v ON_ERROR_STOP=1 -d postgres -f 20261201_0001_report_master_test.sql
-- R1 標準(is_default)の既定は false。標準は画面(アクセスパス)ごとに 1 件(2 件目は一意制約に当たる)
-- R2 report_set_default: 同じ画面の標準を切り替える(1 件のまま)。すでに標準でも失敗せず、読み直して返す
-- R3 別の画面の標準には影響しない。標準でないレポートは、何件でも持てる
-- R4 コードは画面ごとに一意。別の画面では同じコードを使える。削除したレポートのコードは再利用できる
-- R5 report_set_default のエラー: レポートが無い(OPR01)・削除済み(OPR03)
-- R6 ビュー v_report_for_screen: 削除していないレポートだけ。画面のパス・標準・ファイルの有無
-- R7 同じ画面の標準が、削除で 0 件になっても、別のレポートを標準にできる
-- R8 一般ユーザー(pms_user のメンバーで、pms_admin でない)は、登録・更新・標準の切り替えができない(ADM01)。管理者はできる
-- R9b 履歴(history_mstr_report)に is_record が入り、種類の変更が新しい版になる
-- R9 レコードレポート(is_record): 標準は画面と種類ごとに 1 件。リストの標準とレコードの標準は同じ画面に並び、切り替えは同じ種類の中だけ
-- ロールが無い環境・ロールを作る権限が無い環境では、R8 は省く(NOTICE を出す)。
\getenv db_test_svr DB_TEST_SVR
\connect :"db_test_svr"
SET search_path TO tests, public;

BEGIN;

CREATE OR REPLACE FUNCTION pg_temp.nm2(p_ja varchar) RETURNS uuid AS $$
DECLARE d uuid; a uuid;
BEGIN
    INSERT INTO tests.shared_dictionary (remarks) VALUES (NULL) RETURNING shared_dictionary_id INTO d;
    INSERT INTO tests.shared_dictionary_value (shared_dictionary_id, shared_language_code_id, dictionary_value)
    SELECT d, l.shared_language_code_id, p_ja FROM tests.shared_language_code AS l WHERE l.code = 'ja' AND l.remove IS FALSE;
    INSERT INTO tests.shared_appellations (shared_dictionary_name_id) VALUES (d) RETURNING shared_appellations_id INTO a;
    RETURN a;
END $$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION pg_temp.new_path(p_path varchar) RETURNS uuid AS $$
DECLARE v uuid;
BEGIN
    INSERT INTO tests.info_access_path (info_app_id, names, usecase_path)
    SELECT a.info_app_id, pg_temp.nm2('試験の画面 ' || p_path), p_path FROM tests.info_app AS a WHERE a.remove IS FALSE LIMIT 1
    RETURNING info_access_path_id INTO v;
    RETURN v;
END $$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION pg_temp.new_report(p_path uuid, p_code varchar, p_default boolean DEFAULT NULL) RETURNS uuid AS $$
DECLARE v uuid;
BEGIN
    IF p_default IS NULL THEN
        INSERT INTO tests.mstr_report (info_access_path_id, names, code) VALUES (p_path, pg_temp.nm2('試験のレポート ' || p_code), p_code)
        RETURNING mstr_report_id INTO v;
    ELSE
        INSERT INTO tests.mstr_report (info_access_path_id, names, code, is_default) VALUES (p_path, pg_temp.nm2('試験のレポート ' || p_code), p_code, p_default)
        RETURNING mstr_report_id INTO v;
    END IF;
    RETURN v;
END $$ LANGUAGE plpgsql;

DO $$
DECLARE
    v_staff uuid;
    v_p1 uuid; v_p2 uuid;
    v_a uuid; v_b uuid; v_c uuid; v_d uuid; v_e uuid;
    v_n integer; v_row tests.mstr_report;
BEGIN
    SELECT s.info_staff_id INTO v_staff FROM tests.info_staff AS s WHERE s.remove IS FALSE ORDER BY s.update_at LIMIT 1;
    IF v_staff IS NULL THEN RAISE EXCEPTION '準備 担当者が無い(07_dummy)'; END IF;
    v_p1 := pg_temp.new_path('/test/report-a');
    v_p2 := pg_temp.new_path('/test/report-b');

    -- R1: 既定は標準でない。標準は画面ごとに 1 件
    v_a := pg_temp.new_report(v_p1, 'A');
    IF (SELECT is_default FROM tests.mstr_report WHERE mstr_report_id = v_a) IS NOT FALSE THEN
        RAISE EXCEPTION 'R1 標準の既定が false でない';
    END IF;
    UPDATE tests.mstr_report SET is_default = true WHERE mstr_report_id = v_a;
    BEGIN
        v_b := pg_temp.new_report(v_p1, 'B', true);
        RAISE EXCEPTION 'R1 同じ画面に標準が 2 件できた';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;
    v_b := pg_temp.new_report(v_p1, 'B'); -- 標準でないものは、何件でも

    -- R2: 標準の切り替え
    v_row := tests.report_set_default(v_b, v_staff);
    IF v_row.mstr_report_id <> v_b OR v_row.is_default IS NOT TRUE THEN RAISE EXCEPTION 'R2 戻り値が標準にしたレポートでない'; END IF;
    IF (SELECT is_default FROM tests.mstr_report WHERE mstr_report_id = v_a) IS NOT FALSE THEN RAISE EXCEPTION 'R2 前の標準が外れていない'; END IF;
    SELECT count(*) INTO v_n FROM tests.mstr_report WHERE info_access_path_id = v_p1 AND is_default AND remove IS FALSE;
    IF v_n <> 1 THEN RAISE EXCEPTION 'R2 標準が % 件', v_n; END IF;
    v_row := tests.report_set_default(v_b, v_staff); -- すでに標準
    IF v_row.mstr_report_id <> v_b OR v_row.is_default IS NOT TRUE THEN RAISE EXCEPTION 'R2 すでに標準のとき、戻り値が空'; END IF;
    v_row := tests.report_set_default(v_a, v_staff); -- 戻す
    IF v_row.is_default IS NOT TRUE OR (SELECT is_default FROM tests.mstr_report WHERE mstr_report_id = v_b) IS NOT FALSE THEN
        RAISE EXCEPTION 'R2 標準を戻せない';
    END IF;

    -- R3: 別の画面は別々
    v_d := pg_temp.new_report(v_p2, 'D', true);
    IF (SELECT is_default FROM tests.mstr_report WHERE mstr_report_id = v_a) IS NOT TRUE THEN RAISE EXCEPTION 'R3 別の画面の標準が、この画面の標準を外した'; END IF;
    PERFORM tests.report_set_default(v_b, v_staff);
    IF (SELECT is_default FROM tests.mstr_report WHERE mstr_report_id = v_d) IS NOT TRUE THEN RAISE EXCEPTION 'R3 この画面の切り替えが、別の画面の標準を外した'; END IF;

    -- R4: コードは画面ごとに一意
    BEGIN
        PERFORM pg_temp.new_report(v_p1, 'A');
        RAISE EXCEPTION 'R4 同じ画面で同じコードを登録できた';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;
    v_c := pg_temp.new_report(v_p2, 'A'); -- 別の画面なら使える
    UPDATE tests.mstr_report SET remove = true WHERE mstr_report_id = v_c;
    v_c := pg_temp.new_report(v_p2, 'A'); -- 削除したあとは再利用できる
    UPDATE tests.mstr_report SET remove = true WHERE mstr_report_id = v_c;

    -- R5: エラー
    BEGIN
        PERFORM tests.report_set_default(gen_random_uuid(), v_staff);
        RAISE EXCEPTION 'R5 無いレポートを標準にできた';
    EXCEPTION WHEN SQLSTATE 'OPR01' THEN NULL;
    END;
    BEGIN
        PERFORM tests.report_set_default(v_c, v_staff);
        RAISE EXCEPTION 'R5 削除済みのレポートを標準にできた';
    EXCEPTION WHEN SQLSTATE 'OPR03' THEN NULL;
    END;

    -- R6: ビュー(v_p1 には A・B。標準は B。v_p2 には D(標準)と削除済みの C)
    SELECT count(*) INTO v_n FROM tests.v_report_for_screen WHERE usecase_path = '/test/report-a';
    IF v_n <> 2 THEN RAISE EXCEPTION 'R6 画面 a のレポートが % 件', v_n; END IF;
    IF (SELECT mstr_report_id FROM tests.v_report_for_screen WHERE usecase_path = '/test/report-a' AND is_default) <> v_b THEN
        RAISE EXCEPTION 'R6 標準がビューに出ていない';
    END IF;
    SELECT count(*) INTO v_n FROM tests.v_report_for_screen WHERE usecase_path = '/test/report-b';
    IF v_n <> 1 THEN RAISE EXCEPTION 'R6 削除済みがビューに出ている (%)', v_n; END IF;
    IF (SELECT has_file FROM tests.v_report_for_screen WHERE mstr_report_id = v_a) IS NOT FALSE THEN RAISE EXCEPTION 'R6 ファイルが無いのに has_file'; END IF;
    INSERT INTO tests.trans_file (binary_data, name, media_type) VALUES ('', 'a.json', 'application/json');
    UPDATE tests.mstr_report SET trans_file_id = (SELECT trans_file_id FROM tests.trans_file WHERE name = 'a.json' ORDER BY update_at DESC LIMIT 1)
     WHERE mstr_report_id = v_a;
    IF (SELECT (has_file AND file_name = 'a.json' AND file_media_type = 'application/json')
          FROM tests.v_report_for_screen WHERE mstr_report_id = v_a) IS NOT TRUE THEN
        RAISE EXCEPTION 'R6 ファイルの名前・種類がビューに出ていない';
    END IF;

    -- R7: 標準を削除して 0 件になっても、別のレポートを標準にできる
    UPDATE tests.mstr_report SET remove = true WHERE mstr_report_id = v_b;
    SELECT count(*) INTO v_n FROM tests.mstr_report WHERE info_access_path_id = v_p1 AND is_default AND remove IS FALSE;
    IF v_n <> 0 THEN RAISE EXCEPTION 'R7 削除した標準が、標準として残っている (%)', v_n; END IF;
    v_row := tests.report_set_default(v_a, v_staff);
    IF v_row.is_default IS NOT TRUE THEN RAISE EXCEPTION 'R7 標準にできない'; END IF;
    v_e := v_a; -- R8 で使う

    -- R9: レコードレポート(is_record)。標準は画面と種類ごとに 1 件
    INSERT INTO tests.mstr_report (info_access_path_id, names, code, is_record, is_default)
    VALUES (v_p1, pg_temp.nm2('試験のレコード R1'), 'R1', true, true) RETURNING mstr_report_id INTO v_c;
    INSERT INTO tests.mstr_report (info_access_path_id, names, code, is_record)
    VALUES (v_p1, pg_temp.nm2('試験のレコード R2'), 'R2', true) RETURNING mstr_report_id INTO v_d;
    -- R9b 履歴(history_mstr_report): is_record が履歴に入り、種類の変更は履歴の新しい版になる
    IF (SELECT is_record FROM tests.history_mstr_report WHERE mstr_report_id = v_d ORDER BY revision DESC LIMIT 1) IS NOT TRUE THEN
        RAISE EXCEPTION 'R9b 履歴に is_record が入っていない';
    END IF;
    SELECT count(*) INTO v_n FROM tests.history_mstr_report WHERE mstr_report_id = v_d;
    UPDATE tests.mstr_report SET is_record = false WHERE mstr_report_id = v_d; -- 標準でないものの種類を変える
    IF (SELECT count(*) FROM tests.history_mstr_report WHERE mstr_report_id = v_d) <> v_n + 1 THEN
        RAISE EXCEPTION 'R9b 種類の変更が履歴の新しい版にならない';
    END IF;
    IF (SELECT is_record FROM tests.history_mstr_report WHERE mstr_report_id = v_d ORDER BY revision DESC LIMIT 1) IS NOT FALSE THEN
        RAISE EXCEPTION 'R9b 履歴の is_record が更新されていない';
    END IF;
    UPDATE tests.mstr_report SET is_record = true WHERE mstr_report_id = v_d; -- 戻す
    -- リストの標準(v_a)と、レコードの標準(v_c)が、同じ画面に並ぶ
    IF (SELECT count(*) FROM tests.mstr_report WHERE info_access_path_id = v_p1 AND is_default AND remove IS FALSE) <> 2 THEN
        RAISE EXCEPTION 'R9 リストとレコードの標準が並ばない';
    END IF;
    BEGIN
        INSERT INTO tests.mstr_report (info_access_path_id, names, code, is_record, is_default)
        VALUES (v_p1, pg_temp.nm2('試験のレコード R3'), 'R3', true, true);
        RAISE EXCEPTION 'R9 同じ画面に、レコードの標準が 2 件できた';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;
    -- 切り替えは、同じ種類の中だけ(レコードの切り替えが、リストの標準を外さない)
    v_row := tests.report_set_default(v_d, v_staff);
    IF v_row.is_record IS NOT TRUE OR v_row.is_default IS NOT TRUE THEN RAISE EXCEPTION 'R9 レコードの標準にできない'; END IF;
    IF (SELECT is_default FROM tests.mstr_report WHERE mstr_report_id = v_c) IS NOT FALSE THEN RAISE EXCEPTION 'R9 前のレコードの標準が外れていない'; END IF;
    IF (SELECT is_default FROM tests.mstr_report WHERE mstr_report_id = v_a) IS NOT TRUE THEN RAISE EXCEPTION 'R9 レコードの切り替えが、リストの標準を外した'; END IF;
    -- ビューに種類が出る
    IF (SELECT is_record FROM tests.v_report_for_screen WHERE mstr_report_id = v_d) IS NOT TRUE THEN RAISE EXCEPTION 'R9 ビューの is_record が違う'; END IF;
    UPDATE tests.mstr_report SET remove = true WHERE mstr_report_id IN (v_c, v_d);

    -- R8: 権限
    IF (SELECT count(*) FROM pg_roles WHERE rolname IN ('pms_user', 'pms_admin')) <> 2 THEN
        RAISE NOTICE 'R8 を省く: ロール pms_user・pms_admin が無い';
        RETURN;
    END IF;
    BEGIN
        CREATE ROLE tmp_report_user NOLOGIN IN ROLE pms_user;
        CREATE ROLE tmp_report_admin NOLOGIN IN ROLE pms_user, pms_admin;
    EXCEPTION WHEN insufficient_privilege THEN
        RAISE NOTICE 'R8 を省く: ロールを作る権限が無い';
        RETURN;
    END;
    BEGIN
        SET LOCAL ROLE tmp_report_user;
        PERFORM pg_temp.new_report(v_p2, 'U1');
        RESET ROLE;
        RAISE EXCEPTION 'R8 一般ユーザーがレポートを登録できた';
    EXCEPTION
        WHEN SQLSTATE 'ADM01' THEN RESET ROLE;
        WHEN insufficient_privilege THEN RESET ROLE; RAISE NOTICE 'R8 を省く: 表の権限が無い';
    END;
    BEGIN
        SET LOCAL ROLE tmp_report_user;
        PERFORM tests.report_set_default(v_e, v_staff);
        RESET ROLE;
        RAISE EXCEPTION 'R8 一般ユーザーが標準を切り替えられた';
    EXCEPTION
        WHEN SQLSTATE 'ADM01' THEN RESET ROLE;
        WHEN insufficient_privilege THEN RESET ROLE; RAISE NOTICE 'R8 を省く: 関数・表の権限が無い';
    END;
    BEGIN
        SET LOCAL ROLE tmp_report_admin;
        PERFORM tests.report_set_default(v_e, v_staff);
        PERFORM pg_temp.new_report(v_p2, 'U2');
        RESET ROLE;
    EXCEPTION WHEN insufficient_privilege THEN RESET ROLE; RAISE NOTICE 'R8 の管理者を省く: 関数・表の権限が無い';
    END;
END $$;

ROLLBACK;

-- 20261225_0001 部品表の所要量(mstr_item_tree.quantity・history_mstr_item_tree.quantity)の桁を広げる
-- numeric(10,2) → numeric(14,6)。0.006(kg)のような小さい所要量が 0.01 に丸められて保存されていた(エラーなし)。
-- この列に依存するビュー(連鎖を含む)は、列の型を変えられないため、定義・コメント・権限・所有者を控えて作り直す。
-- 実行: psql -v ON_ERROR_STOP=1 -d <DB> -f このファイル(既に numeric(14,6) なら何もしない)
SET search_path TO tests, public;

DO $$
DECLARE
    r record;
    v_acl record;
BEGIN
    IF (SELECT numeric_scale FROM information_schema.columns
        WHERE table_schema = 'tests' AND table_name = 'mstr_item_tree' AND column_name = 'quantity') = 6 THEN
        RAISE NOTICE '桁は変更済み';
        RETURN;
    END IF;

    -- 依存するビュー(連鎖)と、深さ(深いほど後に作る)
    CREATE TEMP TABLE _dep_views ON COMMIT DROP AS
    WITH RECURSIVE dep AS (
        SELECT v.oid AS oid, 1 AS lvl
        FROM pg_depend d
        JOIN pg_rewrite rw ON rw.oid = d.objid
        JOIN pg_class v ON v.oid = rw.ev_class AND v.relkind = 'v'
        JOIN pg_attribute a ON a.attrelid = d.refobjid AND a.attnum = d.refobjsubid
        WHERE d.refobjid IN ('tests.mstr_item_tree'::regclass, 'tests.history_mstr_item_tree'::regclass)
          AND a.attname = 'quantity'
        UNION
        SELECT v.oid, dep.lvl + 1
        FROM dep
        JOIN pg_depend d ON d.refobjid = dep.oid
        JOIN pg_rewrite rw ON rw.oid = d.objid
        JOIN pg_class v ON v.oid = rw.ev_class AND v.relkind = 'v'
        WHERE v.oid <> dep.oid
    )
    SELECT oid, max(lvl) AS lvl FROM dep GROUP BY oid;

    -- 控え(定義・所有者・コメント・列のコメント・権限)
    CREATE TEMP TABLE _view_def ON COMMIT DROP AS
    SELECT dv.oid, dv.lvl, c.relname::text AS name,
           pg_get_viewdef(dv.oid, true) AS def,
           pg_get_userbyid(c.relowner) AS owner,
           obj_description(dv.oid, 'pg_class') AS comment,
           c.reloptions AS options
    FROM _dep_views dv JOIN pg_class c ON c.oid = dv.oid;

    CREATE TEMP TABLE _view_col_comment ON COMMIT DROP AS
    SELECT dv.oid, a.attname::text AS col, d.description
    FROM _dep_views dv
    JOIN pg_attribute a ON a.attrelid = dv.oid AND a.attnum > 0 AND NOT a.attisdropped
    JOIN pg_description d ON d.objoid = dv.oid AND d.classoid = 'pg_class'::regclass AND d.objsubid = a.attnum;

    CREATE TEMP TABLE _view_grant ON COMMIT DROP AS
    SELECT dv.oid, pg_get_userbyid(x.grantee) AS grantee, x.privilege_type
    FROM _dep_views dv
    JOIN pg_class c ON c.oid = dv.oid
    CROSS JOIN LATERAL aclexplode(c.relacl) x
    WHERE x.grantee <> 0 AND x.grantee <> c.relowner;

    -- ビューの型(行の型)に依存する関数(戻り値・引数がビューの型)。ビューより先に落とし、ビューのあとに作り直す
    CREATE TEMP TABLE _fn_def ON COMMIT DROP AS
    SELECT DISTINCT p.oid, p.oid::regprocedure::text AS sig,
           pg_get_functiondef(p.oid) AS def,
           pg_get_userbyid(p.proowner) AS owner,
           obj_description(p.oid, 'pg_proc') AS comment,
           p.proacl AS acl
    FROM _dep_views dv
    JOIN pg_class c ON c.oid = dv.oid
    JOIN pg_depend d ON d.refobjid = c.reltype AND d.classid = 'pg_proc'::regclass
    JOIN pg_proc p ON p.oid = d.objid;

    CREATE TEMP TABLE _fn_grant ON COMMIT DROP AS
    SELECT f.oid, pg_get_userbyid(x.grantee) AS grantee, x.privilege_type
    FROM _fn_def f CROSS JOIN LATERAL aclexplode(f.acl) x
    WHERE x.grantee <> 0 AND x.grantee <> (SELECT proowner FROM pg_proc WHERE oid = f.oid);

    FOR r IN SELECT sig FROM _fn_def LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig;
    END LOOP;

    -- 深いものから落とす
    FOR r IN SELECT name FROM _view_def ORDER BY lvl DESC, name LOOP
        EXECUTE format('DROP VIEW tests.%I', r.name);
    END LOOP;

    ALTER TABLE tests.mstr_item_tree ALTER COLUMN quantity TYPE numeric(14,6);
    ALTER TABLE tests.history_mstr_item_tree ALTER COLUMN quantity TYPE numeric(14,6);

    -- 浅いものから作り直す
    FOR r IN SELECT * FROM _view_def ORDER BY lvl, name LOOP
        EXECUTE format('CREATE VIEW tests.%I AS %s', r.name, r.def);
        EXECUTE format('ALTER VIEW tests.%I OWNER TO %I', r.name, r.owner);
        IF r.comment IS NOT NULL THEN
            EXECUTE format('COMMENT ON VIEW tests.%I IS %L', r.name, r.comment);
        END IF;
        FOR v_acl IN SELECT col, description FROM _view_col_comment WHERE oid = r.oid LOOP
            EXECUTE format('COMMENT ON COLUMN tests.%I.%I IS %L', r.name, v_acl.col, v_acl.description);
        END LOOP;
        FOR v_acl IN SELECT grantee, privilege_type FROM _view_grant WHERE oid = r.oid LOOP
            EXECUTE format('GRANT %s ON tests.%I TO %I', v_acl.privilege_type, r.name, v_acl.grantee);
        END LOOP;
    END LOOP;
    -- 関数を作り直す(定義・所有者・コメント(@omit などのタグ)・権限)
    FOR r IN SELECT * FROM _fn_def LOOP
        EXECUTE r.def;
        EXECUTE format('ALTER FUNCTION %s OWNER TO %I', r.sig, r.owner);
        IF r.comment IS NOT NULL THEN
            EXECUTE format('COMMENT ON FUNCTION %s IS %L', r.sig, r.comment);
        END IF;
        FOR v_acl IN SELECT grantee, privilege_type FROM _fn_grant WHERE oid = r.oid LOOP
            EXECUTE format('GRANT %s ON FUNCTION %s TO %I', v_acl.privilege_type, r.sig, v_acl.grantee);
        END LOOP;
    END LOOP;
END $$;

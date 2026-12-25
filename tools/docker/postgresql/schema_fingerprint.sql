-- スキーマの指紋(2 つの DB を比べるための問い合わせ)。
-- 使い方: 比べる DB のそれぞれで実行して出力をファイルに保存し、diff する(空のクラスタに 01〜09 を流した DB と、DDL を当てた DB など)。
--   psql -At -d test_avocado -f tools/docker/postgresql/schema_fingerprint.sql > a.txt
-- 関数・ビューは本文と COMMENT の md5、列は型・精度・NULL・既定値、制約は定義、ビュー・関数は権限(ACL)を並べる。
-- ※ ビューの本文は、作った時期の PostgreSQL の出力の違い(列の別名 AS text など)だけで md5 が変わることがある。差が出たら本文の diff を見て判断する。
select 'F '||p.oid::regprocedure||' '||md5(pg_get_functiondef(p.oid))||' '||md5(coalesce(obj_description(p.oid,'pg_proc'),''))
  from pg_proc p where p.pronamespace = 'tests'::regnamespace
union all
select 'V '||c.relname||' '||md5(pg_get_viewdef(c.oid))||' '||md5(coalesce(obj_description(c.oid,'pg_class'),''))
  from pg_class c where c.relnamespace = 'tests'::regnamespace and c.relkind = 'v'
union all
select 'C '||table_name||'.'||column_name||' '||data_type||' '||coalesce(numeric_precision::text,'')||','||coalesce(numeric_scale::text,'')||' '||is_nullable||' '||coalesce(column_default,'')
  from information_schema.columns where table_schema = 'tests'
union all
select 'T '||c.relname||' '||c.relkind::text
  from pg_class c where c.relnamespace = 'tests'::regnamespace and c.relkind in ('r','i')
union all
select 'K '||conrelid::regclass||' '||conname||' '||pg_get_constraintdef(oid)
  from pg_constraint where connamespace = 'tests'::regnamespace
union all
select 'G '||c.relname||' '||coalesce(c.relacl::text,'')
  from pg_class c where c.relnamespace = 'tests'::regnamespace and c.relkind = 'v'
union all
select 'GF '||p.oid::regprocedure||' '||coalesce(p.proacl::text,'')
  from pg_proc p where p.pronamespace = 'tests'::regnamespace
order by 1;

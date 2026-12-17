-- 環境変数 → psql 変数（postgres:15 の psql は \getenv が使える）
\getenv db_svr      DB_SVR
\getenv db_test_svr DB_TEST_SVR

CREATE DATABASE :"db_svr";
CREATE DATABASE :"db_test_svr";

-- JIT はオフ(PostGraphile の複雑なビューの問い合わせで、JIT のコンパイルに十数秒かかり、20 秒の上限を超えたため)
ALTER DATABASE :"db_svr" SET jit = off;
ALTER DATABASE :"db_test_svr" SET jit = off;

-- 20261216_0003 シミュレーションの結果の表(sim_run・sim_candidate・sim_mrp_result)と sim_save の DDL(差分)
-- 決定: issue/202612.md#20261215_0001 の 5.3・B.4。追記のみ(取り消しは remove = true)。
-- 切り離し: 運用の表への外部キーを持たない(値で写す)。担当者・品目・MRP の実行の ID も値。sim_* の中の外部キーだけ持つ。
-- トランザクションの表なので履歴の表は持たない。既存の DB に当てるときだけ使う(取り込み後は 06 に入る)。
\getenv db_test_svr DB_TEST_SVR
\connect :"db_test_svr"
SET search_path TO tests, public;

CREATE TABLE tests.sim_run (
  sim_run_id uuid DEFAULT gen_random_uuid() NOT NULL,
  run_at timestamp DEFAULT now() NOT NULL,
  mrp_preview boolean DEFAULT false NOT NULL,
  horizon_days integer NOT NULL,
  trials integer DEFAULT 1 NOT NULL,
  seed bigint,
  answer_due timestamp,
  trans_mrp_run_id uuid,
  snapshot jsonb NOT NULL,
  result jsonb NOT NULL,
  summary jsonb,
  staff_history_id uuid NOT NULL,
  staff_id uuid NOT NULL,
  symbol varchar(16) DEFAULT '',
  remarks varchar(1024),
  update_at timestamp DEFAULT now(),
  update_user_id uuid,
  update_user_history_id uuid,
  remove boolean DEFAULT false,
  CONSTRAINT sim_run_pk PRIMARY KEY (sim_run_id),
  CONSTRAINT sim_run_ck1 CHECK (horizon_days >= 1 AND horizon_days <= 3660),
  CONSTRAINT sim_run_ck2 CHECK (trials >= 1)
);
ALTER TABLE tests.sim_run ADD CONSTRAINT sim_run_ix1 UNIQUE (symbol);
COMMENT ON TABLE tests.sim_run IS 'シミュレーションの実行(1 行 = 1 回。追記のみ。運用の表への外部キーを持たない)';
COMMENT ON COLUMN tests.sim_run.sim_run_id IS 'シミュレーション実行ID';
COMMENT ON COLUMN tests.sim_run.run_at IS '実行日時';
COMMENT ON COLUMN tests.sim_run.mrp_preview IS 'MRP の事前検証(false は納期調整)';
COMMENT ON COLUMN tests.sim_run.horizon_days IS '期限までの日数';
COMMENT ON COLUMN tests.sim_run.trials IS '試行回数';
COMMENT ON COLUMN tests.sim_run.seed IS '乱数の種(同じ種で同じ結果)';
COMMENT ON COLUMN tests.sim_run.answer_due IS '回答納期(納期調整)';
COMMENT ON COLUMN tests.sim_run.trans_mrp_run_id IS 'MRP の実行ID(値。外部キーではない)';
COMMENT ON COLUMN tests.sim_run.snapshot IS '条件のスナップショット(simulation_snapshot の戻りの写し)';
COMMENT ON COLUMN tests.sim_run.result IS '結果(刻みごとの時系列・注文ごとの予測)';
COMMENT ON COLUMN tests.sim_run.summary IS '要約(履歴の一覧で並べる値)';
COMMENT ON COLUMN tests.sim_run.staff_history_id IS '担当者履歴ID(値)';
COMMENT ON COLUMN tests.sim_run.staff_id IS '担当者ID(値)';
COMMENT ON COLUMN tests.sim_run.symbol IS 'リニアシンボル';
COMMENT ON COLUMN tests.sim_run.remarks IS '備考';
COMMENT ON COLUMN tests.sim_run.update_at IS '更新日時';
COMMENT ON COLUMN tests.sim_run.update_user_id IS '更新者ID';
COMMENT ON COLUMN tests.sim_run.update_user_history_id IS '更新者履歴ID';
COMMENT ON COLUMN tests.sim_run.remove IS '削除';

CREATE TABLE tests.sim_candidate (
  sim_candidate_id uuid DEFAULT gen_random_uuid() NOT NULL,
  sim_run_id uuid NOT NULL,
  item_id uuid NOT NULL,
  quantity numeric(10,2) NOT NULL,
  express boolean DEFAULT false NOT NULL,
  desired_due timestamp,
  symbol varchar(16) DEFAULT '',
  remarks varchar(1024),
  update_at timestamp DEFAULT now(),
  update_user_id uuid,
  update_user_history_id uuid,
  remove boolean DEFAULT false,
  CONSTRAINT sim_candidate_pk PRIMARY KEY (sim_candidate_id),
  CONSTRAINT sim_candidate_ck1 CHECK (quantity > 0)
);
ALTER TABLE tests.sim_candidate ADD CONSTRAINT sim_candidate_ix1 UNIQUE (symbol);
ALTER TABLE tests.sim_candidate ADD CONSTRAINT sim_candidate_fk1 FOREIGN KEY (sim_run_id) REFERENCES tests.sim_run (sim_run_id) DEFERRABLE INITIALLY DEFERRED;
COMMENT ON TABLE tests.sim_candidate IS 'シミュレーションの候補の注文(まだ登録していない注文。追記のみ。品目は値で写す)';
COMMENT ON COLUMN tests.sim_candidate.sim_candidate_id IS '候補ID';
COMMENT ON COLUMN tests.sim_candidate.sim_run_id IS 'シミュレーション実行ID';
COMMENT ON COLUMN tests.sim_candidate.item_id IS '品目ID(値。外部キーではない)';
COMMENT ON COLUMN tests.sim_candidate.quantity IS '数量';
COMMENT ON COLUMN tests.sim_candidate.express IS '特急';
COMMENT ON COLUMN tests.sim_candidate.desired_due IS '希望の納期';
COMMENT ON COLUMN tests.sim_candidate.symbol IS 'リニアシンボル';
COMMENT ON COLUMN tests.sim_candidate.remarks IS '備考';
COMMENT ON COLUMN tests.sim_candidate.update_at IS '更新日時';
COMMENT ON COLUMN tests.sim_candidate.update_user_id IS '更新者ID';
COMMENT ON COLUMN tests.sim_candidate.update_user_history_id IS '更新者履歴ID';
COMMENT ON COLUMN tests.sim_candidate.remove IS '削除';

CREATE TABLE tests.sim_mrp_result (
  sim_mrp_result_id uuid DEFAULT gen_random_uuid() NOT NULL,
  sim_run_id uuid NOT NULL,
  result jsonb NOT NULL,
  symbol varchar(16) DEFAULT '',
  remarks varchar(1024),
  update_at timestamp DEFAULT now(),
  update_user_id uuid,
  update_user_history_id uuid,
  remove boolean DEFAULT false,
  CONSTRAINT sim_mrp_result_pk PRIMARY KEY (sim_mrp_result_id)
);
ALTER TABLE tests.sim_mrp_result ADD CONSTRAINT sim_mrp_result_ix1 UNIQUE (symbol);
ALTER TABLE tests.sim_mrp_result ADD CONSTRAINT sim_mrp_result_fk1 FOREIGN KEY (sim_run_id) REFERENCES tests.sim_run (sim_run_id) DEFERRABLE INITIALLY DEFERRED;
COMMENT ON TABLE tests.sim_mrp_result IS 'MRP の事前検証で読み出した結果(提案・ペギング・負荷。巻き戻した後も残す写し。追記のみ)';
COMMENT ON COLUMN tests.sim_mrp_result.sim_mrp_result_id IS 'MRP 結果ID';
COMMENT ON COLUMN tests.sim_mrp_result.sim_run_id IS 'シミュレーション実行ID';
COMMENT ON COLUMN tests.sim_mrp_result.result IS '結果(jsonb)';
COMMENT ON COLUMN tests.sim_mrp_result.symbol IS 'リニアシンボル';
COMMENT ON COLUMN tests.sim_mrp_result.remarks IS '備考';
COMMENT ON COLUMN tests.sim_mrp_result.update_at IS '更新日時';
COMMENT ON COLUMN tests.sim_mrp_result.update_user_id IS '更新者ID';
COMMENT ON COLUMN tests.sim_mrp_result.update_user_history_id IS '更新者履歴ID';
COMMENT ON COLUMN tests.sim_mrp_result.remove IS '削除';

DO $do$
DECLARE t text;
BEGIN
    FOREACH t IN ARRAY ARRAY['sim_run', 'sim_candidate', 'sim_mrp_result'] LOOP
        EXECUTE format($f$
CREATE OR REPLACE FUNCTION tests.trg_01_updatetimes_%1$s() RETURNS trigger AS
$BODY$
BEGIN
    IF (TG_OP = 'UPDATE') THEN
        NEW.update_at:=now();
        RETURN NEW;
    ELSEIF (TG_OP='INSERT') THEN
        NEW.%1$s_id := gen_random_uuid();
        NEW.update_at:=now();
        RETURN NEW;
    ELSEIF (TG_OP = 'DELETE') THEN
        RETURN OLD;
    END IF;
END
$BODY$
LANGUAGE plpgsql VOLATILE$f$, t);
    END LOOP;
END $do$;
CREATE TRIGGER trg_01_updatetimes_sim_run BEFORE INSERT OR UPDATE OR DELETE ON tests.sim_run FOR EACH ROW EXECUTE FUNCTION tests.trg_01_updatetimes_sim_run();
CREATE TRIGGER trg_04_symbol_sim_run BEFORE INSERT ON tests.sim_run FOR EACH ROW EXECUTE FUNCTION tests.trg_gen_symbol_by_month();
CREATE TRIGGER trg_01_updatetimes_sim_candidate BEFORE INSERT OR UPDATE OR DELETE ON tests.sim_candidate FOR EACH ROW EXECUTE FUNCTION tests.trg_01_updatetimes_sim_candidate();
CREATE TRIGGER trg_04_symbol_sim_candidate BEFORE INSERT ON tests.sim_candidate FOR EACH ROW EXECUTE FUNCTION tests.trg_gen_symbol_by_month();
CREATE TRIGGER trg_01_updatetimes_sim_mrp_result BEFORE INSERT OR UPDATE OR DELETE ON tests.sim_mrp_result FOR EACH ROW EXECUTE FUNCTION tests.trg_01_updatetimes_sim_mrp_result();
CREATE TRIGGER trg_04_symbol_sim_mrp_result BEFORE INSERT ON tests.sim_mrp_result FOR EACH ROW EXECUTE FUNCTION tests.trg_gen_symbol_by_month();

CREATE OR REPLACE FUNCTION tests.sim_save(
    p_snapshot jsonb,
    p_result jsonb,
    p_mrp_preview boolean DEFAULT false,
    p_remarks varchar DEFAULT NULL,
    p_staff_id uuid DEFAULT NULL,
    p_mrp_result jsonb DEFAULT NULL,
    p_mrp_run_id uuid DEFAULT NULL
) RETURNS tests.sim_run AS $$
DECLARE
    v_st record; v_run tests.sim_run; c jsonb; v_h integer; v_trials integer;
BEGIN
    SELECT * INTO v_st FROM tests.op_staff(p_staff_id);
    IF p_snapshot IS NULL OR jsonb_typeof(p_snapshot) <> 'object' THEN
        RAISE EXCEPTION '条件(p_snapshot)はオブジェクトで渡してください' USING ERRCODE = 'OPR02';
    END IF;
    IF p_result IS NULL OR jsonb_typeof(p_result) <> 'object' THEN
        RAISE EXCEPTION '結果(p_result)はオブジェクトで渡してください' USING ERRCODE = 'OPR02';
    END IF;
    v_h := COALESCE((p_snapshot ->> 'horizon_days')::integer, 365);
    v_trials := COALESCE((p_result ->> 'trials')::integer, 1);
    IF v_h < 1 OR v_h > 3660 OR v_trials < 1 THEN
        RAISE EXCEPTION '期間・試行回数が不正です(期間 %, 試行 %)', v_h, v_trials USING ERRCODE = 'OPR02';
    END IF;
    IF p_snapshot -> 'candidate' IS NOT NULL AND jsonb_typeof(p_snapshot -> 'candidate') <> 'array' THEN
        RAISE EXCEPTION '候補は配列で渡してください' USING ERRCODE = 'OPR02';
    END IF;
    INSERT INTO tests.sim_run (mrp_preview, horizon_days, trials, seed, answer_due, trans_mrp_run_id, snapshot, result, summary,
        staff_history_id, staff_id, remarks, update_user_id, update_user_history_id)
    VALUES (COALESCE(p_mrp_preview, FALSE), v_h, v_trials, (p_result ->> 'seed')::bigint, (p_result ->> 'answer_due')::timestamp, p_mrp_run_id,
        p_snapshot, p_result, p_result -> 'summary', v_st.staff_history_id, v_st.staff_id, p_remarks, v_st.staff_id, v_st.staff_history_id)
    RETURNING * INTO v_run;
    FOR c IN SELECT * FROM jsonb_array_elements(COALESCE(p_snapshot -> 'candidate', '[]'::jsonb)) LOOP
        IF (c ->> 'item_id') IS NULL OR COALESCE((c ->> 'quantity')::numeric, 0) <= 0 THEN
            RAISE EXCEPTION '候補には item_id と、0 より大きい quantity が必要です' USING ERRCODE = 'OPR02';
        END IF;
        INSERT INTO tests.sim_candidate (sim_run_id, item_id, quantity, express, desired_due, update_user_id, update_user_history_id)
        VALUES (v_run.sim_run_id, (c ->> 'item_id')::uuid, (c ->> 'quantity')::numeric, COALESCE((c ->> 'express')::boolean, FALSE),
                (c ->> 'desired_due')::timestamp, v_st.staff_id, v_st.staff_history_id);
    END LOOP;
    IF p_mrp_result IS NOT NULL THEN
        INSERT INTO tests.sim_mrp_result (sim_run_id, result, update_user_id, update_user_history_id)
        VALUES (v_run.sim_run_id, p_mrp_result, v_st.staff_id, v_st.staff_history_id);
    END IF;
    RETURN v_run;
END
$$ LANGUAGE plpgsql VOLATILE;

COMMENT ON FUNCTION tests.sim_save(jsonb, jsonb, boolean, varchar, uuid, jsonb, uuid) IS 'シミュレーションの結果の保存(実行・候補・MRP の結果。1トランザクション)。p_snapshot = 条件(simulation_snapshot の戻り。candidate の配列を候補の表へ写す)、p_result = 結果(trials・seed・answer_due・summary を持てる)。担当者は引数、省略時は JWT の staff_id。errcode OPR00 担当者が無い / OPR02 引数が不正。戻り値は実行';

DO $$
DECLARE
    v_owner text; v_t text;
BEGIN
    SELECT pg_get_userbyid(c.relowner) INTO v_owner FROM pg_class AS c WHERE c.oid = 'tests.trans_order'::regclass;
    FOREACH v_t IN ARRAY ARRAY['sim_run', 'sim_candidate', 'sim_mrp_result'] LOOP
        EXECUTE format('ALTER TABLE tests.%I OWNER TO %I', v_t, v_owner);
        EXECUTE format('ALTER FUNCTION tests.trg_01_updatetimes_%I() OWNER TO %I', v_t, v_owner);
        IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'pms_user') THEN
            EXECUTE format('GRANT SELECT, INSERT, UPDATE, DELETE ON tests.%I TO pms_user', v_t);
        END IF;
        IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'pms_admin') THEN
            EXECUTE format('GRANT ALL ON tests.%I TO pms_admin', v_t);
        END IF;
    END LOOP;
    EXECUTE format('ALTER FUNCTION tests.sim_save(jsonb, jsonb, boolean, varchar, uuid, jsonb, uuid) OWNER TO %I', v_owner);
END $$;

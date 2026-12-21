ALTER TABLE exit_private.settlements
 DROP CONSTRAINT settlements_outcome_check,
 ADD CONSTRAINT settlements_outcome_check CHECK (outcome IN ('collected','partial','pending','waived','not_applicable','salary_hold')),
 ADD CONSTRAINT settlements_salary_hold_check CHECK (outcome <> 'salary_hold' OR
 (enabled AND expected>0 AND deducted=0 AND deposited=0 AND reason IS NOT DISTINCT FROM 'salary_held' AND follow_up_on IS NULL));
DO $migration$
DECLARE
 body text := pg_get_functiondef('exit_private.save_settlement(bigint,jsonb,integer,text)'::regprocedure);
 old_clause text := $a$outstanding := CASE WHEN s.outcome='waived' THEN 0$a$;
BEGIN
 IF strpos(body,old_clause)=0 THEN RAISE EXCEPTION 'Unexpected settlement definition'; END IF;
 EXECUTE replace(body,old_clause,$b$outstanding := CASE WHEN s.outcome IN ('waived','salary_hold') THEN 0$b$);
END
$migration$;

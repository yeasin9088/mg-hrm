CREATE FUNCTION public.log_employee_rejoin_event() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog AS $$
DECLARE prev_join date; prev_exit date; new_join date;
BEGIN
  BEGIN prev_join := nullif(trim(OLD.join_date),'')::date;
  EXCEPTION WHEN data_exception THEN prev_join := null; END;
  BEGIN prev_exit := nullif(trim(OLD.exit_date),'')::date;
  EXCEPTION WHEN data_exception THEN prev_exit := null; END;
  new_join := nullif(trim(NEW.join_date),'')::date;
  IF new_join IS NULL THEN RETURN NEW; END IF;
  INSERT INTO public.employee_reactivations
    (employee_sys_id,previous_join_date,previous_exit_date,previous_project,new_join_date,new_project,reactivated_by)
  VALUES (NEW.id,prev_join,prev_exit,OLD.project_name,new_join,NEW.project_name,auth.uid());
  RETURN NEW;
END $$;
REVOKE ALL ON FUNCTION public.log_employee_rejoin_event() FROM PUBLIC,anon,authenticated;
CREATE TRIGGER employees_log_rejoin AFTER UPDATE OF status ON public.employees
FOR EACH ROW WHEN (lower(trim(OLD.status)) IN ('inactive','exited') AND lower(trim(NEW.status))='active'
 AND NEW.deleted_at IS NULL AND OLD.deleted_at IS NULL)
EXECUTE FUNCTION public.log_employee_rejoin_event();
-- IEOBEMS development baseline only. Read-only consolidated checks.
BEGIN READ ONLY;
DO $$
DECLARE t text; f text; r record;
BEGIN
 IF (SELECT count(*) FROM information_schema.tables WHERE table_schema='public' AND table_type='BASE TABLE')<>20 THEN RAISE EXCEPTION 'Unexpected public table count'; END IF;
 FOR r IN SELECT * FROM (VALUES ('subjects',190),('students',6),('student_enrollments',6),('practical_batches',2),('student_batch_allocations',6),('student_subject_eligibility',6),('dsy_additional_eligibility',0)) AS v(tbl,expected) LOOP
  DECLARE n bigint; BEGIN EXECUTE format('SELECT count(*) FROM public.%I',r.tbl) INTO n; IF n<>r.expected THEN RAISE EXCEPTION 'Unexpected count for %: %',r.tbl,n; END IF; END;
 END LOOP;
 IF (SELECT count(*) FROM public.students WHERE prn IS NULL)<>2 OR (SELECT count(*) FROM public.student_enrollments WHERE admission_type='DSY')<>1 OR (SELECT count(*) FROM public.student_enrollments WHERE status='ACTIVE')<>6 OR (SELECT count(*) FROM public.student_subject_eligibility WHERE status='ELIGIBLE')<>6 OR EXISTS(SELECT 1 FROM public.subjects WHERE compulsory_override IS NOT NULL) THEN RAISE EXCEPTION 'Unexpected fixture state'; END IF;
 IF EXISTS(SELECT 1 FROM public.subjects s JOIN public.curricula c ON c.id=s.curriculum_id JOIN public.programmes p ON p.id=c.programme_id WHERE p.code='BPHARM' AND s.active) THEN RAISE EXCEPTION 'Institutional subject activated'; END IF;
 FOREACH t IN ARRAY ARRAY['students','student_enrollments','practical_batches','student_batch_allocations','student_subject_eligibility','dsy_additional_eligibility'] LOOP
 IF NOT EXISTS(SELECT 1 FROM pg_class WHERE oid=to_regclass('public.'||t) AND relrowsecurity) OR has_table_privilege('anon','public.'||t,'SELECT,INSERT,UPDATE,DELETE,TRUNCATE') OR has_table_privilege('authenticated','public.'||t,'INSERT,UPDATE,DELETE,TRUNCATE') THEN RAISE EXCEPTION 'Table security mismatch: %',t; END IF;
 END LOOP;
 FOREACH f IN ARRAY ARRAY['require_student_operator','save_student','enroll_student','create_practical_batch','allocate_student_batch','set_student_eligibility','assign_default_eligibility','correct_enrollment_roll','set_enrollment_status','configure_compulsory_subject','set_dsy_additional_eligibility','bulk_import_students','capture_student_change'] LOOP
 IF NOT EXISTS(SELECT 1 FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace WHERE n.nspname='public' AND p.proname=f) THEN RAISE EXCEPTION 'Missing function: %',f; END IF;
 IF EXISTS(SELECT 1 FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace WHERE n.nspname='public' AND p.proname=f AND (NOT p.prosecdef OR has_function_privilege('anon',p.oid,'EXECUTE') OR has_function_privilege('authenticated',p.oid,'EXECUTE') IS DISTINCT FROM (f NOT IN ('require_student_operator','capture_student_change')))) THEN RAISE EXCEPTION 'Function privilege mismatch: %',f; END IF;
 END LOOP;
 IF to_regprocedure('public.bulk_import_students(uuid,jsonb,text,boolean)') IS NULL OR to_regprocedure('public.set_dsy_additional_eligibility(uuid,uuid,text,text)') IS NULL THEN RAISE EXCEPTION 'Missing exact import or DSY signature'; END IF;
 IF (SELECT count(*) FROM information_schema.columns WHERE table_schema='public' AND table_name='audit_logs' AND column_name IN ('before_state','after_state') AND data_type='jsonb')<>2 THEN RAISE EXCEPTION 'Audit columns missing'; END IF;
END $$;
SELECT 'PASS: 003 final baseline checks' AS result;
COMMIT;

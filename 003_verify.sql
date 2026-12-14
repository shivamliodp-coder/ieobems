-- Read-only foundation checks. Run after 003_student_management.sql.
DO $$ DECLARE t text; BEGIN
 FOREACH t IN ARRAY ARRAY['students','student_enrollments','practical_batches','student_batch_allocations','student_subject_eligibility'] LOOP
 IF NOT EXISTS (SELECT 1 FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace WHERE n.nspname='public' AND c.relname=t AND c.relrowsecurity) THEN RAISE EXCEPTION 'Missing table or RLS: %',t; END IF;
 IF NOT has_table_privilege('authenticated',format('public.%I',t),'SELECT') OR has_table_privilege('authenticated',format('public.%I',t),'INSERT,UPDATE,DELETE,TRUNCATE') OR has_table_privilege('anon',format('public.%I',t),'SELECT,INSERT,UPDATE,DELETE,TRUNCATE') THEN RAISE EXCEPTION 'Unexpected grants: %',t; END IF;
 IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='public' AND tablename=t AND policyname='student_read' AND cmd='SELECT') THEN RAISE EXCEPTION 'Missing read policy: %',t; END IF;
 END LOOP;
 IF (SELECT count(*) FROM information_schema.tables WHERE table_schema='public' AND table_type='BASE TABLE')<>19 THEN RAISE EXCEPTION 'Unexpected public table count'; END IF;
 IF (SELECT count(*) FROM public.subjects)<>190 THEN RAISE EXCEPTION 'Subject count changed'; END IF;
 RAISE NOTICE 'PASS: 003 foundation checks';
END $$;
SELECT 'PASS: 003 foundation checks' AS result;

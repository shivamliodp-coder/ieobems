-- Read-only checks; development baseline after 004 foundation.
DO $$
DECLARE t text;
BEGIN
 IF (SELECT count(*) FROM information_schema.tables WHERE table_schema='public' AND table_type='BASE TABLE')<>22 THEN RAISE EXCEPTION 'FAIL: public table count'; END IF;
 FOREACH t IN ARRAY ARRAY['subject_assignments','practical_batch_assignments'] LOOP
 IF NOT EXISTS(SELECT 1 FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace WHERE n.nspname='public' AND c.relname=t AND c.relrowsecurity) THEN RAISE EXCEPTION 'FAIL: RLS %',t; END IF;
 IF has_table_privilege('anon','public.'||t,'SELECT,INSERT,UPDATE,DELETE,TRUNCATE,REFERENCES,TRIGGER') OR has_table_privilege('authenticated','public.'||t,'SELECT,INSERT,UPDATE,DELETE,TRUNCATE,REFERENCES,TRIGGER') THEN RAISE EXCEPTION 'FAIL: grants %',t; END IF;
 END LOOP;
 IF EXISTS(SELECT 1 FROM public.subject_assignments) OR EXISTS(SELECT 1 FROM public.practical_batch_assignments) THEN RAISE EXCEPTION 'FAIL: unexpected assignments'; END IF;
 IF (SELECT count(*) FROM public.subjects)<>190 OR (SELECT count(*) FROM public.students)<>6 OR (SELECT count(*) FROM public.student_enrollments)<>6 OR (SELECT count(*) FROM public.practical_batches)<>2 THEN RAISE EXCEPTION 'FAIL: baseline counts'; END IF;
END $$;
SELECT 'PASS: 004 faculty allocation foundation checks' AS result;

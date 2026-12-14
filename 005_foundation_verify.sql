-- Read-only baseline checks. Run as SQL editor administrator.
BEGIN READ ONLY;
DO $$ DECLARE t text; n bigint; BEGIN
 FOREACH t IN ARRAY ARRAY['programme_outcomes','programme_specific_outcomes','co_versions','course_outcomes','co_outcome_mappings'] LOOP
 IF NOT EXISTS (SELECT 1 FROM pg_class c JOIN pg_namespace s ON s.oid=c.relnamespace WHERE s.nspname='public' AND c.relname=t AND c.relkind='r' AND c.relrowsecurity) THEN RAISE EXCEPTION 'Missing table or RLS: %',t; END IF;
 IF has_table_privilege('anon',format('public.%I',t),'SELECT,INSERT,UPDATE,DELETE,TRUNCATE,REFERENCES,TRIGGER') OR has_table_privilege('authenticated',format('public.%I',t),'SELECT,INSERT,UPDATE,DELETE,TRUNCATE,REFERENCES,TRIGGER') THEN RAISE EXCEPTION 'Unexpected client privilege: %',t; END IF;
 EXECUTE format('SELECT count(*) FROM public.%I',t) INTO n;
 IF n<>0 THEN RAISE EXCEPTION 'Unexpected records: %',t; END IF;
 END LOOP;
 IF (SELECT count(*) FROM information_schema.tables WHERE table_schema='public' AND table_type='BASE TABLE')<>27 THEN RAISE EXCEPTION 'Expected 27 public tables'; END IF;
 IF (SELECT count(*) FROM public.subjects)<>191 OR (SELECT count(*) FROM public.course_offerings)<>3 OR (SELECT count(*) FROM public.students)<>6 OR (SELECT count(*) FROM public.student_enrollments)<>6 OR (SELECT count(*) FROM public.practical_batches)<>3 OR (SELECT count(*) FROM public.student_batch_allocations)<>6 OR (SELECT count(*) FROM public.student_subject_eligibility)<>9 OR (SELECT count(*) FROM public.dsy_additional_eligibility)<>0 OR (SELECT count(*) FROM public.subject_assignments)<>0 OR (SELECT count(*) FROM public.practical_batch_assignments)<>1 THEN RAISE EXCEPTION '004 baseline counts changed'; END IF;
 IF (SELECT count(*) FROM public.subjects s JOIN public.curricula c ON c.id=s.curriculum_id JOIN public.programmes p ON p.id=c.programme_id WHERE p.code='BPHARM' AND c.version='CATALOG-V1' AND NOT s.active)<>188 THEN RAISE EXCEPTION 'Catalog baseline changed'; END IF;
 IF NOT EXISTS(SELECT 1 FROM pg_indexes WHERE schemaname='public' AND indexname='co_versions_current_approved') OR NOT EXISTS(SELECT 1 FROM pg_indexes WHERE schemaname='public' AND indexname='co_versions_working') THEN RAISE EXCEPTION 'Missing version indexes'; END IF;
END $$;
ROLLBACK;
SELECT 'PASS: 005 outcomes foundation checks' AS result;

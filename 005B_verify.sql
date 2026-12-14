-- Read-only structural verification, not functional tests.
DO $$ DECLARE s text; f oid; t text; BEGIN
 FOREACH s IN ARRAY ARRAY['save_co_outcome_mapping(uuid,text,uuid,integer,text)','remove_co_outcome_mapping(uuid,text)','save_co_mapping_matrix(uuid,jsonb,text)','save_programme_outcome(uuid,text,text,text,text)','require_co_editor(uuid,text)','create_co_draft(uuid,text)','save_course_outcome(uuid,text,text,text)','remove_course_outcome(uuid,text)'] LOOP
 f:=to_regprocedure('public.'||s);
 IF f IS NULL THEN RAISE EXCEPTION 'Missing function %',s; END IF;
 IF NOT EXISTS(SELECT 1 FROM pg_proc WHERE oid=f AND prosecdef AND proconfig @> ARRAY['search_path=""']) THEN RAISE EXCEPTION 'Unsafe function configuration %',s; END IF;
 IF has_function_privilege('anon',f,'EXECUTE') OR has_function_privilege('authenticated',f,'EXECUTE') IS DISTINCT FROM (s NOT LIKE 'require_co_editor%') THEN RAISE EXCEPTION 'Unexpected grants %',s; END IF;
 END LOOP;
 FOREACH t IN ARRAY ARRAY['programme_outcomes','programme_specific_outcomes','co_versions','course_outcomes','co_outcome_mappings'] LOOP
 IF NOT EXISTS(SELECT 1 FROM pg_class WHERE oid=to_regclass('public.'||t) AND relrowsecurity) OR has_table_privilege('authenticated','public.'||t,'SELECT,INSERT,UPDATE,DELETE,TRUNCATE') OR has_table_privilege('anon','public.'||t,'SELECT,INSERT,UPDATE,DELETE,TRUNCATE') THEN RAISE EXCEPTION 'Unexpected table access %',t; END IF;
 END LOOP;
 IF (SELECT count(*) FROM information_schema.tables WHERE table_schema='public' AND table_type='BASE TABLE')<>27 OR (SELECT count(*) FROM public.subjects)<>191 OR (SELECT count(*) FROM public.students)<>6 OR EXISTS(SELECT 1 FROM public.programme_outcomes) OR EXISTS(SELECT 1 FROM public.programme_specific_outcomes) OR EXISTS(SELECT 1 FROM public.co_versions) OR EXISTS(SELECT 1 FROM public.course_outcomes) OR EXISTS(SELECT 1 FROM public.co_outcome_mappings) THEN RAISE EXCEPTION 'Baseline mismatch'; END IF;
END $$;
SELECT 'PASS: 005B mapping operations baseline' AS result;

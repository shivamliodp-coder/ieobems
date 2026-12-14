-- Development only. Run after 004 seed. All test mutations rolled back.
BEGIN;
SELECT set_config('demo.practical',(SELECT o.id::text FROM public.course_offerings o JOIN public.subjects s ON s.id=o.subject_id WHERE s.code='DEMO104P'),true),set_config('demo.si',(SELECT id::text FROM auth.users WHERE email='si@ieobems.example'),true),set_config('demo.inactive',(SELECT id::text FROM auth.users WHERE email='inactive@ieobems.example'),true),set_config('demo.hod',(SELECT id::text FROM auth.users WHERE email='hod@ieobems.example'),true),set_config('demo.theory',(SELECT o.id::text FROM public.course_offerings o JOIN public.cohorts c ON c.id=o.cohort_id JOIN public.subjects s ON s.id=o.subject_id WHERE c.class_label='DEMO-NEW' AND s.component='THEORY'),true),set_config('demo.batch',(SELECT batch_id::text FROM public.practical_batch_assignments WHERE ended_at IS NULL),true);
SELECT set_config('request.jwt.claim.sub',current_setting('demo.si'),true);
SET LOCAL ROLE authenticated;
DO $$ BEGIN
IF (SELECT count(*) FROM public.students)<>2 OR EXISTS(SELECT 1 FROM public.students WHERE full_name NOT IN ('Fictional Student 1','Fictional Student 2')) OR (SELECT count(*) FROM public.student_subject_eligibility)<>2 OR (SELECT count(*) FROM public.practical_batches)<>1 OR (SELECT count(*) FROM public.student_batch_allocations)<>2 THEN RAISE EXCEPTION 'Practical isolation failed'; END IF;
BEGIN PERFORM public.manage_faculty_assignment(current_setting('demo.theory')::uuid,NULL,current_setting('demo.si')::uuid,'Unauthorized test'); RAISE EXCEPTION 'SI allocation unexpectedly allowed'; EXCEPTION WHEN insufficient_privilege THEN NULL; END;
END $$;
RESET ROLE;
SELECT set_config('request.jwt.claim.sub',(SELECT id::text FROM auth.users WHERE email='ec@ieobems.example'),true);
SET LOCAL ROLE authenticated;
DO $$ BEGIN
IF (SELECT count(*) FROM public.students)<>6 THEN RAISE EXCEPTION 'EC global access failed'; END IF;
BEGIN PERFORM public.manage_faculty_assignment(current_setting('demo.theory')::uuid,NULL,current_setting('demo.si')::uuid,'Unauthorized test'); RAISE EXCEPTION 'EC allocation unexpectedly allowed'; EXCEPTION WHEN insufficient_privilege THEN NULL; END;
END $$;
RESET ROLE;
SELECT set_config('request.jwt.claim.sub',(SELECT id::text FROM auth.users WHERE email='coe@ieobems.example'),true);
SET LOCAL ROLE authenticated;
DO $$ BEGIN
PERFORM public.manage_faculty_assignment(current_setting('demo.theory')::uuid,NULL,current_setting('demo.si')::uuid,'Theory test');
BEGIN PERFORM public.manage_faculty_assignment(current_setting('demo.theory')::uuid,NULL,current_setting('demo.inactive')::uuid,'Inactive test'); RAISE EXCEPTION 'Inactive allocation unexpectedly allowed'; EXCEPTION WHEN raise_exception THEN IF SQLERRM<>'Active departmental SI required' THEN RAISE; END IF; END;
END $$;
RESET ROLE;
SELECT set_config('request.jwt.claim.sub',current_setting('demo.si'),true);
SET LOCAL ROLE authenticated;
DO $$ BEGIN IF (SELECT count(*) FROM public.students)<>5 OR (SELECT count(*) FROM public.student_subject_eligibility)<>5 THEN RAISE EXCEPTION 'Combined theory and practical scope failed'; END IF; END $$;
RESET ROLE;
SELECT set_config('request.jwt.claim.sub',(SELECT id::text FROM auth.users WHERE email='acoe@ieobems.example'),true);
SET LOCAL ROLE authenticated;
SELECT public.manage_faculty_assignment(current_setting('demo.theory')::uuid,NULL,NULL,'Revoke theory test');
SELECT public.manage_faculty_assignment(current_setting('demo.practical')::uuid,current_setting('demo.batch')::uuid,NULL,'Revoke practical test');
RESET ROLE;
SELECT set_config('request.jwt.claim.sub',current_setting('demo.si'),true);
SET LOCAL ROLE authenticated;
DO $$ BEGIN IF EXISTS(SELECT 1 FROM public.students) OR EXISTS(SELECT 1 FROM public.course_offerings) THEN RAISE EXCEPTION 'Revocation failed'; END IF; END $$;
RESET ROLE;
DO $$ BEGIN IF (SELECT count(*) FROM public.subject_assignments WHERE ended_at IS NOT NULL)<>1 OR (SELECT count(*) FROM public.practical_batch_assignments WHERE ended_at IS NOT NULL)<>1 OR NOT EXISTS(SELECT 1 FROM public.audit_logs WHERE event_type='PRACTICAL_ASSIGNMENT_ENDED' AND before_state IS NOT NULL AND after_state IS NOT NULL) THEN RAISE EXCEPTION 'History or audit missing'; END IF; IF has_function_privilege('anon','public.manage_faculty_assignment(uuid,uuid,uuid,text)','EXECUTE') THEN RAISE EXCEPTION 'Anonymous execution allowed'; END IF; END $$;
ROLLBACK;
SELECT 'PASS: 004 functional security tests' AS result;

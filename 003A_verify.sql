-- Rollback-only synthetic tests. Run entire script after administrator review.
BEGIN;
SELECT set_config('request.jwt.claim.sub',(SELECT id::text FROM auth.users WHERE email='ec@ieobems.example'),true);
SET LOCAL ROLE authenticated;
DO $$
DECLARE e uuid; oldroll text; b uuid; c uuid; nb uuid;
BEGIN
 SELECT x.id,x.roll_number,x.cohort_id INTO STRICT e,oldroll,c FROM public.student_enrollments x JOIN public.students s ON s.id=x.student_id WHERE s.prn='DEMO-PRN-1';
 SELECT batch_id INTO STRICT b FROM public.student_batch_allocations WHERE enrollment_id=e;
 PERFORM public.correct_enrollment_roll(e,'TEST-ROLL','003A test');
 IF NOT EXISTS(SELECT 1 FROM public.student_enrollments WHERE id=e AND roll_number='TEST-ROLL') THEN RAISE EXCEPTION 'Roll correction failed'; END IF;
 PERFORM public.set_enrollment_status(e,'WITHDRAWN','003A test');
 IF NOT EXISTS(SELECT 1 FROM public.student_enrollments WHERE id=e AND status='WITHDRAWN') THEN RAISE EXCEPTION 'Withdrawal failed'; END IF;
 BEGIN
 PERFORM public.allocate_student_batch(e,b,'003A test');
 RAISE EXCEPTION 'Unexpected allocation success';
 EXCEPTION WHEN raise_exception THEN IF SQLERRM <> 'Active enrollment required' THEN RAISE; END IF;
 END;
 PERFORM public.set_enrollment_status(e,'ACTIVE','003A test');
 nb:=public.create_practical_batch(c,'TEST-003A','003A test');
 PERFORM public.allocate_student_batch(e,nb,'003A test');
 IF NOT EXISTS(SELECT 1 FROM public.student_batch_allocations WHERE enrollment_id=e AND batch_id=nb) THEN RAISE EXCEPTION 'Batch change failed'; END IF;
 PERFORM set_config('ieobems.test_enrollment',e::text,true);
END $$;
RESET ROLE;
DO $$ BEGIN
 IF (SELECT count(*) FROM public.audit_logs WHERE entity_id=current_setting('ieobems.test_enrollment')::uuid AND event_type IN ('STUDENT_STATE_student_enrollments','STUDENT_STATE_student_batch_allocations') AND before_state IS NOT NULL AND after_state IS NOT NULL)<>4 THEN RAISE EXCEPTION 'State audit count mismatch'; END IF;
 IF has_function_privilege('anon','public.set_enrollment_status(uuid,text,text)','EXECUTE') OR has_function_privilege('anon','public.correct_enrollment_roll(uuid,text,text)','EXECUTE') THEN RAISE EXCEPTION 'Anonymous execute allowed'; END IF;
END $$;
SELECT set_config('request.jwt.claim.sub',(SELECT id::text FROM auth.users WHERE email='si@ieobems.example'),true);
SET LOCAL ROLE authenticated;
DO $$ BEGIN
 BEGIN
 PERFORM public.set_enrollment_status(current_setting('ieobems.test_enrollment')::uuid,'WITHDRAWN','Denied test');
 RAISE EXCEPTION 'Unexpected SI success';
 EXCEPTION WHEN insufficient_privilege THEN NULL; END;
 BEGIN
 PERFORM public.correct_enrollment_roll(current_setting('ieobems.test_enrollment')::uuid,'DENIED','Denied test');
 RAISE EXCEPTION 'Unexpected SI success';
 EXCEPTION WHEN insufficient_privilege THEN NULL; END;
END $$;
RESET ROLE;
ROLLBACK;
SELECT 'PASS: 003A enrollment extension tests' AS result;

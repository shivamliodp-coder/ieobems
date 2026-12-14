-- Development only. Administrator review. Run entire script together.
-- All changes rolled back; expected failures checked by SQLSTATE/message.
BEGIN;
DO $$ DECLARE u text; BEGIN
 IF (SELECT count(*) FROM public.students) <> 6 OR (SELECT count(*) FROM public.students WHERE full_name LIKE 'Fictional Student %') <> 6 THEN RAISE EXCEPTION 'Expected fictional fixture only'; END IF;
 FOREACH u IN ARRAY ARRAY['ec','coe','acoe','principal','hod','si','inactive'] LOOP
 IF NOT EXISTS (SELECT 1 FROM auth.users WHERE email=u||'@ieobems.example') THEN RAISE EXCEPTION 'Missing fixture account: %',u; END IF;
 PERFORM set_config('ieobems.test_'||u,(SELECT id::text FROM auth.users WHERE email=u||'@ieobems.example'),true);
 END LOOP;
 PERFORM set_config('ieobems.audit_before',(SELECT count(*)::text FROM public.audit_logs),true);
END $$;
SELECT set_config('request.jwt.claim.sub',current_setting('ieobems.test_ec'),true);
SET LOCAL ROLE authenticated;
DO $$ DECLARE sid uuid; eid uuid; cid uuid; other_c uuid; other_b uuid; other_o uuid; own_o uuid; temp_id uuid; BEGIN
 SELECT id INTO STRICT sid FROM public.students WHERE prn='DEMO-PRN-1';
 SELECT id,cohort_id INTO STRICT eid,cid FROM public.student_enrollments WHERE student_id=sid;
 SELECT id INTO STRICT other_c FROM public.cohorts WHERE class_label='DEMO-NEW';
 SELECT id INTO STRICT other_b FROM public.practical_batches WHERE cohort_id=other_c;
 SELECT id INTO STRICT other_o FROM public.course_offerings WHERE cohort_id=other_c;
 SELECT id INTO STRICT own_o FROM public.course_offerings WHERE cohort_id=cid;
 BEGIN
 PERFORM public.save_student(NULL,'Duplicate fixture','DEMO-PRN-1','Test duplicate');
 RAISE EXCEPTION 'FAIL: duplicate PRN accepted';
 EXCEPTION WHEN unique_violation THEN NULL; END;
 BEGIN
 PERFORM public.enroll_student(sid,other_c,'99','REGULAR','Test conflict');
 RAISE EXCEPTION 'FAIL: conflicting enrollment accepted';
 EXCEPTION WHEN raise_exception THEN IF SQLERRM <> 'Conflicting active enrollment' THEN RAISE; END IF; END;
 BEGIN
 PERFORM public.allocate_student_batch(eid,other_b,'Test cross-cohort');
 RAISE EXCEPTION 'FAIL: cross-cohort batch accepted';
 EXCEPTION WHEN foreign_key_violation THEN NULL; END;
 BEGIN
 PERFORM public.set_student_eligibility(eid,other_o,'ELIGIBLE','Test cross-cohort');
 RAISE EXCEPTION 'FAIL: cross-cohort eligibility accepted';
 EXCEPTION WHEN raise_exception THEN IF SQLERRM <> 'Active sessional offering in same cohort required' THEN RAISE; END IF; END;
 PERFORM public.set_student_eligibility(eid,own_o,'NOT_ELIGIBLE','Test explicit decision');
 IF public.assign_default_eligibility(eid,'Test default') <> 0 OR NOT EXISTS (SELECT 1 FROM public.student_subject_eligibility WHERE enrollment_id=eid AND offering_id=own_o AND status='NOT_ELIGIBLE') THEN RAISE EXCEPTION 'FAIL: default overwrote decision'; END IF;
 temp_id:=public.save_student(NULL,'Temporary fictional test','   ','Test blank PRN');
 IF NOT EXISTS (SELECT 1 FROM public.students WHERE id=temp_id AND prn IS NULL) THEN RAISE EXCEPTION 'FAIL: blank PRN normalization'; END IF;
 BEGIN
 UPDATE public.students SET full_name='Direct write test' WHERE id=sid;
 RAISE EXCEPTION 'FAIL: direct write accepted';
 EXCEPTION WHEN insufficient_privilege THEN NULL; END;
END $$;
DO $$ DECLARE u text; expected int; BEGIN
 FOREACH u IN ARRAY ARRAY['coe','acoe','principal','hod','si','inactive'] LOOP
 PERFORM set_config('request.jwt.claim.sub',current_setting('ieobems.test_'||u),true);
 expected:=CASE WHEN u IN ('coe','acoe','principal') THEN 7 ELSE 0 END;
 IF (SELECT count(*) FROM public.students) <> expected THEN RAISE EXCEPTION 'FAIL: read scope for %',u; END IF;
 IF u IN ('coe','acoe') THEN
 PERFORM public.save_student((SELECT id FROM public.students WHERE prn='DEMO-PRN-1'),'Fictional Student 1','DEMO-PRN-1','Test authorized update');
 ELSE
 BEGIN
 PERFORM public.save_student(NULL,'Unauthorized fictional test',NULL,'Test denied role');
 RAISE EXCEPTION 'FAIL: unauthorized registration for %',u;
 EXCEPTION WHEN insufficient_privilege THEN NULL; END;
 END IF;
 END LOOP;
END $$;
RESET ROLE;
DO $$ DECLARE t text; BEGIN
 FOREACH t IN ARRAY ARRAY['students','student_enrollments','practical_batches','student_batch_allocations','student_subject_eligibility'] LOOP
 IF has_table_privilege('anon','public.'||t,'SELECT,INSERT,UPDATE,DELETE') OR has_table_privilege('authenticated','public.'||t,'INSERT,UPDATE,DELETE') THEN RAISE EXCEPTION 'FAIL: table privileges %',t; END IF;
 END LOOP;
 IF (SELECT count(*) FROM public.audit_logs) <> current_setting('ieobems.audit_before')::bigint+5 THEN RAISE EXCEPTION 'FAIL: unexpected audit count'; END IF;
END $$;
ROLLBACK;
SELECT 'PASS: 003 functional and security tests' AS result;

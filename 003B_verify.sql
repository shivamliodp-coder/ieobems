-- Rollback-only test. Administrator review. Run as SQL Editor administrator.
BEGIN;
-- Temporary fictional semester 3 cohort and AEC subject in semester 1.
DO $$ DECLARE c public.cohorts%ROWTYPE; sem3 uuid; newco uuid; sid uuid; oid uuid; BEGIN
 SELECT * INTO STRICT c FROM public.cohorts WHERE class_label='DEMO-NEW';
 SELECT id INTO STRICT sem3 FROM public.semesters WHERE curriculum_id=c.curriculum_id AND number=3;
 INSERT INTO public.cohorts(academic_year_id,curriculum_id,semester_id,class_label,admission_cohort) VALUES(c.academic_year_id,c.curriculum_id,sem3,'DEMO-003B',2026) RETURNING id INTO newco;
 INSERT INTO public.subjects(curriculum_id,semester_id,department_id,code,title,component,credits,weekly_hours,classification,course_category,sessional_applicable,max_marks,duration_minutes,active) SELECT c.curriculum_id,c.semester_id,id,'DEMO003BT','Fictional AEC','THEORY',1,1,'OTHER','AEC',true,10,60,true FROM public.departments WHERE code='DEMO-A' RETURNING id INTO sid;
 INSERT INTO public.course_offerings(cohort_id,subject_id,curriculum_id,semester_id) VALUES(c.id,sid,c.curriculum_id,c.semester_id) RETURNING id INTO oid;
 PERFORM set_config('ieobems.test_cohort',newco::text,true);
 PERFORM set_config('ieobems.test_subject',sid::text,true);
 PERFORM set_config('ieobems.test_offering',oid::text,true);
END $$;
SELECT set_config('request.jwt.claim.sub',(SELECT id::text FROM auth.users WHERE email='coe@ieobems.example'),true);
SET LOCAL ROLE authenticated;
DO $$ DECLARE e uuid; d uuid; r uuid; s uuid; o uuid:=current_setting('ieobems.test_offering')::uuid; c uuid:=current_setting('ieobems.test_cohort')::uuid; bad uuid; BEGIN
 SELECT id INTO STRICT e FROM public.student_enrollments WHERE admission_type='DSY';
 IF public.assign_default_eligibility(e,'003B test')<>0 THEN RAISE EXCEPTION 'FAIL: unconfigured AEC default'; END IF;
 PERFORM public.configure_compulsory_subject(current_setting('ieobems.test_subject')::uuid,true,'003B test');
 IF public.assign_default_eligibility(e,'003B test')<>1 THEN RAISE EXCEPTION 'FAIL: configured AEC default'; END IF;
 PERFORM public.set_student_eligibility(e,o,'NOT_ELIGIBLE','003B test');
 PERFORM public.assign_default_eligibility(e,'003B test');
 IF NOT EXISTS(SELECT 1 FROM public.student_subject_eligibility WHERE enrollment_id=e AND offering_id=o AND status='NOT_ELIGIBLE') THEN RAISE EXCEPTION 'FAIL: overwritten decision'; END IF;
 s:=public.save_student(NULL,'Fictional 003B DSY',NULL,'003B test');
 d:=public.enroll_student(s,c,'99','DSY','003B test');
 s:=public.save_student(NULL,'Fictional 003B regular',NULL,'003B test');
 r:=public.enroll_student(s,c,'98','REGULAR','003B test');
 PERFORM public.set_dsy_additional_eligibility(d,o,'ELIGIBLE','003B test');
 IF NOT EXISTS(SELECT 1 FROM public.dsy_additional_eligibility WHERE enrollment_id=d AND offering_id=o AND status='ELIGIBLE') THEN RAISE EXCEPTION 'FAIL: DSY assignment'; END IF;
 BEGIN PERFORM public.set_dsy_additional_eligibility(r,o,'ELIGIBLE','003B test'); RAISE EXCEPTION 'FAIL: regular allowed'; EXCEPTION WHEN raise_exception THEN IF SQLERRM<>'Active DSY enrollment required' THEN RAISE; END IF; END;
 SELECT x.id INTO STRICT bad FROM public.course_offerings x JOIN public.cohorts h ON h.id=x.cohort_id WHERE h.class_label='DEMO-OLD';
 BEGIN PERFORM public.set_dsy_additional_eligibility(d,bad,'ELIGIBLE','003B test'); RAISE EXCEPTION 'FAIL: cross curriculum allowed'; EXCEPTION WHEN raise_exception THEN IF SQLERRM<>'Earlier-semester active theory offering in same curriculum and year required' THEN RAISE; END IF; END;
 PERFORM public.set_enrollment_status(d,'WITHDRAWN','003B test');
 BEGIN PERFORM public.set_dsy_additional_eligibility(d,o,'ELIGIBLE','003B test'); RAISE EXCEPTION 'FAIL: withdrawn allowed'; EXCEPTION WHEN raise_exception THEN IF SQLERRM<>'Active DSY enrollment required' THEN RAISE; END IF; END;
 PERFORM set_config('ieobems.test_dsy',d::text,true);
END $$;
RESET ROLE;
SELECT set_config('request.jwt.claim.sub',(SELECT id::text FROM auth.users WHERE email='si@ieobems.example'),true);
SET LOCAL ROLE authenticated;
DO $$ BEGIN
 BEGIN PERFORM public.set_dsy_additional_eligibility(current_setting('ieobems.test_dsy')::uuid,current_setting('ieobems.test_offering')::uuid,'ELIGIBLE','003B test'); RAISE EXCEPTION 'FAIL: SI allowed'; EXCEPTION WHEN insufficient_privilege THEN NULL; END;
END $$;
RESET ROLE;
DO $$ BEGIN
 IF has_table_privilege('anon','public.dsy_additional_eligibility','SELECT,INSERT,UPDATE,DELETE') OR has_table_privilege('authenticated','public.dsy_additional_eligibility','INSERT,UPDATE,DELETE') OR has_function_privilege('anon','public.set_dsy_additional_eligibility(uuid,uuid,text,text)','EXECUTE') OR has_function_privilege('anon','public.configure_compulsory_subject(uuid,boolean,text)','EXECUTE') THEN RAISE EXCEPTION 'FAIL: privileges'; END IF;
 IF NOT EXISTS(SELECT 1 FROM public.audit_logs WHERE event_type='COMPULSORY_CONFIGURED' AND entity_id=current_setting('ieobems.test_subject')::uuid AND before_state IS NOT NULL AND after_state IS NOT NULL) THEN RAISE EXCEPTION 'FAIL: configuration audit'; END IF;
 IF NOT EXISTS(SELECT 1 FROM public.audit_logs WHERE event_type='DSY_ELIGIBILITY_CHANGED' AND entity_id=current_setting('ieobems.test_dsy')::uuid AND after_state IS NOT NULL) THEN RAISE EXCEPTION 'FAIL: DSY audit'; END IF;
END $$;
ROLLBACK;
SELECT 'PASS: 003B eligibility extension tests' AS result;

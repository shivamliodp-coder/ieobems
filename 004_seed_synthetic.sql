-- Development only. Administrator review. Run once after 004A.
BEGIN;
DO $$ BEGIN
IF (SELECT count(*) FROM public.students)<>6 OR (SELECT count(*) FROM public.subjects)<>190 OR EXISTS(SELECT 1 FROM public.subject_assignments) OR EXISTS(SELECT 1 FROM public.practical_batch_assignments) THEN RAISE EXCEPTION 'Unexpected baseline'; END IF;
END $$;
INSERT INTO public.subjects(curriculum_id,semester_id,department_id,code,title,component,credits,weekly_hours,classification,sessional_applicable,max_marks,duration_minutes,active)
SELECT c.curriculum_id,c.semester_id,d.id,'DEMO104P','Fictional practical','PRACTICAL',2,4,'UNIVERSITY',true,40,240,true FROM public.cohorts c CROSS JOIN public.departments d WHERE c.class_label='DEMO-OLD' AND d.code='DEMO-A';
INSERT INTO public.course_offerings(cohort_id,subject_id,curriculum_id,semester_id)
SELECT c.id,s.id,c.curriculum_id,c.semester_id FROM public.cohorts c JOIN public.subjects s ON s.curriculum_id=c.curriculum_id AND s.semester_id=c.semester_id WHERE c.class_label='DEMO-OLD' AND s.code='DEMO104P';
-- Capture fixture IDs before switching to restricted role.
SELECT set_config('demo.cohort',(SELECT id::text FROM public.cohorts WHERE class_label='DEMO-OLD'),true),set_config('demo.practical',(SELECT o.id::text FROM public.course_offerings o JOIN public.subjects s ON s.id=o.subject_id WHERE s.code='DEMO104P'),true),set_config('demo.si',(SELECT id::text FROM auth.users WHERE email='si@ieobems.example'),true);
SELECT set_config('request.jwt.claim.sub',(SELECT id::text FROM auth.users WHERE email='ec@ieobems.example'),true);
SET LOCAL ROLE authenticated;
DO $$ DECLARE b uuid; e record; BEGIN
b:=public.create_practical_batch(current_setting('demo.cohort')::uuid,'B','004 fictional fixture');
FOR e IN SELECT en.id,s.full_name FROM public.student_enrollments en JOIN public.students s ON s.id=en.student_id WHERE en.cohort_id=current_setting('demo.cohort')::uuid LOOP
PERFORM public.set_student_eligibility(e.id,current_setting('demo.practical')::uuid,'ELIGIBLE','004 fictional fixture');
IF e.full_name='Fictional Student 3' THEN PERFORM public.allocate_student_batch(e.id,b,'004 fictional fixture'); END IF;
END LOOP;
END $$;
RESET ROLE;
SELECT set_config('request.jwt.claim.sub',(SELECT id::text FROM auth.users WHERE email='hod@ieobems.example'),true);
SET LOCAL ROLE authenticated;
SELECT public.manage_faculty_assignment(current_setting('demo.practical')::uuid,(SELECT id FROM public.practical_batches WHERE cohort_id=current_setting('demo.cohort')::uuid AND code='A'),current_setting('demo.si')::uuid,'004 fictional batch A');
RESET ROLE;
DO $$ BEGIN IF (SELECT count(*) FROM public.subjects)<>191 OR (SELECT count(*) FROM public.practical_batches)<>3 OR (SELECT count(*) FROM public.student_subject_eligibility)<>9 OR (SELECT count(*) FROM public.practical_batch_assignments)<>1 THEN RAISE EXCEPTION 'Fixture mismatch'; END IF; END $$;
COMMIT;
SELECT 'PASS: 004 synthetic seed' AS result;

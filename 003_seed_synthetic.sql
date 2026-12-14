-- Development only; administrator review. Run once. All records fictional.
BEGIN;
DO $$ BEGIN
 IF EXISTS (SELECT 1 FROM public.students) THEN RAISE EXCEPTION 'Expected empty student master'; END IF;
 IF (SELECT count(*) FROM public.cohorts c JOIN public.curricula cu ON cu.id=c.curriculum_id JOIN public.programmes p ON p.id=cu.programme_id WHERE p.code='DEMO-BPHARM' AND cu.version='DEMO' AND c.class_label IN ('DEMO-OLD','DEMO-NEW')) <> 2 THEN RAISE EXCEPTION 'Demo cohorts missing'; END IF;
END $$;
-- Enable only fictional subjects, never institutional catalog subjects.
UPDATE public.subjects s SET active=true FROM public.curricula c, public.programmes p WHERE s.curriculum_id=c.id AND c.programme_id=p.id AND p.code='DEMO-BPHARM' AND c.version='DEMO' AND s.code='DEMO101T';
SELECT set_config('request.jwt.claim.sub',(SELECT id::text FROM auth.users WHERE email='ec@ieobems.example'),true);
SET LOCAL ROLE authenticated;
DO $$
DECLARE old_c uuid; new_c uuid; old_b uuid; new_b uuid; sid uuid; eid uuid; i int;
BEGIN
 SELECT c.id INTO STRICT old_c FROM public.cohorts c JOIN public.curricula cu ON cu.id=c.curriculum_id JOIN public.programmes p ON p.id=cu.programme_id WHERE p.code='DEMO-BPHARM' AND cu.version='DEMO' AND c.class_label='DEMO-OLD';
 SELECT c.id INTO STRICT new_c FROM public.cohorts c JOIN public.curricula cu ON cu.id=c.curriculum_id JOIN public.programmes p ON p.id=cu.programme_id WHERE p.code='DEMO-BPHARM' AND cu.version='DEMO' AND c.class_label='DEMO-NEW';
 old_b:=public.create_practical_batch(old_c,'A','Synthetic fixture');
 new_b:=public.create_practical_batch(new_c,'A','Synthetic fixture');
 FOR i IN 1..6 LOOP
 sid:=public.save_student(NULL,'Fictional Student '||i,CASE WHEN i IN (3,6) THEN NULL ELSE 'DEMO-PRN-'||i END,'Synthetic fixture');
 eid:=public.enroll_student(sid,CASE WHEN i<=3 THEN old_c ELSE new_c END,CASE WHEN i IN (1,2) THEN '1' ELSE i::text END,CASE WHEN i=6 THEN 'DSY' ELSE 'REGULAR' END,'Synthetic fixture');
 PERFORM public.allocate_student_batch(eid,CASE WHEN i<=3 THEN old_b ELSE new_b END,'Synthetic fixture');
 IF public.assign_default_eligibility(eid,'Synthetic fixture') <> 1 THEN RAISE EXCEPTION 'Expected one default offering'; END IF;
 END LOOP;
END $$;
RESET ROLE;
DO $$ BEGIN
 IF (SELECT count(*) FROM public.students)<>6 OR (SELECT count(*) FROM public.student_enrollments)<>6 OR (SELECT count(*) FROM public.practical_batches)<>2 OR (SELECT count(*) FROM public.student_batch_allocations)<>6 OR (SELECT count(*) FROM public.student_subject_eligibility)<>6 THEN RAISE EXCEPTION 'Unexpected fixture counts'; END IF;
END $$;
COMMIT;
SELECT 'PASS: 003 synthetic seed' AS result;

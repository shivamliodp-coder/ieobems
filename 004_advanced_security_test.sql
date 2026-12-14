-- Development only. Administrator review. Execute entire file together.
BEGIN;
SELECT set_config('demo.si',(SELECT id::text FROM auth.users WHERE email='si@ieobems.example'),true),set_config('demo.hod',(SELECT id::text FROM auth.users WHERE email='hod@ieobems.example'),true),set_config('demo.coe',(SELECT id::text FROM auth.users WHERE email='coe@ieobems.example'),true),set_config('demo.practical',(SELECT offering_id::text FROM public.practical_batch_assignments WHERE ended_at IS NULL),true),set_config('demo.batch',(SELECT batch_id::text FROM public.practical_batch_assignments WHERE ended_at IS NULL),true);
-- Temporarily remove HoD departmental authority.
UPDATE public.department_memberships SET ended_at=clock_timestamp() WHERE user_id=current_setting('demo.hod')::uuid AND ended_at IS NULL;
INSERT INTO public.department_memberships(user_id,department_id) SELECT current_setting('demo.hod')::uuid,id FROM public.departments WHERE code='DEMO-B';
SELECT set_config('request.jwt.claim.sub',current_setting('demo.hod'),true);
SET LOCAL ROLE authenticated;
DO $$ BEGIN
IF EXISTS(SELECT 1 FROM public.students) THEN RAISE EXCEPTION 'Cross-department roster visible'; END IF;
BEGIN PERFORM public.manage_faculty_assignment(current_setting('demo.practical')::uuid,current_setting('demo.batch')::uuid,current_setting('demo.si')::uuid,'Cross-department test'); RAISE EXCEPTION 'Cross-department allocation allowed'; EXCEPTION WHEN insufficient_privilege THEN NULL; END;
END $$;
RESET ROLE;
-- Temporarily make HoD an eligible replacement SI in DEMO-A.
INSERT INTO public.department_memberships(user_id,department_id) SELECT current_setting('demo.hod')::uuid,id FROM public.departments WHERE code='DEMO-A';
INSERT INTO public.user_roles(user_id,role_code) VALUES(current_setting('demo.hod')::uuid,'SI');
SELECT set_config('request.jwt.claim.sub',current_setting('demo.coe'),true);
SET LOCAL ROLE authenticated;
SELECT public.manage_faculty_assignment(current_setting('demo.practical')::uuid,current_setting('demo.batch')::uuid,current_setting('demo.hod')::uuid,'Reassignment test');
RESET ROLE;
SELECT set_config('request.jwt.claim.sub',current_setting('demo.si'),true);
SET LOCAL ROLE authenticated;
DO $$ BEGIN IF EXISTS(SELECT 1 FROM public.students) THEN RAISE EXCEPTION 'Former instructor retains access'; END IF; END $$;
RESET ROLE;
SELECT set_config('request.jwt.claim.sub',current_setting('demo.hod'),true);
SET LOCAL ROLE authenticated;
DO $$ BEGIN IF (SELECT count(*) FROM public.students)<>6 THEN RAISE EXCEPTION 'Combined HoD/SI scope mismatch'; END IF; END $$;
RESET ROLE;
UPDATE public.user_roles SET revoked_at=clock_timestamp() WHERE user_id=current_setting('demo.hod')::uuid AND role_code='HOD' AND revoked_at IS NULL;
SET LOCAL ROLE authenticated;
DO $$ BEGIN IF (SELECT count(*) FROM public.students)<>2 THEN RAISE EXCEPTION 'Replacement SI batch isolation failed'; END IF; END $$;
RESET ROLE;
UPDATE public.profiles SET active=false WHERE id=current_setting('demo.hod')::uuid;
SET LOCAL ROLE authenticated;
DO $$ BEGIN IF EXISTS(SELECT 1 FROM public.students) OR EXISTS(SELECT 1 FROM public.course_offerings) THEN RAISE EXCEPTION 'Inactive faculty retains access'; END IF; END $$;
RESET ROLE;
UPDATE public.profiles SET active=true WHERE id=current_setting('demo.hod')::uuid;
UPDATE public.user_roles SET revoked_at=clock_timestamp() WHERE user_id=current_setting('demo.hod')::uuid AND role_code='SI' AND revoked_at IS NULL;
SET LOCAL ROLE authenticated;
DO $$ BEGIN IF EXISTS(SELECT 1 FROM public.students) THEN RAISE EXCEPTION 'Revoked SI retains access'; END IF; END $$;
RESET ROLE;
DO $$ BEGIN IF (SELECT count(*) FROM public.practical_batch_assignments WHERE ended_at IS NOT NULL)<>1 OR NOT EXISTS(SELECT 1 FROM public.audit_logs WHERE event_type='PRACTICAL_ASSIGNMENT_ENDED' AND before_state IS NOT NULL AND after_state IS NOT NULL) THEN RAISE EXCEPTION 'Reassignment history missing'; END IF; END $$;
ROLLBACK;
SELECT 'PASS: 004 advanced security tests' AS result;

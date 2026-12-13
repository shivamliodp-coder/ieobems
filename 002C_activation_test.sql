-- Migration 002C: rollback-only activation test (development database).
BEGIN;
UPDATE public.programmes SET active = true WHERE code = 'BPHARM';
UPDATE public.curricula SET active = true
WHERE version = 'CATALOG-V1' AND programme_id IN (
 SELECT id FROM public.programmes WHERE code = 'BPHARM');
SELECT set_config('request.jwt.claim.sub',
 (SELECT id::text FROM auth.users WHERE email = 'coe@ieobems.example'), true);
SET LOCAL ROLE authenticated;
DO $$
DECLARE r record; tested integer := 0;
BEGIN
 FOR r IN SELECT s.id, s.code FROM public.subjects s
 JOIN public.curricula c ON c.id = s.curriculum_id
 JOIN public.programmes p ON p.id = c.programme_id
 WHERE p.code = 'BPHARM' AND c.code = 'NEW'
 AND c.version = 'CATALOG-V1'
 AND s.course_category IN ('AEC','SEC','VAC') AND s.sessional_applicable
 LOOP
  PERFORM public.activate_subject(r.id, '002C synthetic activation test');
  IF NOT EXISTS (SELECT 1 FROM public.subjects WHERE id = r.id AND active) THEN
   RAISE EXCEPTION 'Activation failed: %', r.code;
  END IF;
  tested := tested + 1;
 END LOOP;
 IF tested <> 32 THEN
  RAISE EXCEPTION 'Expected 32 special courses, tested %', tested;
 END IF;
END $$;
RESET ROLE;
SELECT set_config('ieobems.test_subject_id',
 (SELECT s.id::text FROM public.subjects s
 JOIN public.curricula c ON c.id = s.curriculum_id
 JOIN public.programmes p ON p.id = c.programme_id
 WHERE p.code = 'BPHARM' AND c.version = 'CATALOG-V1'
 AND NOT s.active AND s.sessional_applicable ORDER BY s.code LIMIT 1), true);
SELECT set_config('request.jwt.claim.sub',
 (SELECT id::text FROM auth.users WHERE email = 'si@ieobems.example'), true);
SET LOCAL ROLE authenticated;
DO $$
DECLARE target_id uuid;
BEGIN
 target_id := current_setting('ieobems.test_subject_id')::uuid;
 IF target_id IS NULL THEN RAISE EXCEPTION 'Test subject missing'; END IF;
 BEGIN
  PERFORM public.activate_subject(target_id, 'Unauthorized activation test');
  RAISE EXCEPTION 'SI activation incorrectly allowed';
 EXCEPTION WHEN insufficient_privilege THEN NULL;
 END;
END $$;
RESET ROLE;
DO $$
BEGIN
 IF has_function_privilege('anon', 'public.activate_subject(uuid,text)', 'EXECUTE') THEN
  RAISE EXCEPTION 'Anonymous execution allowed';
 END IF;
END $$;
ROLLBACK;
SELECT 'PASS: 002C activation tests' AS result;

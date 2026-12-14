-- Development only. Run entire script. All test changes rolled back.
BEGIN;
SELECT set_config('request.jwt.claim.sub',(SELECT id::text FROM auth.users WHERE email='ec@ieobems.example'),true);
SET LOCAL ROLE authenticated;
DO $$
DECLARE c uuid; r jsonb; payload jsonb:='[{"full_name":"Import Fiction A","prn":"DEMO-IMPORT-001","roll_number":"1","admission_type":"REGULAR","batch_code":"A"},{"full_name":"Import Fiction B","roll_number":"1","admission_type":"DSY"}]';
BEGIN
 SELECT id INTO STRICT c FROM public.cohorts WHERE class_label='DEMO-OLD';
 r:=public.bulk_import_students(c,payload,'Synthetic preview',true);
 IF (r->>'rows')::int<>2 OR (r->>'default_eligibility')::int<>2 OR (SELECT count(*) FROM public.students)<>6 THEN RAISE EXCEPTION 'FAIL preview'; END IF;
 BEGIN
 PERFORM public.bulk_import_students(c,payload||jsonb_build_array(jsonb_build_object('full_name','Invalid batch','roll_number','3','admission_type','REGULAR','batch_code','NONEXISTENT')),'Synthetic invalid batch',false);
 RAISE EXCEPTION 'FAIL invalid batch accepted';
 EXCEPTION WHEN no_data_found THEN NULL; END;
 IF (SELECT count(*) FROM public.students)<>6 THEN RAISE EXCEPTION 'FAIL atomicity'; END IF;
 r:=public.bulk_import_students(c,payload,'Synthetic import',false);
 IF (r->>'rows')::int<>2 OR (SELECT count(*) FROM public.students)<>8 OR (SELECT count(*) FROM public.student_enrollments)<>8 OR (SELECT count(*) FROM public.student_batch_allocations)<>7 OR (SELECT count(*) FROM public.student_subject_eligibility)<>8 THEN RAISE EXCEPTION 'FAIL import counts'; END IF;
 BEGIN
 PERFORM public.bulk_import_students(c,payload,'Synthetic duplicate',false);
 RAISE EXCEPTION 'FAIL duplicate accepted';
 EXCEPTION WHEN unique_violation THEN NULL; END;
END $$;
RESET ROLE;
SELECT set_config('request.jwt.claim.sub',(SELECT id::text FROM auth.users WHERE email='si@ieobems.example'),true);
SET LOCAL ROLE authenticated;
DO $$ BEGIN
 BEGIN
 PERFORM public.bulk_import_students(NULL,'[]','Unauthorized test',true);
 RAISE EXCEPTION 'FAIL SI allowed';
 EXCEPTION WHEN insufficient_privilege THEN NULL; END;
END $$;
RESET ROLE;
DO $$ BEGIN
 IF has_function_privilege('anon','public.bulk_import_students(uuid,jsonb,text,boolean)','EXECUTE') THEN RAISE EXCEPTION 'FAIL anonymous privilege'; END IF;
 IF NOT EXISTS(SELECT 1 FROM public.audit_logs WHERE event_type='STUDENT_BULK_IMPORTED' AND reason='Synthetic import') THEN RAISE EXCEPTION 'FAIL audit'; END IF;
END $$;
ROLLBACK;
SELECT 'PASS: 003C bulk import tests' AS result;

-- Development only. Administrator review. Apply after corrected 003B.
BEGIN;
CREATE FUNCTION public.bulk_import_students(p_cohort uuid,p_rows jsonb,p_reason text,p_preview boolean DEFAULT true) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE r jsonb; n int:=0; sid uuid; eid uuid; bid uuid; nm text; pr text; roll text; adm text; batch text; existing_id text; total_defaults int:=0; result jsonb;
BEGIN
 PERFORM public.require_student_operator(p_reason);
 IF p_preview IS NULL THEN RAISE EXCEPTION 'Preview flag required'; END IF;
 IF jsonb_typeof(p_rows) IS DISTINCT FROM 'array' THEN RAISE EXCEPTION 'Rows must be an array'; END IF;
 IF jsonb_array_length(p_rows) NOT BETWEEN 1 AND 500 THEN RAISE EXCEPTION 'Import requires 1 to 500 rows'; END IF;
 -- Preview runs the identical operations in a subtransaction and deliberately rolls them back.
 BEGIN
 FOR r IN SELECT value FROM jsonb_array_elements(p_rows) LOOP
 n:=n+1;
 BEGIN
 IF jsonb_typeof(r) IS DISTINCT FROM 'object' THEN RAISE EXCEPTION 'Row must be an object'; END IF;
 IF EXISTS(SELECT 1 FROM jsonb_object_keys(r) AS k(key) WHERE key NOT IN ('student_id','full_name','prn','roll_number','admission_type','batch_code')) THEN RAISE EXCEPTION 'Unknown field'; END IF;
 IF EXISTS(SELECT 1 FROM jsonb_each(r) AS x(key,value) WHERE jsonb_typeof(value) NOT IN ('string','null')) THEN RAISE EXCEPTION 'All fields must be text or null'; END IF;
 nm:=nullif(btrim(r->>'full_name'),''); pr:=nullif(btrim(r->>'prn'),''); roll:=nullif(btrim(r->>'roll_number'),''); adm:=upper(btrim(r->>'admission_type')); batch:=nullif(upper(btrim(r->>'batch_code')),''); existing_id:=nullif(btrim(r->>'student_id'),'');
 IF nm IS NULL OR roll IS NULL OR adm IS NULL OR adm NOT IN ('REGULAR','DSY') THEN RAISE EXCEPTION 'Name, roll and valid admission type required'; END IF;
 IF existing_id IS NULL THEN
 sid:=public.save_student(NULL,nm,pr,p_reason);
 ELSE
 sid:=existing_id::uuid;
 PERFORM 1 FROM public.students WHERE id=sid AND full_name=nm AND prn IS NOT DISTINCT FROM pr FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Existing identity does not match name and PRN'; END IF;
 END IF;
 eid:=public.enroll_student(sid,p_cohort,roll,adm,p_reason);
 IF batch IS NOT NULL THEN
 SELECT id INTO STRICT bid FROM public.practical_batches WHERE cohort_id=p_cohort AND code=batch;
 PERFORM public.allocate_student_batch(eid,bid,p_reason);
 END IF;
 total_defaults:=total_defaults+public.assign_default_eligibility(eid,p_reason);
 EXCEPTION WHEN OTHERS THEN RAISE EXCEPTION 'Import row %: %',n,SQLERRM USING ERRCODE=SQLSTATE;
 END;
 END LOOP;
 result:=jsonb_build_object('rows',n,'default_eligibility',total_defaults,'preview',p_preview);
 IF p_preview THEN RAISE SQLSTATE 'PZ003' USING MESSAGE='Preview rollback'; END IF;
 INSERT INTO public.audit_logs(actor_id,event_type,entity_id,reason,after_state) VALUES(auth.uid(),'STUDENT_BULK_IMPORTED',p_cohort,p_reason,result);
 EXCEPTION WHEN SQLSTATE 'PZ003' THEN
 IF NOT p_preview OR result IS NULL THEN RAISE; END IF;
 END;
 RETURN result;
END $$;
REVOKE ALL ON FUNCTION public.bulk_import_students(uuid,jsonb,text,boolean) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.bulk_import_students(uuid,jsonb,text,boolean) TO authenticated;
COMMIT;

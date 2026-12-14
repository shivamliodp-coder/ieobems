-- Development only; administrator review. Run once after 003 operations.
BEGIN;
ALTER TABLE public.audit_logs ADD COLUMN before_state jsonb, ADD COLUMN after_state jsonb;
CREATE FUNCTION public.capture_student_change() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE b jsonb; a jsonb; eid uuid;
BEGIN
 b:=to_jsonb(OLD); a:=to_jsonb(NEW);
 IF b IS NOT DISTINCT FROM a THEN RETURN NEW; END IF;
 eid:=coalesce((a->>'id')::uuid,(a->>'enrollment_id')::uuid);
 INSERT INTO public.audit_logs(actor_id,event_type,entity_id,reason,before_state,after_state)
 VALUES(auth.uid(),'STUDENT_STATE_'||TG_TABLE_NAME,eid,'State change; see associated operation audit',b,a);
 RETURN NEW;
END $$;
REVOKE ALL ON FUNCTION public.capture_student_change() FROM PUBLIC,anon,authenticated;
CREATE TRIGGER enrollment_state_audit AFTER UPDATE ON public.student_enrollments FOR EACH ROW EXECUTE FUNCTION public.capture_student_change();
CREATE TRIGGER batch_state_audit AFTER UPDATE ON public.student_batch_allocations FOR EACH ROW EXECUTE FUNCTION public.capture_student_change();
CREATE TRIGGER student_state_audit AFTER UPDATE ON public.students FOR EACH ROW EXECUTE FUNCTION public.capture_student_change();
CREATE FUNCTION public.correct_enrollment_roll(p_enrollment uuid,p_roll text,p_reason text) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
BEGIN
 PERFORM public.require_student_operator(p_reason);
 UPDATE public.student_enrollments SET roll_number=btrim(p_roll) WHERE id=p_enrollment AND status='ACTIVE';
 IF NOT FOUND THEN RAISE EXCEPTION 'Active enrollment required'; END IF;
 INSERT INTO public.audit_logs(actor_id,event_type,entity_id,reason) VALUES(auth.uid(),'ENROLLMENT_ROLL_CORRECTED',p_enrollment,p_reason);
END $$;
CREATE FUNCTION public.set_enrollment_status(p_enrollment uuid,p_status text,p_reason text) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE sid uuid; e public.student_enrollments%ROWTYPE; yr uuid; sem int;
BEGIN
 PERFORM public.require_student_operator(p_reason);
 IF p_status IS NULL OR p_status NOT IN ('ACTIVE','WITHDRAWN') THEN RAISE EXCEPTION 'Invalid enrollment status'; END IF;
 SELECT student_id INTO STRICT sid FROM public.student_enrollments WHERE id=p_enrollment;
 PERFORM 1 FROM public.students WHERE id=sid FOR UPDATE;
 SELECT * INTO STRICT e FROM public.student_enrollments WHERE id=p_enrollment FOR UPDATE;
 IF e.status=p_status THEN RAISE EXCEPTION 'Enrollment already in requested status'; END IF;
 IF p_status='ACTIVE' THEN
 SELECT c.academic_year_id,s.number INTO yr,sem FROM public.cohorts c JOIN public.semesters s ON s.id=c.semester_id JOIN public.curricula cu ON cu.id=c.curriculum_id JOIN public.programmes p ON p.id=cu.programme_id WHERE c.id=e.cohort_id AND cu.active AND p.active;
 IF NOT FOUND THEN RAISE EXCEPTION 'Active programme and curriculum required'; END IF;
 IF EXISTS(SELECT 1 FROM public.student_enrollments x JOIN public.cohorts c ON c.id=x.cohort_id JOIN public.semesters s ON s.id=c.semester_id WHERE x.student_id=sid AND x.id<>e.id AND x.status='ACTIVE' AND c.academic_year_id=yr AND s.number=sem) THEN RAISE EXCEPTION 'Conflicting active enrollment'; END IF;
 END IF;
 UPDATE public.student_enrollments SET status=p_status WHERE id=e.id;
 INSERT INTO public.audit_logs(actor_id,event_type,entity_id,reason) VALUES(auth.uid(),CASE WHEN p_status='ACTIVE' THEN 'ENROLLMENT_REINSTATED' ELSE 'ENROLLMENT_WITHDRAWN' END,e.id,p_reason);
END $$;
REVOKE ALL ON FUNCTION public.correct_enrollment_roll(uuid,text,text),public.set_enrollment_status(uuid,text,text) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.correct_enrollment_roll(uuid,text,text),public.set_enrollment_status(uuid,text,text) TO authenticated;
COMMIT;

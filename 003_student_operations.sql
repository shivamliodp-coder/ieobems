-- Development only. Administrator review. Run once after 003 foundation.
BEGIN;
CREATE FUNCTION public.require_student_operator(p_reason text) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
BEGIN
 IF NOT (public.has_role('COE') OR public.has_role('ACOE') OR public.has_role('EC')) THEN RAISE EXCEPTION 'Not authorized' USING ERRCODE='42501'; END IF;
 IF nullif(btrim(p_reason),'') IS NULL THEN RAISE EXCEPTION 'Reason required'; END IF;
END $$;
CREATE FUNCTION public.save_student(p_id uuid,p_name text,p_prn text,p_reason text) RETURNS uuid
LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE v_id uuid;
BEGIN
 PERFORM public.require_student_operator(p_reason);
 IF p_id IS NULL THEN
 INSERT INTO public.students(full_name,prn) VALUES(btrim(p_name),nullif(btrim(p_prn),'')) RETURNING id INTO v_id;
 ELSE
 UPDATE public.students SET full_name=btrim(p_name),prn=nullif(btrim(p_prn),'') WHERE id=p_id RETURNING id INTO v_id;
 IF NOT FOUND THEN RAISE EXCEPTION 'Student not found'; END IF;
 END IF;
 INSERT INTO public.audit_logs(actor_id,event_type,entity_id,reason) VALUES(auth.uid(),CASE WHEN p_id IS NULL THEN 'STUDENT_CREATED' ELSE 'STUDENT_UPDATED' END,v_id,p_reason);
 RETURN v_id;
END $$;
CREATE FUNCTION public.enroll_student(p_student uuid,p_cohort uuid,p_roll text,p_admission text,p_reason text) RETURNS uuid
LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE v_id uuid; v_year uuid; v_sem int;
BEGIN
 PERFORM public.require_student_operator(p_reason);
 PERFORM 1 FROM public.students WHERE id=p_student FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Student not found'; END IF;
 SELECT c.academic_year_id,s.number INTO v_year,v_sem FROM public.cohorts c JOIN public.semesters s ON s.id=c.semester_id JOIN public.curricula cu ON cu.id=c.curriculum_id JOIN public.programmes p ON p.id=cu.programme_id WHERE c.id=p_cohort AND cu.active AND p.active;
 IF NOT FOUND THEN RAISE EXCEPTION 'Active programme and curriculum required'; END IF;
 IF EXISTS(SELECT 1 FROM public.student_enrollments e JOIN public.cohorts c ON c.id=e.cohort_id JOIN public.semesters s ON s.id=c.semester_id WHERE e.student_id=p_student AND e.status='ACTIVE' AND c.academic_year_id=v_year AND s.number=v_sem) THEN RAISE EXCEPTION 'Conflicting active enrollment'; END IF;
 INSERT INTO public.student_enrollments(student_id,cohort_id,roll_number,admission_type) VALUES(p_student,p_cohort,btrim(p_roll),p_admission) RETURNING id INTO v_id;
 INSERT INTO public.audit_logs(actor_id,event_type,entity_id,reason) VALUES(auth.uid(),'STUDENT_ENROLLED',v_id,p_reason);
 RETURN v_id;
END $$;
CREATE FUNCTION public.create_practical_batch(p_cohort uuid,p_code text,p_reason text) RETURNS uuid
LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE v_id uuid;
BEGIN
 PERFORM public.require_student_operator(p_reason);
 IF NOT EXISTS(SELECT 1 FROM public.cohorts c JOIN public.curricula cu ON cu.id=c.curriculum_id JOIN public.programmes p ON p.id=cu.programme_id WHERE c.id=p_cohort AND cu.active AND p.active) THEN RAISE EXCEPTION 'Active programme and curriculum required'; END IF;
 INSERT INTO public.practical_batches(cohort_id,code) VALUES(p_cohort,upper(btrim(p_code))) RETURNING id INTO v_id;
 INSERT INTO public.audit_logs(actor_id,event_type,entity_id,reason) VALUES(auth.uid(),'BATCH_CREATED',v_id,p_reason);
 RETURN v_id;
END $$;
CREATE FUNCTION public.allocate_student_batch(p_enrollment uuid,p_batch uuid,p_reason text) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE v_cohort uuid; v_old uuid;
BEGIN
 PERFORM public.require_student_operator(p_reason);
 SELECT cohort_id INTO v_cohort FROM public.student_enrollments WHERE id=p_enrollment AND status='ACTIVE' FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Active enrollment required'; END IF;
 SELECT batch_id INTO v_old FROM public.student_batch_allocations WHERE enrollment_id=p_enrollment;
 INSERT INTO public.student_batch_allocations(enrollment_id,cohort_id,batch_id) VALUES(p_enrollment,v_cohort,p_batch) ON CONFLICT(enrollment_id) DO UPDATE SET batch_id=excluded.batch_id;
 INSERT INTO public.audit_logs(actor_id,event_type,entity_id,reason) VALUES(auth.uid(),'BATCH_ALLOCATED',p_enrollment,concat(p_reason,'; previous=',v_old,'; new=',p_batch));
END $$;
CREATE FUNCTION public.set_student_eligibility(p_enrollment uuid,p_offering uuid,p_status text,p_reason text) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE v_cohort uuid; v_old text;
BEGIN
 PERFORM public.require_student_operator(p_reason);
 SELECT cohort_id INTO v_cohort FROM public.student_enrollments WHERE id=p_enrollment AND status='ACTIVE' FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Active enrollment required'; END IF;
 IF NOT EXISTS(SELECT 1 FROM public.course_offerings o JOIN public.subjects s ON s.id=o.subject_id WHERE o.id=p_offering AND o.cohort_id=v_cohort AND s.active AND s.sessional_applicable) THEN RAISE EXCEPTION 'Active sessional offering in same cohort required'; END IF;
 SELECT status INTO v_old FROM public.student_subject_eligibility WHERE enrollment_id=p_enrollment AND offering_id=p_offering;
 INSERT INTO public.student_subject_eligibility(enrollment_id,cohort_id,offering_id,status,reason) VALUES(p_enrollment,v_cohort,p_offering,p_status,p_reason) ON CONFLICT(enrollment_id,offering_id) DO UPDATE SET status=excluded.status,reason=excluded.reason;
 INSERT INTO public.audit_logs(actor_id,event_type,entity_id,reason) VALUES(auth.uid(),'ELIGIBILITY_CHANGED',p_enrollment,concat(p_reason,'; offering=',p_offering,'; previous=',v_old,'; new=',p_status));
END $$;
-- Explicit default operation; CORE only, never overwrite individual decisions.
CREATE FUNCTION public.assign_default_eligibility(p_enrollment uuid,p_reason text) RETURNS integer
LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE v_cohort uuid; v_count integer;
BEGIN
 PERFORM public.require_student_operator(p_reason);
 SELECT cohort_id INTO v_cohort FROM public.student_enrollments WHERE id=p_enrollment AND status='ACTIVE' FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Active enrollment required'; END IF;
 INSERT INTO public.student_subject_eligibility(enrollment_id,cohort_id,offering_id,status,reason)
 SELECT p_enrollment,v_cohort,o.id,'ELIGIBLE',p_reason FROM public.course_offerings o JOIN public.subjects s ON s.id=o.subject_id WHERE o.cohort_id=v_cohort AND s.active AND s.sessional_applicable AND s.course_category='CORE' ON CONFLICT(enrollment_id,offering_id) DO NOTHING;
 GET DIAGNOSTICS v_count=ROW_COUNT;
 INSERT INTO public.audit_logs(actor_id,event_type,entity_id,reason) VALUES(auth.uid(),'DEFAULT_ELIGIBILITY_ASSIGNED',p_enrollment,concat(p_reason,'; rows=',v_count));
 RETURN v_count;
END $$;
REVOKE ALL ON FUNCTION public.require_student_operator(text),public.save_student(uuid,text,text,text),public.enroll_student(uuid,uuid,text,text,text),public.create_practical_batch(uuid,text,text),public.allocate_student_batch(uuid,uuid,text),public.set_student_eligibility(uuid,uuid,text,text),public.assign_default_eligibility(uuid,text) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.save_student(uuid,text,text,text),public.enroll_student(uuid,uuid,text,text,text),public.create_practical_batch(uuid,text,text),public.allocate_student_batch(uuid,uuid,text),public.set_student_eligibility(uuid,uuid,text,text),public.assign_default_eligibility(uuid,text) TO authenticated;
COMMIT;

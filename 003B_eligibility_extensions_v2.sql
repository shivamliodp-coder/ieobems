-- Development only; administrator review; run once after 003A.
BEGIN;
ALTER TABLE public.subjects ADD COLUMN compulsory_override boolean;
CREATE TABLE public.dsy_additional_eligibility (
 enrollment_id uuid NOT NULL REFERENCES public.student_enrollments(id),
 offering_id uuid NOT NULL REFERENCES public.course_offerings(id),
 status text NOT NULL CHECK(status IN ('ELIGIBLE','NOT_ELIGIBLE','EXEMPT','WITHDRAWN')),
 reason text NOT NULL CHECK(btrim(reason)<>''),
 PRIMARY KEY(enrollment_id,offering_id)
);
ALTER TABLE public.dsy_additional_eligibility ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.dsy_additional_eligibility FROM PUBLIC,anon,authenticated;
GRANT SELECT ON public.dsy_additional_eligibility TO authenticated;
CREATE POLICY student_read ON public.dsy_additional_eligibility FOR SELECT TO authenticated USING(public.has_role('PRINCIPAL') OR public.has_role('COE') OR public.has_role('ACOE') OR public.has_role('EC'));
CREATE TRIGGER eligibility_state_audit AFTER UPDATE ON public.student_subject_eligibility FOR EACH ROW EXECUTE FUNCTION public.capture_student_change();
CREATE TRIGGER dsy_state_audit AFTER UPDATE ON public.dsy_additional_eligibility FOR EACH ROW EXECUTE FUNCTION public.capture_student_change();
CREATE FUNCTION public.configure_compulsory_subject(p_subject uuid,p_compulsory boolean,p_reason text) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE b jsonb; a jsonb;
BEGIN
 PERFORM public.require_student_operator(p_reason);
 IF NOT (public.has_role('COE') OR public.has_role('ACOE')) THEN RAISE EXCEPTION 'Not authorized' USING ERRCODE='42501'; END IF;
 SELECT to_jsonb(s) INTO STRICT b FROM public.subjects s WHERE id=p_subject FOR UPDATE;
 IF p_compulsory IS TRUE AND (b->>'course_category' IN ('ELECTIVE','REMEDIAL') OR NOT (b->>'sessional_applicable')::boolean) THEN RAISE EXCEPTION 'Explicit eligibility required or not sessional'; END IF;
 UPDATE public.subjects s SET compulsory_override=p_compulsory WHERE id=p_subject RETURNING to_jsonb(s) INTO a;
 INSERT INTO public.audit_logs(actor_id,event_type,entity_id,reason,before_state,after_state) VALUES(auth.uid(),'COMPULSORY_CONFIGURED',p_subject,p_reason,b,a);
END $$;
CREATE OR REPLACE FUNCTION public.assign_default_eligibility(p_enrollment uuid,p_reason text) RETURNS integer LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE v_cohort uuid; v_count integer;
BEGIN
 PERFORM public.require_student_operator(p_reason);
 SELECT cohort_id INTO v_cohort FROM public.student_enrollments WHERE id=p_enrollment AND status='ACTIVE' FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Active enrollment required'; END IF;
 INSERT INTO public.student_subject_eligibility(enrollment_id,cohort_id,offering_id,status,reason)
 SELECT p_enrollment,v_cohort,o.id,'ELIGIBLE',p_reason FROM public.course_offerings o JOIN public.subjects s ON s.id=o.subject_id JOIN public.curricula c ON c.id=o.curriculum_id JOIN public.programmes p ON p.id=c.programme_id WHERE o.cohort_id=v_cohort AND s.active AND s.sessional_applicable AND c.active AND p.active AND s.course_category NOT IN ('ELECTIVE','REMEDIAL') AND coalesce(s.compulsory_override,s.course_category='CORE') ON CONFLICT(enrollment_id,offering_id) DO NOTHING;
 GET DIAGNOSTICS v_count=ROW_COUNT;
 INSERT INTO public.audit_logs(actor_id,event_type,entity_id,reason) VALUES(auth.uid(),'DEFAULT_ELIGIBILITY_ASSIGNED',p_enrollment,concat(p_reason,'; rows=',v_count));
 RETURN v_count;
END $$;
CREATE FUNCTION public.set_dsy_additional_eligibility(p_enrollment uuid,p_offering uuid,p_status text,p_reason text) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE e public.student_enrollments%ROWTYPE; b jsonb; a jsonb;
BEGIN
 PERFORM public.require_student_operator(p_reason);
 SELECT * INTO STRICT e FROM public.student_enrollments WHERE id=p_enrollment FOR UPDATE;
 IF e.status<>'ACTIVE' OR e.admission_type<>'DSY' THEN RAISE EXCEPTION 'Active DSY enrollment required'; END IF;
 IF NOT EXISTS(SELECT 1 FROM public.course_offerings o JOIN public.cohorts target ON target.id=o.cohort_id JOIN public.cohorts home ON home.id=e.cohort_id JOIN public.semesters ts ON ts.id=target.semester_id JOIN public.semesters hs ON hs.id=home.semester_id JOIN public.subjects s ON s.id=o.subject_id JOIN public.curricula c ON c.id=o.curriculum_id JOIN public.programmes p ON p.id=c.programme_id WHERE o.id=p_offering AND target.curriculum_id=home.curriculum_id AND target.academic_year_id=home.academic_year_id AND ts.number<hs.number AND s.active AND s.sessional_applicable AND c.active AND p.active AND s.component='THEORY') THEN RAISE EXCEPTION 'Earlier-semester active theory offering in same curriculum and year required'; END IF;
 SELECT to_jsonb(d) INTO b FROM public.dsy_additional_eligibility d WHERE enrollment_id=p_enrollment AND offering_id=p_offering;
 INSERT INTO public.dsy_additional_eligibility AS d(enrollment_id,offering_id,status,reason) VALUES(p_enrollment,p_offering,p_status,p_reason) ON CONFLICT(enrollment_id,offering_id) DO UPDATE SET status=excluded.status,reason=excluded.reason RETURNING to_jsonb(d) INTO a;
 INSERT INTO public.audit_logs(actor_id,event_type,entity_id,reason,before_state,after_state) VALUES(auth.uid(),'DSY_ELIGIBILITY_CHANGED',p_enrollment,p_reason,b,a);
END $$;
REVOKE ALL ON FUNCTION public.configure_compulsory_subject(uuid,boolean,text),public.set_dsy_additional_eligibility(uuid,uuid,text,text) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.configure_compulsory_subject(uuid,boolean,text),public.set_dsy_additional_eligibility(uuid,uuid,text,text) TO authenticated;
COMMIT;

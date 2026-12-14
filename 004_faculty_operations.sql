-- Development only. Administrator review. Run once after 004 foundation.
BEGIN;
CREATE FUNCTION public.manage_faculty_assignment(p_offering uuid,p_batch uuid,p_faculty uuid,p_reason text) RETURNS uuid
LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE o record; old_id uuid; new_id uuid; b jsonb; a jsonb;
BEGIN
 IF p_reason IS NULL OR btrim(p_reason)='' THEN RAISE EXCEPTION 'Reason required'; END IF;
 SELECT co.cohort_id,s.department_id,s.component,s.active AS subject_active,cu.active AS curriculum_active,p.active AS programme_active,d.active AS department_active INTO o
 FROM public.course_offerings co JOIN public.subjects s ON s.id=co.subject_id JOIN public.curricula cu ON cu.id=co.curriculum_id JOIN public.programmes p ON p.id=cu.programme_id JOIN public.departments d ON d.id=s.department_id WHERE co.id=p_offering FOR UPDATE OF co;
 IF NOT FOUND THEN RAISE EXCEPTION 'Offering not found'; END IF;
 IF NOT (public.has_role('COE') OR public.has_role('ACOE') OR (public.has_role('HOD') AND public.is_department_member(o.department_id))) THEN RAISE EXCEPTION 'Allocation not authorized' USING ERRCODE='42501'; END IF;
 IF p_batch IS NOT NULL AND (o.component<>'PRACTICAL' OR NOT EXISTS(SELECT 1 FROM public.practical_batches WHERE id=p_batch AND cohort_id=o.cohort_id)) THEN RAISE EXCEPTION 'Valid practical offering and same-cohort batch required'; END IF;
 IF p_faculty IS NOT NULL THEN
 IF NOT (o.subject_active AND o.curriculum_active AND o.programme_active AND o.department_active) THEN RAISE EXCEPTION 'Active academic masters required'; END IF;
 IF NOT EXISTS(SELECT 1 FROM public.profiles f JOIN public.user_roles r ON r.user_id=f.id JOIN public.department_memberships m ON m.user_id=f.id WHERE f.id=p_faculty AND f.active AND r.role_code='SI' AND r.revoked_at IS NULL AND m.department_id=o.department_id AND m.ended_at IS NULL) THEN RAISE EXCEPTION 'Active departmental SI required'; END IF;
 END IF;
 IF p_batch IS NULL THEN
 SELECT id,to_jsonb(t) INTO old_id,b FROM public.subject_assignments t WHERE offering_id=p_offering AND ended_at IS NULL;
 IF old_id IS NOT NULL THEN
 IF p_faculty IS NOT NULL AND (b->>'faculty_id')::uuid=p_faculty THEN RAISE EXCEPTION 'Assignment already current'; END IF;
 UPDATE public.subject_assignments SET ended_at=clock_timestamp(),ended_by=auth.uid(),end_reason=p_reason WHERE id=old_id RETURNING to_jsonb(subject_assignments) INTO a;
 INSERT INTO public.audit_logs(actor_id,event_type,entity_id,reason,before_state,after_state) VALUES(auth.uid(),'SUBJECT_ASSIGNMENT_ENDED',old_id,p_reason,b,a);
 END IF;
 IF p_faculty IS NOT NULL THEN
 INSERT INTO public.subject_assignments(offering_id,faculty_id,assigned_by,reason) VALUES(p_offering,p_faculty,auth.uid(),p_reason) RETURNING id,to_jsonb(subject_assignments) INTO new_id,a;
 INSERT INTO public.audit_logs(actor_id,event_type,entity_id,reason,after_state) VALUES(auth.uid(),'SUBJECT_ASSIGNED',new_id,p_reason,a);
 END IF;
 ELSE
 SELECT id,to_jsonb(t) INTO old_id,b FROM public.practical_batch_assignments t WHERE offering_id=p_offering AND batch_id=p_batch AND ended_at IS NULL;
 IF old_id IS NOT NULL THEN
 IF p_faculty IS NOT NULL AND (b->>'faculty_id')::uuid=p_faculty THEN RAISE EXCEPTION 'Assignment already current'; END IF;
 UPDATE public.practical_batch_assignments SET ended_at=clock_timestamp(),ended_by=auth.uid(),end_reason=p_reason WHERE id=old_id RETURNING to_jsonb(practical_batch_assignments) INTO a;
 INSERT INTO public.audit_logs(actor_id,event_type,entity_id,reason,before_state,after_state) VALUES(auth.uid(),'PRACTICAL_ASSIGNMENT_ENDED',old_id,p_reason,b,a);
 END IF;
 IF p_faculty IS NOT NULL THEN
 INSERT INTO public.practical_batch_assignments(offering_id,cohort_id,batch_id,faculty_id,assigned_by,reason) VALUES(p_offering,o.cohort_id,p_batch,p_faculty,auth.uid(),p_reason) RETURNING id,to_jsonb(practical_batch_assignments) INTO new_id,a;
 INSERT INTO public.audit_logs(actor_id,event_type,entity_id,reason,after_state) VALUES(auth.uid(),'PRACTICAL_ASSIGNED',new_id,p_reason,a);
 END IF;
 END IF;
 IF old_id IS NULL AND new_id IS NULL THEN RAISE EXCEPTION 'No current assignment to revoke'; END IF;
 RETURN coalesce(new_id,old_id);
END $$;
REVOKE ALL ON FUNCTION public.manage_faculty_assignment(uuid,uuid,uuid,text) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.manage_faculty_assignment(uuid,uuid,uuid,text) TO authenticated;
COMMIT;

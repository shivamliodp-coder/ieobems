-- Development only. Administrator review. Run once after 005.
BEGIN;
CREATE FUNCTION public.save_programme_outcome(p_curriculum uuid,p_kind text,p_code text,p_statement text,p_reason text) RETURNS uuid
LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE t text; n integer; result uuid; a jsonb; b jsonb;
BEGIN
 IF NOT public.has_role('COE') THEN RAISE EXCEPTION 'CoE required' USING ERRCODE='42501'; END IF;
 IF nullif(btrim(p_reason),'') IS NULL OR nullif(btrim(p_statement),'') IS NULL THEN RAISE EXCEPTION 'Statement and reason required'; END IF;
 IF p_kind='PO' THEN t:='programme_outcomes'; ELSIF p_kind='PSO' THEN t:='programme_specific_outcomes'; ELSE RAISE EXCEPTION 'Invalid outcome kind'; END IF;
 IF p_code IS NULL OR p_code !~ ('^'||p_kind||'[1-9][0-9]*$') THEN RAISE EXCEPTION 'Invalid outcome code'; END IF;
 PERFORM 1 FROM public.curricula c JOIN public.programmes p ON p.id=c.programme_id WHERE c.id=p_curriculum AND c.active AND p.active FOR UPDATE OF c;
 IF NOT FOUND THEN RAISE EXCEPTION 'Active curriculum required'; END IF;
 EXECUTE format('SELECT to_jsonb(x) FROM public.%I x WHERE curriculum_id=$1 AND code=$2 ORDER BY version DESC LIMIT 1',t) INTO b USING p_curriculum,p_code;
 IF b->>'statement'=btrim(p_statement) THEN RAISE EXCEPTION 'Statement unchanged'; END IF;
 n:=coalesce((b->>'version')::integer,0)+1;
 EXECUTE format('INSERT INTO public.%I AS x(curriculum_id,code,version,statement) VALUES($1,$2,$3,$4) RETURNING id,to_jsonb(x)',t) INTO result,a USING p_curriculum,p_code,n,btrim(p_statement);
 INSERT INTO public.audit_logs(actor_id,event_type,entity_id,reason,before_state,after_state) VALUES(auth.uid(),'PROGRAMME_OUTCOME_REVISION',result,p_reason,b,a);
 RETURN result;
END $$;
CREATE FUNCTION public.require_co_editor(p_offering uuid,p_reason text) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
BEGIN
 IF nullif(btrim(p_reason),'') IS NULL THEN RAISE EXCEPTION 'Reason required'; END IF;
 IF NOT public.has_role('SI') THEN RAISE EXCEPTION 'Assigned SI required' USING ERRCODE='42501'; END IF;
 PERFORM 1 FROM public.course_offerings o JOIN public.subjects s ON s.id=o.subject_id JOIN public.curricula c ON c.id=o.curriculum_id JOIN public.programmes p ON p.id=c.programme_id WHERE o.id=p_offering AND s.active AND c.active AND p.active AND public.is_department_member(s.department_id) AND EXISTS(SELECT 1 FROM public.subject_assignments a WHERE a.offering_id=o.id AND a.faculty_id=auth.uid() AND a.ended_at IS NULL) FOR UPDATE OF o;
 IF NOT FOUND THEN RAISE EXCEPTION 'Current offering-level SI assignment required' USING ERRCODE='42501'; END IF;
END $$;
CREATE FUNCTION public.create_co_draft(p_offering uuid,p_reason text) RETURNS uuid
LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE result uuid; a jsonb; n integer;
BEGIN
 PERFORM public.require_co_editor(p_offering,p_reason);
 IF EXISTS(SELECT 1 FROM public.co_versions WHERE offering_id=p_offering AND status IN ('DRAFT','RETURNED','SUBMITTED','APPROVED')) THEN RAISE EXCEPTION 'Existing working or approved version; revision workflow required'; END IF;
 SELECT coalesce(max(version),0)+1 INTO n FROM public.co_versions WHERE offering_id=p_offering;
 INSERT INTO public.co_versions(offering_id,curriculum_id,version,created_by) SELECT id,curriculum_id,n,auth.uid() FROM public.course_offerings WHERE id=p_offering RETURNING id,to_jsonb(co_versions) INTO result,a;
 INSERT INTO public.audit_logs(actor_id,event_type,entity_id,reason,after_state) VALUES(auth.uid(),'CO_DRAFT_CREATED',result,p_reason,a);
 RETURN result;
END $$;
CREATE FUNCTION public.save_course_outcome(p_version uuid,p_code text,p_statement text,p_reason text) RETURNS uuid
LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE v public.co_versions%ROWTYPE; result uuid; a jsonb; b jsonb;
BEGIN
 SELECT * INTO v FROM public.co_versions WHERE id=p_version;
 PERFORM public.require_co_editor(v.offering_id,p_reason);
 SELECT * INTO v FROM public.co_versions WHERE id=p_version FOR UPDATE;
 IF v.status IS DISTINCT FROM 'DRAFT' OR v.created_by IS DISTINCT FROM auth.uid() THEN RAISE EXCEPTION 'Own draft required' USING ERRCODE='42501'; END IF;
 IF p_code IS NULL OR p_code !~ '^CO[1-9][0-9]*$' OR nullif(btrim(p_statement),'') IS NULL THEN RAISE EXCEPTION 'Valid CO code and statement required'; END IF;
 SELECT to_jsonb(x) INTO b FROM public.course_outcomes x WHERE co_version_id=p_version AND code=p_code;
 IF b IS NOT NULL AND EXISTS(SELECT 1 FROM public.co_outcome_mappings WHERE co_id=(b->>'id')::uuid) THEN RAISE EXCEPTION 'Remove mappings before editing statement'; END IF;
 INSERT INTO public.course_outcomes(co_version_id,curriculum_id,code,statement) VALUES(p_version,v.curriculum_id,p_code,btrim(p_statement)) ON CONFLICT(co_version_id,code) DO UPDATE SET statement=excluded.statement RETURNING id,to_jsonb(course_outcomes) INTO result,a;
 INSERT INTO public.audit_logs(actor_id,event_type,entity_id,reason,before_state,after_state) VALUES(auth.uid(),'CO_DRAFT_SAVED',result,p_reason,b,a);
 RETURN result;
END $$;
CREATE FUNCTION public.remove_course_outcome(p_co uuid,p_reason text) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE v public.co_versions%ROWTYPE; b jsonb;
BEGIN
 SELECT cv.* INTO v FROM public.co_versions cv JOIN public.course_outcomes c ON c.co_version_id=cv.id WHERE c.id=p_co;
 PERFORM public.require_co_editor(v.offering_id,p_reason);
 SELECT * INTO v FROM public.co_versions WHERE id=v.id FOR UPDATE;
 IF v.status IS DISTINCT FROM 'DRAFT' OR v.created_by IS DISTINCT FROM auth.uid() THEN RAISE EXCEPTION 'Own draft required' USING ERRCODE='42501'; END IF;
 DELETE FROM public.course_outcomes WHERE id=p_co AND co_version_id=v.id RETURNING to_jsonb(course_outcomes) INTO b;
 IF NOT FOUND THEN RAISE EXCEPTION 'CO not found'; END IF;
 INSERT INTO public.audit_logs(actor_id,event_type,entity_id,reason,before_state) VALUES(auth.uid(),'CO_DRAFT_REMOVED',p_co,p_reason,b);
END $$;
REVOKE ALL ON FUNCTION public.save_programme_outcome(uuid,text,text,text,text),public.require_co_editor(uuid,text),public.create_co_draft(uuid,text),public.save_course_outcome(uuid,text,text,text),public.remove_course_outcome(uuid,text) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.save_programme_outcome(uuid,text,text,text,text),public.create_co_draft(uuid,text),public.save_course_outcome(uuid,text,text,text),public.remove_course_outcome(uuid,text) TO authenticated;
COMMIT;

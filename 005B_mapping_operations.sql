-- Development only; administrator review. Run once after 005A.
BEGIN;
CREATE FUNCTION public.save_co_outcome_mapping(p_co uuid,p_kind text,p_outcome uuid,p_strength integer,p_reason text) RETURNS uuid
LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE v public.co_versions%ROWTYPE; result uuid; b jsonb; a jsonb; k text;
BEGIN
 SELECT cv.* INTO v FROM public.co_versions cv JOIN public.course_outcomes c ON c.co_version_id=cv.id WHERE c.id=p_co;
 PERFORM public.require_co_editor(v.offering_id,p_reason);
 SELECT * INTO v FROM public.co_versions WHERE id=v.id FOR UPDATE;
 IF v.status IS DISTINCT FROM 'DRAFT' OR v.created_by IS DISTINCT FROM auth.uid() THEN RAISE EXCEPTION 'Own draft required' USING ERRCODE='42501'; END IF;
 IF p_strength IS NULL OR p_strength NOT BETWEEN 0 AND 3 THEN RAISE EXCEPTION 'Strength must be 0 to 3'; END IF;
 -- Serialize with programme outcome revisions.
 PERFORM 1 FROM public.curricula WHERE id=v.curriculum_id FOR UPDATE;
 IF p_kind='PO' THEN
 SELECT code INTO k FROM public.programme_outcomes WHERE id=p_outcome AND curriculum_id=v.curriculum_id;
 IF k IS NULL OR EXISTS(SELECT 1 FROM public.programme_outcomes x JOIN public.programme_outcomes y ON y.id=p_outcome WHERE x.curriculum_id=v.curriculum_id AND x.code=y.code AND x.version>y.version) THEN RAISE EXCEPTION 'Current same-curriculum PO required'; END IF;
 IF EXISTS(SELECT 1 FROM public.co_outcome_mappings m JOIN public.programme_outcomes x ON x.id=m.po_id WHERE m.co_id=p_co AND x.code=k AND x.id<>p_outcome) THEN RAISE EXCEPTION 'Remove older mapping revision first'; END IF;
 SELECT to_jsonb(m) INTO b FROM public.co_outcome_mappings m WHERE co_id=p_co AND po_id=p_outcome;
 INSERT INTO public.co_outcome_mappings(co_id,curriculum_id,po_id,strength) VALUES(p_co,v.curriculum_id,p_outcome,p_strength) ON CONFLICT(co_id,po_id) DO UPDATE SET strength=excluded.strength RETURNING id,to_jsonb(co_outcome_mappings) INTO result,a;
 ELSIF p_kind='PSO' THEN
 SELECT code INTO k FROM public.programme_specific_outcomes WHERE id=p_outcome AND curriculum_id=v.curriculum_id;
 IF k IS NULL OR EXISTS(SELECT 1 FROM public.programme_specific_outcomes x JOIN public.programme_specific_outcomes y ON y.id=p_outcome WHERE x.curriculum_id=v.curriculum_id AND x.code=y.code AND x.version>y.version) THEN RAISE EXCEPTION 'Current same-curriculum PSO required'; END IF;
 IF EXISTS(SELECT 1 FROM public.co_outcome_mappings m JOIN public.programme_specific_outcomes x ON x.id=m.pso_id WHERE m.co_id=p_co AND x.code=k AND x.id<>p_outcome) THEN RAISE EXCEPTION 'Remove older mapping revision first'; END IF;
 SELECT to_jsonb(m) INTO b FROM public.co_outcome_mappings m WHERE co_id=p_co AND pso_id=p_outcome;
 INSERT INTO public.co_outcome_mappings(co_id,curriculum_id,pso_id,strength) VALUES(p_co,v.curriculum_id,p_outcome,p_strength) ON CONFLICT(co_id,pso_id) DO UPDATE SET strength=excluded.strength RETURNING id,to_jsonb(co_outcome_mappings) INTO result,a;
 ELSE RAISE EXCEPTION 'Invalid outcome kind'; END IF;
 INSERT INTO public.audit_logs(actor_id,event_type,entity_id,reason,before_state,after_state) VALUES(auth.uid(),'CO_MAPPING_SAVED',result,p_reason,b,a);
 RETURN result;
END $$;
CREATE FUNCTION public.remove_co_outcome_mapping(p_mapping uuid,p_reason text) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE v public.co_versions%ROWTYPE; b jsonb;
BEGIN
 SELECT cv.* INTO v FROM public.co_versions cv JOIN public.course_outcomes c ON c.co_version_id=cv.id JOIN public.co_outcome_mappings m ON m.co_id=c.id WHERE m.id=p_mapping;
 PERFORM public.require_co_editor(v.offering_id,p_reason);
 SELECT * INTO v FROM public.co_versions WHERE id=v.id FOR UPDATE;
 IF v.status IS DISTINCT FROM 'DRAFT' OR v.created_by IS DISTINCT FROM auth.uid() THEN RAISE EXCEPTION 'Own draft required' USING ERRCODE='42501'; END IF;
 DELETE FROM public.co_outcome_mappings WHERE id=p_mapping AND co_id IN (SELECT id FROM public.course_outcomes WHERE co_version_id=v.id) RETURNING to_jsonb(co_outcome_mappings) INTO b;
 IF NOT FOUND THEN RAISE EXCEPTION 'Mapping not found'; END IF;
 INSERT INTO public.audit_logs(actor_id,event_type,entity_id,reason,before_state) VALUES(auth.uid(),'CO_MAPPING_REMOVED',p_mapping,p_reason,b);
END $$;
CREATE FUNCTION public.save_co_mapping_matrix(p_version uuid,p_rows jsonb,p_reason text) RETURNS integer
LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE v public.co_versions%ROWTYPE; r jsonb; c uuid; o uuid; k text; n integer:=0; seen text[]:=ARRAY[]::text[]; cell text;
BEGIN
 SELECT * INTO v FROM public.co_versions WHERE id=p_version;
 PERFORM public.require_co_editor(v.offering_id,p_reason);
 SELECT * INTO v FROM public.co_versions WHERE id=p_version FOR UPDATE;
 IF v.status IS DISTINCT FROM 'DRAFT' OR v.created_by IS DISTINCT FROM auth.uid() THEN RAISE EXCEPTION 'Own draft required' USING ERRCODE='42501'; END IF;
 IF jsonb_typeof(p_rows) IS DISTINCT FROM 'array' THEN RAISE EXCEPTION 'Array required'; END IF;
 IF jsonb_array_length(p_rows) NOT BETWEEN 1 AND 2000 THEN RAISE EXCEPTION 'Expected 1 to 2000 cells'; END IF;
 FOR r IN SELECT value FROM jsonb_array_elements(p_rows) LOOP
 IF jsonb_typeof(r) IS DISTINCT FROM 'object' OR jsonb_typeof(r->'strength') IS DISTINCT FROM 'number' OR (r->>'strength') !~ '^[0-3]$' THEN RAISE EXCEPTION 'Invalid matrix cell %',n+1; END IF;
 c:=(r->>'co_id')::uuid; o:=(r->>'outcome_id')::uuid; k:=r->>'kind';
 IF c IS NULL OR o IS NULL OR k IS NULL OR NOT EXISTS(SELECT 1 FROM public.course_outcomes WHERE id=c AND co_version_id=p_version) THEN RAISE EXCEPTION 'Invalid CO or outcome at cell %',n+1; END IF;
 cell:=c::text||':'||k||':'||o::text;
 IF cell=ANY(seen) THEN RAISE EXCEPTION 'Duplicate matrix cell'; END IF;
 seen:=array_append(seen,cell);
 PERFORM public.save_co_outcome_mapping(c,k,o,(r->>'strength')::integer,p_reason);
 n:=n+1;
 END LOOP;
 RETURN n;
END $$;
REVOKE ALL ON FUNCTION public.save_co_outcome_mapping(uuid,text,uuid,integer,text),public.remove_co_outcome_mapping(uuid,text),public.save_co_mapping_matrix(uuid,jsonb,text) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.save_co_outcome_mapping(uuid,text,uuid,integer,text),public.remove_co_outcome_mapping(uuid,text),public.save_co_mapping_matrix(uuid,jsonb,text) TO authenticated;
COMMIT;

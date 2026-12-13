-- Development only; administrator review. Run once after 002.
begin;
create function public.save_subject_draft(p_id uuid, p_data jsonb) returns uuid
language plpgsql security definer set search_path='' as $$
declare r public.subjects; old_row public.subjects; result_id uuid;
begin
 if not (public.has_role('COE') or public.has_role('ACOE')) then raise exception 'Not authorized' using errcode='42501'; end if;
 if p_data is null or jsonb_typeof(p_data)<>'object' then raise exception 'Expected subject object'; end if;
 r := jsonb_populate_record(null::public.subjects,p_data);
 if not exists(select 1 from public.departments where id=r.department_id and active) then raise exception 'Active department required'; end if;
 if p_id is null then
 insert into public.subjects(curriculum_id,semester_id,department_id,code,title,component,credits,weekly_hours,classification,course_category,sessional_applicable,max_marks,duration_minutes,inclusion_status,active)
 values(r.curriculum_id,r.semester_id,r.department_id,r.code,r.title,r.component,r.credits,r.weekly_hours,r.classification,r.course_category,r.sessional_applicable,r.max_marks,r.duration_minutes,r.inclusion_status,false) returning id into result_id;
 else
 select * into old_row from public.subjects where id=p_id for update;
 if not found or old_row.active then raise exception 'Inactive subject required'; end if;
 if exists(select 1 from public.course_offerings where subject_id=p_id) then raise exception 'Subject already offered; controlled revision required'; end if;
 if (r.curriculum_id,r.semester_id,r.code,r.component) is distinct from (old_row.curriculum_id,old_row.semester_id,old_row.code,old_row.component) then raise exception 'Subject identity cannot change'; end if;
 update public.subjects set department_id=r.department_id,title=r.title,credits=r.credits,weekly_hours=r.weekly_hours,classification=r.classification,course_category=r.course_category,sessional_applicable=r.sessional_applicable,max_marks=r.max_marks,duration_minutes=r.duration_minutes,inclusion_status=r.inclusion_status where id=p_id returning id into result_id;
 end if;
 insert into public.audit_logs(actor_id,event_type,entity_id,reason) values(auth.uid(),case when p_id is null then 'SUBJECT_DRAFT_CREATED' else 'SUBJECT_DRAFT_UPDATED' end,result_id,'Controlled subject draft operation');
 return result_id;
end $$;
create function public.activate_subject(p_id uuid,p_reason text) returns void
language plpgsql security definer set search_path='' as $$
declare r public.subjects; scheme text; expected_marks numeric; expected_duration int;
begin
 if not (public.has_role('COE') or public.has_role('ACOE')) then raise exception 'Not authorized' using errcode='42501'; end if;
 if nullif(btrim(p_reason),'') is null then raise exception 'Verification reason required'; end if;
 select * into r from public.subjects where id=p_id for update;
 if not found or r.active then raise exception 'Inactive subject required'; end if;
 select c.code into scheme from public.curricula c join public.programmes p on p.id=c.programme_id where c.id=r.curriculum_id and c.active and p.active;
 if scheme is null or not exists(select 1 from public.departments where id=r.department_id and active) then raise exception 'Active curriculum and department required'; end if;
 if r.sessional_applicable then
 if r.course_category in ('PROJECT','PRACTICE_SCHOOL','INTERNSHIP','AEC','SEC','VAC') then raise exception 'Special course requires separate authorized configuration'; end if;
 if scheme='OLD' and r.component='THEORY' and r.classification in ('UNIVERSITY','NUE') then expected_marks:=30; expected_duration:=case when r.code in ('BP105T','BP106RMT','BP106RBT') then 60 else 90 end;
 elsif scheme='OLD' and r.component='PRACTICAL' then expected_marks:=40; expected_duration:=case when r.code in ('BP111P','BP112RBP','BP210P') then 120 else 240 end;
 elsif scheme='NEW' and r.component='THEORY' then expected_marks:=case when r.credits=4 then 20 when r.credits=3 then 15 when r.credits in (1,2) then 10 end; expected_duration:=60;
 elsif scheme='NEW' and r.component='PRACTICAL' then expected_marks:=10; expected_duration:=case when r.weekly_hours=4 then 240 when r.weekly_hours>0 and r.weekly_hours<4 then 180 end;
 end if;
 if expected_marks is null or expected_duration is null or r.max_marks is distinct from expected_marks or r.duration_minutes is distinct from expected_duration then raise exception 'Unsupported or incorrect sessional configuration'; end if;
 end if;
 update public.subjects set active=true where id=p_id;
 insert into public.audit_logs(actor_id,event_type,entity_id,reason) values(auth.uid(),'SUBJECT_ACTIVATED',p_id,p_reason);
end $$;
revoke all on function public.save_subject_draft(uuid,jsonb),public.activate_subject(uuid,text) from public,anon,authenticated;
grant execute on function public.save_subject_draft(uuid,jsonb),public.activate_subject(uuid,text) to authenticated;
commit;

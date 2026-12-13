-- Run as dashboard administrator after seed. All test changes roll back.
begin;
do $$ begin
 if (select count(*) from public.curricula where version='DEMO')<>2 or (select count(*) from public.semesters s join public.curricula c on c.id=s.curriculum_id where c.version='DEMO')<>16 or (select count(*) from public.subjects where code='DEMO101T')<>2 or (select count(*) from public.course_offerings)<>2 then raise exception 'Fixture count mismatch'; end if;
 begin
 insert into public.course_offerings(cohort_id,subject_id,curriculum_id,semester_id) select c.id,s.id,c.curriculum_id,c.semester_id from public.cohorts c cross join public.subjects s where c.curriculum_id<>s.curriculum_id limit 1;
 raise exception 'Cross-curriculum offering unexpectedly accepted';
 exception when foreign_key_violation then null; end;
end $$;
select set_config('request.jwt.claim.sub',(select id::text from auth.users where email='coe@ieobems.example'),true);
set local role authenticated;
do $$ begin
 if not public.has_role('COE') or public.has_role('SI') or (select count(*) from public.subjects)<>2 then raise exception 'CoE read failed'; end if;
 if has_table_privilege(current_user,'public.subjects','INSERT') or has_table_privilege(current_user,'public.subjects','UPDATE') or has_table_privilege(current_user,'public.subjects','DELETE') then raise exception 'Unexpected write grant'; end if;
end $$;
reset role;
select set_config('request.jwt.claim.sub',(select id::text from auth.users where email='si@ieobems.example'),true);
set local role authenticated;
do $$ begin
 if not public.has_role('SI') or public.has_role('COE') or (select count(*) from public.subjects)<>0 or not public.is_department_member((select id from public.departments where code='DEMO-A')) then raise exception 'SI scope failed'; end if;
end $$;
reset role;
select set_config('request.jwt.claim.sub',(select id::text from auth.users where email='inactive@ieobems.example'),true);
set local role authenticated;
do $$ begin
 if public.is_active_user() or public.has_role('SI') or (select count(*) from public.subjects)<>0 then raise exception 'Inactive access'; end if;
end $$;
reset role;
set local role anon;
do $$ begin
 if has_table_privilege(current_user,'public.subjects','SELECT') or has_function_privilege(current_user,'public.has_role(text)','EXECUTE') then raise exception 'Anonymous access'; end if;
end $$;
reset role;
rollback;
select 'PASS: authorization and academic master checks' as result;

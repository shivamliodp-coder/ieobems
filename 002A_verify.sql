-- Simulated authorization tests; all changes rolled back.
begin;
select set_config('request.jwt.claim.sub',(select id::text from auth.users where email='coe@ieobems.example'),true);
set local role authenticated;
do $$ declare d jsonb; k uuid; begin
 select to_jsonb(s) || jsonb_build_object('code','DEMO-002A','active',true) into d from public.subjects s join public.curricula c on c.id=s.curriculum_id where c.code='NEW' and c.version='DEMO' and s.code='DEMO101T';
 k:=public.save_subject_draft(null,d);
 if (select active from public.subjects where id=k) is distinct from false then raise exception 'Draft not inactive'; end if;
 perform public.save_subject_draft(k,d || jsonb_build_object('max_marks',99));
 begin perform public.activate_subject(k,'Synthetic test'); raise exception 'Invalid marks accepted'; exception when raise_exception then if sqlerrm <> 'Unsupported or incorrect sessional configuration' then raise; end if; end;
 perform public.save_subject_draft(k,d);
 perform public.activate_subject(k,'Synthetic test only');
 if (select active from public.subjects where id=k) is distinct from true then raise exception 'Activation failed'; end if;
 begin perform public.save_subject_draft(k,d); raise exception 'Active edit accepted'; exception when raise_exception then if sqlerrm <> 'Inactive subject required' then raise; end if; end;
 if has_table_privilege(current_user,'public.subjects','UPDATE') then raise exception 'Direct update grant'; end if;
end $$;
reset role;
select set_config('request.jwt.claim.sub',(select id::text from auth.users where email='si@ieobems.example'),true);
set local role authenticated;
do $$ begin
 begin perform public.save_subject_draft(null,'{}'); raise exception 'SI write accepted'; exception when insufficient_privilege then null; end;
 begin perform public.activate_subject(null,'test'); raise exception 'SI activation accepted'; exception when insufficient_privilege then null; end;
end $$;
reset role;
select set_config('request.jwt.claim.sub',(select id::text from auth.users where email='inactive@ieobems.example'),true);
set local role authenticated;
do $$ begin
 begin perform public.save_subject_draft(null,'{}'); raise exception 'Inactive write accepted'; exception when insufficient_privilege then null; end;
end $$;
reset role;
set local role anon;
do $$ begin if has_function_privilege(current_user,'public.save_subject_draft(uuid,jsonb)','EXECUTE') or has_function_privilege(current_user,'public.activate_subject(uuid,text)','EXECUTE') then raise exception 'Anonymous execute grant'; end if; end $$;
reset role;
rollback;
select 'PASS: 002A subject operations' as result;

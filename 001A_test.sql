-- Simulate client claims, not actual password login. All tests roll back.
begin;
select set_config('request.jwt.claim.sub',(select id::text from auth.users where email='si@ieobems.example'),true);
set local role authenticated;
do $$ begin
 if (select count(*) from public.profiles) <> 1 then raise exception 'SI profile isolation failed'; end if;
 if (select count(*) from public.user_roles) <> 1 then raise exception 'SI role isolation failed'; end if;
 if (select count(*) from public.departments) <> 1 then raise exception 'SI department isolation failed'; end if;
 if has_table_privilege(current_user,'public.user_roles','INSERT') or has_table_privilege(current_user,'public.profiles','UPDATE') or has_table_privilege(current_user,'public.audit_logs','SELECT') then raise exception 'Unexpected privilege'; end if;
end $$;
reset role;
select set_config('request.jwt.claim.sub',(select id::text from auth.users where email='inactive@ieobems.example'),true);
set local role authenticated;
do $$ begin
 if (select count(*) from public.profiles) <> 0 or (select count(*) from public.user_roles) <> 0 or (select count(*) from public.roles) <> 0 or (select count(*) from public.departments) <> 0 then raise exception 'Inactive isolation failed'; end if;
end $$;
reset role;
set local role anon;
do $$ begin
 if has_table_privilege(current_user,'public.profiles','SELECT') or has_table_privilege(current_user,'public.roles','SELECT') then raise exception 'Anonymous privilege'; end if;
end $$;
reset role;
rollback;
select 'PASS: initial simulated identity checks' as result;

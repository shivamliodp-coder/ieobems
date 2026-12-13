-- Run as dashboard administrator ONLY in ieobems-dev.
-- First create these seven Auth users manually, with unique passwords.
-- No passwords belong in this file. Abort if any expected account is missing.
begin;
do $$
declare r record; uid uuid; dep uuid;
begin
 for r in select * from (values
 ('principal','PRINCIPAL',null::text),('coe','COE',null),('acoe','ACOE',null),
 ('ec','EC',null),('hod','HOD','DEMO-A'),('si','SI','DEMO-A'),('inactive','SI','DEMO-B')) v(n,role_code,dept)
 loop
 select id into strict uid from auth.users where email = r.n || '@ieobems.example';
 insert into public.profiles(id,full_name,active) values(uid,'Demo '||r.n,r.n <> 'inactive');
 insert into public.user_roles(user_id,role_code) values(uid,r.role_code);
 if r.dept is not null then
 insert into public.departments(code,name) values(r.dept,'Synthetic department '||r.dept) on conflict(code) do nothing;
 select id into strict dep from public.departments where code=r.dept;
 insert into public.department_memberships(user_id,department_id) values(uid,dep);
 end if;
 insert into public.audit_logs(event_type,entity_id,reason) values('DEV_PROVISION',uid,'Synthetic administrator fixture');
 end loop;
end $$;
commit;

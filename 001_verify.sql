-- Read-only verification; run separately after migration 001.
select tablename, rowsecurity from pg_tables where schemaname='public' and tablename in ('departments','roles','profiles','user_roles','department_memberships','audit_logs') order by tablename;
select code,label from public.roles order by code;
select table_name, grantee, privilege_type from information_schema.table_privileges where table_schema='public' and table_name in ('departments','roles','profiles','user_roles','department_memberships','audit_logs') and grantee in ('anon','authenticated','PUBLIC');
select count(*) as profile_count from public.profiles;

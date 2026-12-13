-- Development only. Administrator review required. Run once after 001.
begin;
-- No automatic profile creation: Auth signup alone must never confer access.
create policy profile_self_read on public.profiles for select to authenticated
 using (id = (select auth.uid()) and active);
grant select on public.profiles to authenticated;
create policy own_current_roles on public.user_roles for select to authenticated
 using (user_id = (select auth.uid()) and revoked_at is null and exists
 (select 1 from public.profiles p where p.id = user_id and p.active));
grant select on public.user_roles to authenticated;
create policy role_catalog_read on public.roles for select to authenticated
 using (exists (select 1 from public.profiles p where p.id = (select auth.uid()) and p.active));
grant select on public.roles to authenticated;
create policy own_memberships on public.department_memberships for select to authenticated
 using (user_id = (select auth.uid()) and ended_at is null and exists
 (select 1 from public.profiles p where p.id = user_id and p.active));
grant select on public.department_memberships to authenticated;
create policy own_departments on public.departments for select to authenticated
 using (active and exists (select 1 from public.department_memberships m where m.department_id = departments.id));
grant select on public.departments to authenticated;
-- No client writes; no audit access. Administrative provisioning remains manual.
commit;

-- Development only; administrator review. Run once after 001A.
begin;
create function public.is_active_user() returns boolean language sql stable security definer set search_path='' as $$
 select exists(select 1 from public.profiles where id=auth.uid() and active)
$$;
create function public.has_role(wanted text) returns boolean language sql stable security definer set search_path='' as $$
 select public.is_active_user() and exists(select 1 from public.user_roles where user_id=auth.uid() and role_code=wanted and revoked_at is null)
$$;
create function public.is_department_member(dept uuid) returns boolean language sql stable security definer set search_path='' as $$
 select public.is_active_user() and exists(select 1 from public.department_memberships m join public.departments d on d.id=m.department_id where m.user_id=auth.uid() and m.department_id=dept and m.ended_at is null and d.active)
$$;
revoke all on function public.is_active_user(),public.has_role(text),public.is_department_member(uuid) from public,anon,authenticated;
grant execute on function public.is_active_user(),public.has_role(text),public.is_department_member(uuid) to authenticated;
commit;

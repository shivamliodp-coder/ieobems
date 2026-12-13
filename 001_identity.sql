-- IEOBEMS 001 | Empty development project only | Administrator review required
begin;
create table public.departments (
 id uuid primary key default gen_random_uuid(),
 code text not null unique check (btrim(code) <> ''),
 name text not null check (btrim(name) <> ''),
 active boolean not null default true
);
create table public.roles (
 code text primary key check (code in ('PRINCIPAL','COE','ACOE','EC','HOD','SI')),
 label text not null
);
insert into public.roles values ('PRINCIPAL','Principal'),('COE','Controller of Examinations'),('ACOE','Assistant CoE'),('EC','Examination Coordinator'),('HOD','Head of Department'),('SI','Subject In-charge');
create table public.profiles (
 id uuid primary key references auth.users(id) on delete restrict,
 full_name text not null check (btrim(full_name) <> ''),
 mobile text, active boolean not null default false,
 created_at timestamptz not null default now()
);
create table public.user_roles (
 id uuid primary key default gen_random_uuid(),
 user_id uuid not null references public.profiles(id),
 role_code text not null references public.roles(code),
 assigned_at timestamptz not null default now(),
 revoked_at timestamptz,
 check (revoked_at is null or revoked_at >= assigned_at)
);
create unique index user_roles_current on public.user_roles(user_id,role_code) where revoked_at is null;
create table public.department_memberships (
 id uuid primary key default gen_random_uuid(),
 user_id uuid not null references public.profiles(id),
 department_id uuid not null references public.departments(id),
 started_at timestamptz not null default now(), ended_at timestamptz,
 check (ended_at is null or ended_at >= started_at)
);
create unique index membership_current on public.department_memberships(user_id,department_id) where ended_at is null;
create table public.audit_logs (
 id bigint generated always as identity primary key,
 actor_id uuid references public.profiles(id),
 event_type text not null, entity_id uuid, reason text,
 created_at timestamptz not null default now()
);
-- No client grants or policies yet: fail closed, including authenticated users.
alter table public.departments enable row level security;
alter table public.roles enable row level security;
alter table public.profiles enable row level security;
alter table public.user_roles enable row level security;
alter table public.department_memberships enable row level security;
alter table public.audit_logs enable row level security;
revoke all on public.departments,public.roles,public.profiles,public.user_roles,public.department_memberships,public.audit_logs from public,anon,authenticated;
-- Serialize role assignment per person; reject more than three active roles.
create function public.enforce_role_limit() returns trigger language plpgsql set search_path = '' as $$
begin
 if tg_op = 'UPDATE' then
   if new.user_id <> old.user_id or new.role_code <> old.role_code or new.assigned_at <> old.assigned_at or old.revoked_at is not null then
     raise exception 'Role history is immutable';
   end if;
 end if;
 perform 1 from public.profiles where id = new.user_id for update;
 if new.revoked_at is null and (select count(*) from public.user_roles where user_id=new.user_id and revoked_at is null and id<>new.id)>=3 then
   raise exception 'Maximum three active roles';
 end if;
 return new;
end $$;
revoke all on function public.enforce_role_limit() from public,anon,authenticated;
create trigger role_limit before insert or update on public.user_roles for each row execute function public.enforce_role_limit();
commit;

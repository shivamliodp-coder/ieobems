-- Read-only verification, administrator SQL Editor.
do $$ begin
if (select count(*) from ieobems_catalog_review.courses where review_status='VERIFIED')<>188 then raise exception 'Review count'; end if;
if (select count(*) from public.subjects s join public.curricula c on c.id=s.curriculum_id join public.programmes p on p.id=c.programme_id where p.code='BPHARM' and c.version='CATALOG-V1' and not s.active)<>188 then raise exception 'Inactive import count'; end if;
if exists(select 1 from ieobems_catalog_review.courses r left join public.curricula c on c.code=r.scheme and c.version='CATALOG-V1' left join public.subjects s on s.curriculum_id=c.id and s.code=r.code and s.component=r.component left join public.departments d on d.id=s.department_id where s.id is null or s.active or d.code is distinct from r.department_code or s.weekly_hours is distinct from r.weekly_hours or s.max_marks is distinct from r.verified_marks or s.duration_minutes is distinct from r.verified_duration_minutes or s.sessional_applicable is distinct from r.sessional_applicable) then raise exception 'Catalog mismatch'; end if;
if has_table_privilege('authenticated','public.subjects','INSERT,UPDATE,DELETE') or has_table_privilege('anon','public.subjects','SELECT,INSERT,UPDATE,DELETE') or has_schema_privilege('authenticated','ieobems_catalog_review','USAGE') then raise exception 'Unexpected privileges'; end if;
end $$;
select scheme,count(*) total,count(*) filter(where sessional_applicable) sessional,count(*) filter(where weekly_hours is null) unspecified_hours from ieobems_catalog_review.courses group by scheme order by scheme;
select 'PASS: 002C final catalog checks' as result;

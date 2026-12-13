-- Read-only checks. Run as administrator.
do $$ begin
 if (select count(*) from ieobems_catalog_review.courses where scheme='OLD')<>76 or (select count(*) from ieobems_catalog_review.courses where scheme='NEW')<>112 then raise exception 'Count mismatch'; end if;
 if (select count(*) from ieobems_catalog_review.courses where review_status='PENDING')<>188 then raise exception 'Unexpected review state'; end if;
 if not exists(select 1 from pg_class c join pg_namespace n on n.oid=c.relnamespace where n.nspname='ieobems_catalog_review' and c.relname='courses' and c.relrowsecurity) then raise exception 'RLS missing'; end if;
 if has_schema_privilege('anon','ieobems_catalog_review','USAGE') or has_schema_privilege('authenticated','ieobems_catalog_review','USAGE') or has_table_privilege('anon','ieobems_catalog_review.courses','SELECT') or has_table_privilege('authenticated','ieobems_catalog_review.courses','SELECT') then raise exception 'Unexpected client access'; end if;
end $$;
select scheme,count(*) as records,count(*) filter(where review_status='PENDING') as pending from ieobems_catalog_review.courses group by scheme order by scheme;
select 'PASS: 002B catalog staging checks' as result;

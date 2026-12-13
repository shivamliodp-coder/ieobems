-- Read-only; administrator SQL Editor.
select scheme, count(*) as total, count(*) filter (where review_status='VERIFIED') as verified,
 count(*) filter (where department_code is null or weekly_hours is null or classification is null or sessional_applicable is null or nullif(btrim(verification_reference),'') is null) as incomplete
from ieobems_catalog_review.courses group by scheme order by scheme;

-- Development only; administrator review. No subject activation.
begin;
insert into public.departments(code,name) values
('PH','Pharmaceutics'),('PC','Pharmaceutical Chemistry'),('COLOGY','Pharmacology'),('PGY','Pharmacognosy'),('PP','Pharmacy Practice');
alter table ieobems_catalog_review.courses add column verification_reference text;
commit;

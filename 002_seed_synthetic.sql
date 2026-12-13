-- Fictional fixtures only. Run once as administrator.
begin;
insert into public.programmes(code,name) values('DEMO-BPHARM','Demo B. Pharmacy');
insert into public.curricula(programme_id,code,version) select id,v.code,'DEMO' from public.programmes cross join (values('OLD'),('NEW')) v(code) where programmes.code='DEMO-BPHARM';
insert into public.academic_years(label,start_date,end_date) values('DEMO-2026-27','2026-07-01','2027-06-30');
insert into public.semesters(curriculum_id,number) select id,n from public.curricula cross join generate_series(1,8) n where version='DEMO';
insert into public.subjects(curriculum_id,semester_id,department_id,code,title,component,credits,weekly_hours,classification,sessional_applicable,max_marks,duration_minutes,inclusion_status)
select c.id,s.id,d.id,'DEMO101T','Fictional theory','THEORY',3,3,'UNIVERSITY',true,case when c.code='OLD' then 30 else 15 end,case when c.code='OLD' then 90 else 60 end,'PENDING' from public.curricula c join public.semesters s on s.curriculum_id=c.id and s.number=1 cross join public.departments d where c.version='DEMO' and d.code='DEMO-A';
insert into public.subject_units(subject_id,number,title) select id,1,'Fictional unit' from public.subjects where code='DEMO101T';
insert into public.cohorts(academic_year_id,curriculum_id,semester_id,class_label,admission_cohort) select a.id,c.id,s.id,'DEMO-'||c.code,2026 from public.curricula c join public.semesters s on s.curriculum_id=c.id and s.number=1 cross join public.academic_years a where c.version='DEMO' and a.label='DEMO-2026-27';
insert into public.course_offerings(cohort_id,subject_id,curriculum_id,semester_id) select c.id,s.id,c.curriculum_id,c.semester_id from public.cohorts c join public.subjects s on s.curriculum_id=c.curriculum_id and s.semester_id=c.semester_id where c.class_label like 'DEMO-%' and s.code='DEMO101T';
commit;

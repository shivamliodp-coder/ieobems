-- DEV ONLY. Authorized administrator must verify approval reference before running.
-- Replaces earlier 002C_import_verified.sql. Run once, as a single transaction.
begin;
lock table ieobems_catalog_review.courses in access exclusive mode;
insert into public.departments(code,name) values ('PH','Pharmaceutics'),('PC','Pharmaceutical Chemistry'),('COLOGY','Pharmacology'),('PGY','Pharmacognosy'),('PP','Pharmacy Practice') on conflict(code) do nothing;
alter table ieobems_catalog_review.courses add column if not exists verification_reference text;
alter table ieobems_catalog_review.courses add column if not exists tutorial_hours numeric(5,2);
alter table public.subjects alter column weekly_hours drop not null;
alter table public.subjects add constraint subject_hours_required check (weekly_hours is not null or (course_category='PROJECT' and code in ('BP710RP','BP810RP') and not sessional_applicable));
create temporary table reviewed_catalog (scheme text, source_row int, semester int, code text,title text,component text,credits numeric,source_category text,inclusion_status text,department_code text,weekly_hours numeric,tutorial_hours numeric,classification text,sessional_applicable boolean,verified_marks numeric,verified_duration_minutes int,verification_reference text, primary key(scheme,source_row)) on commit drop;
insert into reviewed_catalog values
('OLD',5,1,'BP101T','Human Anatomy and Physiology I','THEORY',4,'Core','YES','COLOGY',3,1,'UNIVERSITY',True,30,90,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',5,1,'BP101T','Basics of Python Programming for Pharmaceutical Sciences','THEORY',2,'Core','YES','PH',2,NULL,'UNIVERSITY',True,10,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',6,1,'BP102T','Pharmaceutical Analysis I','THEORY',4,'Core','YES','PC',3,1,'UNIVERSITY',True,30,90,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',6,1,'BP102T','General Pharmacy','THEORY',3,'Core','YES','PH',3,NULL,'UNIVERSITY',True,15,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',7,1,'BP103T','Pharmaceutics I','THEORY',4,'Core','YES','PH',3,1,'UNIVERSITY',True,30,90,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',7,1,'BP103T','Healthcare Psychology and Communication Skills','THEORY',1,'Core','YES','PP',1,NULL,'UNIVERSITY',True,10,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',8,1,'BP104T','Pharmaceutical Inorganic Chemistry','THEORY',4,'Core','YES','PC',3,1,'UNIVERSITY',True,30,90,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',8,1,'BP104T','Human Anatomy, Physiology and Pathophysiology I','THEORY',4,'Core','YES','COLOGY',4,NULL,'UNIVERSITY',True,20,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',9,1,'BP105T','Communication Skills','THEORY',2,'NUE','YES','PP',2,0,'NUE',True,30,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',9,1,'BP105T','Introduction to Pharmacognosy','THEORY',3,'Core','YES','PGY',3,NULL,'UNIVERSITY',True,15,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',10,1,'BP106RBT','Remedial Biology','THEORY',2,'NUE (alternative)','YES','COLOGY',2,0,'NUE',True,30,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',11,1,'BP106RMT','Remedial Mathematics','THEORY',2,'NUE (alternative)','YES','PH',2,0,'NUE',True,30,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',10,1,'BP106T','Pharmaceutical Inorganic and Analytical Chemistry','THEORY',3,'Core','YES','PC',3,NULL,'UNIVERSITY',True,15,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',12,1,'BP107P','Human Anatomy and Physiology','PRACTICAL',2,'Core','YES','COLOGY',4,0,'UNIVERSITY',True,40,240,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',11,1,'BP107P','General Pharmacy','PRACTICAL',1,'Core','YES','PH',3,NULL,'UNIVERSITY',True,10,180,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',13,1,'BP108P','Pharmaceutical Analysis I','PRACTICAL',2,'Core','YES','PC',4,0,'UNIVERSITY',True,40,240,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',12,1,'BP108P','Healthcare Psychology and Communication Skills','PRACTICAL',1,'Core','YES','PP',2,NULL,'UNIVERSITY',True,10,180,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',14,1,'BP109P','Pharmaceutics I','PRACTICAL',2,'Core','YES','PH',4,0,'UNIVERSITY',True,40,240,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',13,1,'BP109P','Human Anatomy, Physiology and Pathophysiology I','PRACTICAL',1,'Core','YES','COLOGY',3,NULL,'UNIVERSITY',True,10,180,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',15,1,'BP110P','Pharmaceutical Inorganic Chemistry','PRACTICAL',2,'Core','YES','PC',4,0,'UNIVERSITY',True,40,240,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',14,1,'BP110P','Introduction to Pharmacognosy','PRACTICAL',1,'Core','YES','PGY',3,NULL,'UNIVERSITY',True,10,180,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',16,1,'BP111P','Communication Skills','PRACTICAL',1,'NUE','YES','PP',2,0,'NUE',True,40,120,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',15,1,'BP111P','Pharmaceutical Inorganic and Analytical Chemistry','PRACTICAL',1,'Core','YES','PC',3,NULL,'UNIVERSITY',True,10,180,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',17,1,'BP112RBP','Remedial Biology','PRACTICAL',1,'NUE (alternative)','YES','COLOGY',2,0,'NUE',True,40,120,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',18,2,'BP201T','Human Anatomy and Physiology II','THEORY',4,'Core','YES','COLOGY',3,1,'UNIVERSITY',True,30,90,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',16,2,'BP201T','Applied Biostatistics and Data Analytics for Pharmaceutical Sciences','THEORY',2,'Core','YES','PP',2,NULL,'UNIVERSITY',True,10,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',19,2,'BP202T','Pharmaceutical Organic Chemistry I','THEORY',4,'Core','YES','PC',3,1,'UNIVERSITY',True,30,90,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',17,2,'BP202T','Biochemistry','THEORY',3,'Core','YES','PC',3,NULL,'UNIVERSITY',True,15,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',20,2,'BP203T','Biochemistry','THEORY',4,'Core','YES','PC',3,1,'UNIVERSITY',True,30,90,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',18,2,'BP203T','Human Anatomy, Physiology and Pathophysiology II','THEORY',4,'Core','YES','COLOGY',4,NULL,'UNIVERSITY',True,20,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',21,2,'BP204T','Pathophysiology','THEORY',4,'Core','YES','COLOGY',3,1,'UNIVERSITY',True,30,90,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',19,2,'BP204T','Pharmaceutical Organic Chemistry','THEORY',4,'Core','YES','PC',4,NULL,'UNIVERSITY',True,20,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',22,2,'BP205T','Computer Applications in Pharmacy','THEORY',3,'NUE','YES','PH',3,0,'NUE',True,30,90,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',20,2,'BP205T','Pharmacognosy and Phytochemistry','THEORY',4,'Core','YES','PGY',4,NULL,'UNIVERSITY',True,20,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',23,2,'BP206T','Environmental Sciences','THEORY',3,'NUE','YES','PP',3,0,'NUE',True,30,90,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',21,2,'BP206T','Physical Pharmaceutics','THEORY',3,'Core','YES','PH',3,NULL,'UNIVERSITY',True,15,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',24,2,'BP207P','Human Anatomy and Physiology II','PRACTICAL',2,'Core','YES','COLOGY',4,0,'UNIVERSITY',True,40,240,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',22,2,'BP207P','Biochemistry','PRACTICAL',1,'Core','YES','PC',3,NULL,'UNIVERSITY',True,10,180,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',25,2,'BP208P','Pharmaceutical Organic Chemistry I','PRACTICAL',2,'Core','YES','PC',4,0,'UNIVERSITY',True,40,240,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',23,2,'BP208P','Human Anatomy, Physiology and Pathophysiology II','PRACTICAL',1,'Core','YES','COLOGY',3,NULL,'UNIVERSITY',True,10,180,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',26,2,'BP209P','Biochemistry','PRACTICAL',2,'Core','YES','PC',4,0,'UNIVERSITY',True,40,240,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',24,2,'BP209P','Pharmaceutical Organic Chemistry','PRACTICAL',1,'Core','YES','PC',3,NULL,'UNIVERSITY',True,10,180,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',27,2,'BP210P','Computer Applications in Pharmacy','PRACTICAL',1,'NUE','YES','PH',2,0,'NUE',True,40,120,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',25,2,'BP210P','Pharmacognosy and Phytochemistry','PRACTICAL',1,'Core','YES','PGY',3,NULL,'UNIVERSITY',True,10,180,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',26,2,'BP211P','Physical Pharmaceutics','PRACTICAL',1,'Core','YES','PH',3,NULL,'UNIVERSITY',True,10,180,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',27,2,'BP212P SEC1','Communication Skills','PRACTICAL',1,'SEC','PENDING','PP',2,NULL,'OTHER',True,10,180,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',28,2,'BP212P SEC2','Mental Well-Being, Stress and Conflict Management','PRACTICAL',1,'SEC','PENDING','PP',2,NULL,'OTHER',True,10,180,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',29,2,'BP212P SEC3','Fundamentals of Computer Operations','PRACTICAL',1,'SEC','PENDING','PH',2,NULL,'OTHER',True,10,180,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',28,3,'BP301T','Pharmaceutical Organic Chemistry II','THEORY',4,'Core','YES','PC',3,1,'UNIVERSITY',True,30,90,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',30,3,'BP301T','Introduction to Machine Learning in Pharmaceutical Sciences','THEORY',2,'Core','YES','PH',2,NULL,'UNIVERSITY',True,10,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',29,3,'BP302T','Physical Pharmaceutics I','THEORY',4,'Core','YES','PH',3,1,'UNIVERSITY',True,30,90,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',31,3,'BP302T','Environmental Sciences','THEORY',1,'Core','YES','PP',1,NULL,'UNIVERSITY',True,10,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',30,3,'BP303T','Pharmaceutical Microbiology','THEORY',4,'Core','YES','PH',3,1,'UNIVERSITY',True,30,90,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',32,3,'BP303T','Ethics and Universal Human Values','THEORY',1,'Core','YES','PP',1,NULL,'UNIVERSITY',True,10,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',31,3,'BP304T','Pharmaceutical Engineering','THEORY',4,'Core','YES','PH',3,1,'UNIVERSITY',True,30,90,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',33,3,'BP304T','General Pharmacology','THEORY',3,'Core','YES','COLOGY',3,NULL,'UNIVERSITY',True,15,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',32,3,'BP305P','Pharmaceutical Organic Chemistry II','PRACTICAL',2,'Core','YES','PC',4,0,'UNIVERSITY',True,40,240,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',34,3,'BP305T','Heterocyclic Compounds and Stereochemistry','THEORY',3,'Core','YES','PC',3,NULL,'UNIVERSITY',True,15,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',33,3,'BP306P','Physical Pharmaceutics I','PRACTICAL',2,'Core','YES','PH',4,0,'UNIVERSITY',True,40,240,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',35,3,'BP306T','Pharmaceutical Dosage Forms I','THEORY',3,'Core','YES','PH',3,NULL,'UNIVERSITY',True,15,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',34,3,'BP307P','Pharmaceutical Microbiology','PRACTICAL',2,'Core','YES','PH',4,0,'UNIVERSITY',True,40,240,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',36,3,'BP307T','Pharmaceutical Engineering','THEORY',3,'Core','YES','PH',3,NULL,'UNIVERSITY',True,15,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',35,3,'BP308P','Pharmaceutical Engineering','PRACTICAL',2,'Core','YES','PH',4,0,'UNIVERSITY',True,40,240,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',37,3,'BP308T','Pharmaceutical Microbiology','THEORY',3,'Core','YES','PH',3,NULL,'UNIVERSITY',True,15,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',38,3,'BP309P','General Pharmacology','PRACTICAL',2,'Core','YES','COLOGY',4,NULL,'UNIVERSITY',True,10,240,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',39,3,'BP310P','Heterocyclic Compounds and Stereochemistry','PRACTICAL',2,'Core','YES','PC',4,NULL,'UNIVERSITY',True,10,240,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',40,3,'BP311P','Pharmaceutical Dosage Forms I','PRACTICAL',1,'Core','YES','PH',3,NULL,'UNIVERSITY',True,10,180,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',41,3,'BP312P AEC1','Nutraceuticals and Functional Foods','PRACTICAL',1,'AEC','PENDING','PGY',2,NULL,'OTHER',True,10,180,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',42,3,'BP312P AEC2','Food Analysis','PRACTICAL',1,'AEC','PENDING','PC',2,NULL,'OTHER',True,10,180,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',43,3,'BP312P AEC3','Yoga and Life Sciences','PRACTICAL',1,'AEC','PENDING','PP',2,NULL,'OTHER',True,10,180,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',36,4,'BP401T','Pharmaceutical Organic Chemistry III','THEORY',4,'Core','YES','PC',3,1,'UNIVERSITY',True,30,90,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',44,4,'BP401T','Herbal Drug Technology','THEORY',3,'Core','YES','PGY',3,NULL,'UNIVERSITY',True,15,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',37,4,'BP402T','Medicinal Chemistry I','THEORY',4,'Core','YES','PC',3,1,'UNIVERSITY',True,30,90,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',45,4,'BP402T','Medicinal Chemistry','THEORY',3,'Core','YES','PC',3,NULL,'UNIVERSITY',True,15,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',38,4,'BP403T','Physical Pharmaceutics II','THEORY',4,'Core','YES','PH',3,1,'UNIVERSITY',True,30,90,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',46,4,'BP403T','Pharmaceutical Biotechnology','THEORY',3,'Core','YES','PH',3,NULL,'UNIVERSITY',True,15,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',39,4,'BP404T','Pharmacology I','THEORY',4,'Core','YES','COLOGY',3,1,'UNIVERSITY',True,30,90,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',47,4,'BP404T','Social Pharmacy and Public Health','THEORY',2,'Core','YES','PP',2,NULL,'UNIVERSITY',True,10,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',40,4,'BP405T','Pharmacognosy and Phytochemistry I','THEORY',4,'Core','YES','PGY',3,1,'UNIVERSITY',True,30,90,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',48,4,'BP405T','Systemic Pharmacology I','THEORY',3,'Core','YES','COLOGY',3,NULL,'UNIVERSITY',True,15,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',41,4,'BP406P','Medicinal Chemistry I','PRACTICAL',2,'Core','YES','PC',4,0,'UNIVERSITY',True,40,240,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',49,4,'BP406P','Herbal Drug Technology','PRACTICAL',1,'Core','YES','PGY',3,NULL,'UNIVERSITY',True,10,180,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',42,4,'BP407P','Physical Pharmaceutics II','PRACTICAL',2,'Core','YES','PH',4,0,'UNIVERSITY',True,40,240,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',50,4,'BP407P','Medicinal Chemistry','PRACTICAL',1,'Core','YES','PC',3,NULL,'UNIVERSITY',True,10,180,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',43,4,'BP408P','Pharmacology I','PRACTICAL',2,'Core','YES','COLOGY',4,0,'UNIVERSITY',True,40,240,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',51,4,'BP408P','Pharmaceutical Biotechnology','PRACTICAL',1,'Core','YES','PH',3,NULL,'UNIVERSITY',True,10,180,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',44,4,'BP409P','Pharmacognosy and Phytochemistry I','PRACTICAL',2,'Core','YES','PGY',4,0,'UNIVERSITY',True,40,240,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',52,4,'BP409P','Social Pharmacy and Public Health','PRACTICAL',1,'Core','YES','PP',2,NULL,'UNIVERSITY',True,10,180,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',53,4,'BP410P','Systemic Pharmacology I','PRACTICAL',1,'Core','YES','COLOGY',3,NULL,'UNIVERSITY',True,10,180,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',54,4,'BP411I','Internship (Mandatory)','PRACTICAL',4,'Internship','PENDING','PP',8,NULL,'OTHER',False,NULL,NULL,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',45,5,'BP501T','Medicinal Chemistry II','THEORY',4,'Core','YES','PC',3,1,'UNIVERSITY',True,30,90,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',55,5,'BP501T','Biomedicinal Chemistry','THEORY',3,'Core','YES','PC',3,NULL,'UNIVERSITY',True,15,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',46,5,'BP502T','Industrial Pharmacy I','THEORY',4,'Core','YES','PH',3,1,'UNIVERSITY',True,30,90,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',56,5,'BP502T','Industrial Pharmacognosy','THEORY',3,'Core','YES','PGY',3,NULL,'UNIVERSITY',True,15,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',47,5,'BP503T','Pharmacology II','THEORY',4,'Core','YES','COLOGY',3,1,'UNIVERSITY',True,30,90,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',57,5,'BP503T','Innovation and Startup Ecosystem','THEORY',2,'Core','YES','PH',2,NULL,'UNIVERSITY',True,10,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',48,5,'BP504T','Pharmacognosy and Phytochemistry II','THEORY',4,'Core','YES','PGY',3,1,'UNIVERSITY',True,30,90,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',58,5,'BP504T','Pharmaceutical Dosage Form II','THEORY',2,'Core','YES','PH',2,NULL,'UNIVERSITY',True,10,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',49,5,'BP505T','Pharmaceutical Jurisprudence','THEORY',4,'Core','YES','PP',3,1,'UNIVERSITY',True,30,90,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',59,5,'BP505T','Pharmaceutical Quality Assurance','THEORY',3,'Core','YES','PH',3,NULL,'UNIVERSITY',True,15,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',50,5,'BP506P','Industrial Pharmacy I','PRACTICAL',2,'Core','YES','PH',4,0,'UNIVERSITY',True,40,240,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',60,5,'BP506T','Systemic Pharmacology II','THEORY',3,'Core','YES','COLOGY',3,NULL,'UNIVERSITY',True,15,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',51,5,'BP507P','Pharmacology II','PRACTICAL',2,'Core','YES','COLOGY',4,0,'UNIVERSITY',True,40,240,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',61,5,'BP507P','Biomedicinal Chemistry','PRACTICAL',2,'Core','YES','PC',4,NULL,'UNIVERSITY',True,10,240,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',52,5,'BP508P','Pharmacognosy and Phytochemistry II','PRACTICAL',2,'Core','YES','PGY',4,0,'UNIVERSITY',True,40,240,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',62,5,'BP508P','Industrial Pharmacognosy','PRACTICAL',1,'Core','YES','PGY',3,NULL,'UNIVERSITY',True,10,180,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',63,5,'BP509P','Pharmaceutical Dosage Form II','PRACTICAL',1,'Core','YES','PH',3,NULL,'UNIVERSITY',True,10,180,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',64,5,'BP510P','Systemic Pharmacology II','PRACTICAL',2,'Core','YES','COLOGY',4,NULL,'UNIVERSITY',True,10,240,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',53,6,'BP601T','Medicinal Chemistry III','THEORY',4,'Core','YES','PC',3,1,'UNIVERSITY',True,30,90,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',65,6,'BP601T','Advanced Pharmacognosy','THEORY',3,'Core','YES','PGY',3,NULL,'UNIVERSITY',True,15,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',54,6,'BP602T','Pharmacology III','THEORY',4,'Core','YES','COLOGY',3,1,'UNIVERSITY',True,30,90,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',66,6,'BP602T','Biopharmaceutics and Pharmacokinetics','THEORY',3,'Core','YES','PH',3,NULL,'UNIVERSITY',True,15,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',55,6,'BP603T','Herbal Drug Technology','THEORY',4,'Core','YES','PGY',3,1,'UNIVERSITY',True,30,90,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',67,6,'BP603T','Intellectual Property Rights','THEORY',2,'Core','YES','PP',2,NULL,'UNIVERSITY',True,10,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',56,6,'BP604T','Biopharmaceutics and Pharmacokinetics','THEORY',4,'Core','YES','PH',3,1,'UNIVERSITY',True,30,90,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',68,6,'BP604T','AI Applications in Pharmaceutical Sciences','THEORY',2,'Core','YES','PH',2,NULL,'UNIVERSITY',True,10,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',57,6,'BP605T','Pharmaceutical Biotechnology','THEORY',4,'Core','YES','PH',3,1,'UNIVERSITY',True,30,90,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',69,6,'BP605T','Pharmaceutical Analysis','THEORY',3,'Core','YES','PC',3,NULL,'UNIVERSITY',True,15,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',58,6,'BP606T','Quality Assurance','THEORY',4,'Core','YES','PH',3,1,'UNIVERSITY',True,30,90,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',70,6,'BP606T','Pharmaceutical Jurisprudence','THEORY',3,'Core','YES','PP',3,NULL,'UNIVERSITY',True,15,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',59,6,'BP607P','Medicinal Chemistry III','PRACTICAL',2,'Core','YES','PC',4,0,'UNIVERSITY',True,40,240,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',71,6,'BP607T AEC1','Green Chemistry','THEORY',1,'AEC','PENDING','PC',1,NULL,'OTHER',True,10,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',72,6,'BP607T AEC2','Materiovigilance and Hemovigilance','THEORY',1,'AEC','PENDING','PP',1,NULL,'OTHER',True,10,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',73,6,'BP607T AEC3','Scientific Writing','THEORY',1,'AEC','PENDING','PP',1,NULL,'OTHER',True,10,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',74,6,'BP607T AEC4','Drug Store and Business Management','THEORY',1,'AEC','PENDING','PP',1,NULL,'OTHER',True,10,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',75,6,'BP607T AEC5','Career Building in Cultivation of Medicinal Plants','THEORY',1,'AEC','PENDING','PGY',1,NULL,'OTHER',True,10,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',76,6,'BP607T AEC6','Active Pharmaceutical Ingredients and Excipient Sciences','THEORY',1,'AEC','PENDING','PC',1,NULL,'OTHER',True,10,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',60,6,'BP608P','Pharmacology III','PRACTICAL',2,'Core','YES','COLOGY',4,0,'UNIVERSITY',True,40,240,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',77,6,'BP608P','Biopharmaceutics and Pharmacokinetics','PRACTICAL',1,'Core','YES','PH',3,NULL,'UNIVERSITY',True,10,180,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',61,6,'BP609P','Herbal Drug Technology','PRACTICAL',2,'Core','YES','PGY',4,0,'UNIVERSITY',True,40,240,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',78,6,'BP609P','Pharmaceutical Analysis','PRACTICAL',2,'Core','YES','PC',4,NULL,'UNIVERSITY',True,10,240,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',79,6,'BP610P SEC1','Computer-Aided Drug Design','PRACTICAL',1,'SEC','PENDING','PC',2,NULL,'OTHER',True,10,180,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',80,6,'BP610P SEC2','Analytical Method Development and Validation','PRACTICAL',1,'SEC','PENDING','PC',2,NULL,'OTHER',True,10,180,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',81,6,'BP610P SEC3','Principles of Preclinical Studies','PRACTICAL',1,'SEC','PENDING','COLOGY',2,NULL,'OTHER',True,10,180,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',82,6,'BP611P VAC1','Professional Skills','PRACTICAL',1,'VAC','PENDING','PP',2,NULL,'OTHER',True,10,180,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',83,6,'BP611P VAC2','Process Analytical Technology (PAT) and QbD in Formulation Science','PRACTICAL',1,'VAC','PENDING','PH',2,NULL,'OTHER',True,10,180,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',84,6,'BP612I','Internship (Mandatory)','PRACTICAL',4,'Internship','PENDING','PP',8,NULL,'OTHER',False,NULL,NULL,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',62,7,'BP701T','Instrumental Methods of Analysis','THEORY',4,'Core','YES','PC',3,1,'UNIVERSITY',True,30,90,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',85,7,'BP701T','Biostatistics Research Methodology','THEORY',3,'Core','YES','PP',3,NULL,'UNIVERSITY',True,15,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',63,7,'BP702T','Industrial Pharmacy II','THEORY',4,'Core','YES','PH',3,1,'UNIVERSITY',True,30,90,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',86,7,'BP702T','Cosmetics and Cosmeceuticals','THEORY',2,'Core','YES','PH',2,NULL,'UNIVERSITY',True,10,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',64,7,'BP703T','Pharmacy Practice','THEORY',4,'Core','YES','PP',3,1,'UNIVERSITY',True,30,90,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',87,7,'BP703T','AI in Clinical Applications','THEORY',2,'Core','YES','PP',2,NULL,'UNIVERSITY',True,10,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',65,7,'BP704T','Novel Drug Delivery System','THEORY',4,'Core','YES','PH',3,1,'UNIVERSITY',True,30,90,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',88,7,'BP704T','Modern Analytical Techniques','THEORY',3,'Core','YES','PC',3,NULL,'UNIVERSITY',True,15,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',66,7,'BP705P','Instrumental Methods of Analysis','PRACTICAL',2,'Core','YES','PC',4,0,'UNIVERSITY',True,40,240,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',89,7,'BP705T','Pharmacovigilance','THEORY',3,'Core','YES','PP',3,NULL,'UNIVERSITY',True,15,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',67,7,'BP706PS','Practice School','PRACTICAL',6,'Project / Practice school','NO','PP',12,0,'NUE',False,NULL,NULL,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',90,7,'BP706T','Pharmacy Practice','THEORY',3,'Core','YES','PP',3,NULL,'UNIVERSITY',True,15,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',91,7,'BP707T','Regulatory Affairs','THEORY',2,'Core','YES','PH',2,NULL,'UNIVERSITY',True,10,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',92,7,'BP708T AEC1','Current Good Manufacturing Practices (cGMP)','THEORY',1,'AEC','PENDING','PH',1,NULL,'OTHER',True,10,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',93,7,'BP708T AEC2','Pharmaceutical Automation','THEORY',1,'AEC','PENDING','PH',1,NULL,'OTHER',True,10,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',94,7,'BP708T AEC3','Modern Techniques in Cellular Biology','THEORY',1,'AEC','PENDING','COLOGY',1,NULL,'OTHER',True,10,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',95,7,'BP708T AEC4','Medical Devices','THEORY',1,'AEC','PENDING','PP',1,NULL,'OTHER',True,10,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',96,7,'BP708T AEC5','Transformation of Food Waste into Medicinal Products','THEORY',1,'AEC','PENDING','PGY',1,NULL,'OTHER',True,10,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',97,7,'BP708T AEC6','Biosimilars, Vaccines and Macromolecules','THEORY',1,'AEC','PENDING','PH',1,NULL,'OTHER',True,10,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',98,7,'BP709P','Modern Analytical Techniques','PRACTICAL',1,'Core','YES','PC',3,NULL,'UNIVERSITY',True,10,180,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',99,7,'BP710RP','Research Project','PRACTICAL',6,'Research project','PENDING','PP',NULL,NULL,'OTHER',False,NULL,NULL,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',68,8,'BP801T','Biostatistics and Research Methodology','THEORY',4,'Core','YES','PP',3,1,'UNIVERSITY',True,30,90,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',100,8,'BP801T','Ethical Considerations and Translational Applications of AI in Pharmacy','THEORY',2,'Core','YES','PP',2,NULL,'UNIVERSITY',True,10,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',69,8,'BP802T','Social and Preventive Pharmacy','THEORY',4,'Core','YES','PP',3,1,'UNIVERSITY',True,30,90,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',101,8,'BP802T','Clinical Pharmacotherapeutics','THEORY',2,'Core','YES','PP',2,NULL,'UNIVERSITY',True,10,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',70,8,'BP803ET','Pharmaceutical Marketing Management','THEORY',4,'Elective','YES','PP',3,1,'UNIVERSITY',True,30,90,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',102,8,'BP803T','Industrial Pharmacy and Facility Design','THEORY',3,'Core','YES','PH',3,NULL,'UNIVERSITY',True,15,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',71,8,'BP804ET','Pharmaceutical Regulatory Science','THEORY',4,'Elective','YES','PH',3,1,'UNIVERSITY',True,30,90,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',103,8,'BP804T','Pharmaceutical Management','THEORY',2,'Core','YES','PP',2,NULL,'UNIVERSITY',True,10,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',72,8,'BP805ET','Pharmacovigilance','THEORY',4,'Elective','YES','PP',3,1,'UNIVERSITY',True,30,90,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',104,8,'BP805T','Sterile Dosage Forms and Novel Drug Delivery System','THEORY',3,'Core','YES','PH',3,NULL,'UNIVERSITY',True,15,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',73,8,'BP806ET','Quality Control and Standardization of Herbals','THEORY',4,'Elective','YES','PGY',3,1,'UNIVERSITY',True,30,90,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',105,8,'BP806T AEC1','Pharmaceutical Packaging','THEORY',2,'AEC','PENDING','PH',2,NULL,'OTHER',True,10,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',106,8,'BP806T AEC2','Supply Chain Management','THEORY',2,'AEC','PENDING','PP',2,NULL,'OTHER',True,10,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',107,8,'BP806T AEC3','Industrial Safety and Waste Management','THEORY',2,'AEC','PENDING','PH',2,NULL,'OTHER',True,10,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',108,8,'BP806T AEC4','Traditional Healing Practices of India','THEORY',2,'AEC','PENDING','PGY',2,NULL,'OTHER',True,10,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',109,8,'BP806T AEC5','Futuristic Pharma through AR/VR: Pharma 4.0','THEORY',2,'AEC','PENDING','PH',2,NULL,'OTHER',True,10,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',110,8,'BP806T AEC6','Herbal Cosmetics for Industry Perspective','THEORY',2,'AEC','PENDING','PGY',2,NULL,'OTHER',True,10,60,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',74,8,'BP807ET','Computer Aided Drug Design','THEORY',4,'Elective','YES','PC',3,1,'UNIVERSITY',True,30,90,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',111,8,'BP807P','Pharmaceutical Marketing Skills','PRACTICAL',1,'Core','YES','PP',2,NULL,'UNIVERSITY',True,10,180,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',75,8,'BP808ET','Cell and Molecular Biology','THEORY',4,'Elective','YES','COLOGY',3,1,'UNIVERSITY',True,30,90,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',112,8,'BP808P','Sterile Dosage Forms and Novel Drug Delivery System','PRACTICAL',2,'Core','YES','PH',4,NULL,'UNIVERSITY',True,10,240,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',76,8,'BP809ET','Cosmetic Science','THEORY',4,'Elective','YES','PH',3,1,'UNIVERSITY',True,30,90,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',113,8,'BP809P VAC1','Cleaning Validation','PRACTICAL',1,'VAC','PENDING','PH',2,NULL,'OTHER',True,10,180,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',114,8,'BP809P VAC2','Basic Training in Aseptic Handling Techniques','PRACTICAL',1,'VAC','PENDING','PH',2,NULL,'OTHER',True,10,180,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',115,8,'BP809P VAC3','Impurity Profiling','PRACTICAL',1,'VAC','PENDING','PC',2,NULL,'OTHER',True,10,180,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',77,8,'BP810ET','Experimental Pharmacology','THEORY',4,'Elective','YES','COLOGY',3,1,'UNIVERSITY',True,30,90,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('NEW',116,8,'BP810RP','Research Project','PRACTICAL',6,'Research project','PENDING','PP',NULL,NULL,'OTHER',False,NULL,NULL,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',78,8,'BP811ET','Advanced Instrumentation Techniques','THEORY',4,'Elective','YES','PC',3,1,'UNIVERSITY',True,30,90,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',79,8,'BP812ET','Dietary Supplements and Nutraceuticals','THEORY',4,'Elective','YES','PGY',3,1,'UNIVERSITY',True,30,90,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog'),
('OLD',80,8,'BP813PW','Project Work','PRACTICAL',6,'Project / Practice school','NO','PP',12,0,'OTHER',False,NULL,NULL,'IEOBEMS-CATALOG-V1 — Institutionally reviewed curriculum catalog');
do $$ begin
if (select count(*) from reviewed_catalog)<>188 or (select count(*) from ieobems_catalog_review.courses)<>188 or exists(select 1 from reviewed_catalog r full join ieobems_catalog_review.courses c using(scheme,source_row) where r.code is distinct from c.code or r.component is distinct from c.component or r.semester is distinct from c.semester or r.credits is distinct from c.credits or r.title is distinct from c.title or r.source_category is distinct from c.source_category or r.inclusion_status is distinct from c.inclusion_status) then raise exception 'Staging identity mismatch'; end if;
if exists(select 1 from reviewed_catalog r where not exists(select 1 from public.departments d where d.code=r.department_code and d.active) or (r.weekly_hours is null and not (r.code in ('BP710RP','BP810RP') and r.source_category='Research project' and not r.sessional_applicable)) or (r.sessional_applicable and (r.verified_marks is null or r.verified_duration_minutes is null)) or (not r.sessional_applicable and (r.verified_marks is not null or r.verified_duration_minutes is not null))) then raise exception 'Incomplete reviewed configuration'; end if;
end $$;
update ieobems_catalog_review.courses c set department_code=r.department_code,weekly_hours=r.weekly_hours,tutorial_hours=r.tutorial_hours,classification=r.classification,sessional_applicable=r.sessional_applicable,verified_marks=r.verified_marks,verified_duration_minutes=r.verified_duration_minutes,verification_reference=r.verification_reference,review_status='VERIFIED' from reviewed_catalog r where (c.scheme,c.source_row)=(r.scheme,r.source_row);
create or replace function public.activate_subject(p_id uuid,p_reason text) returns void
language plpgsql security definer set search_path='' as $$
declare r public.subjects; scheme text; expected_marks numeric; expected_duration int;
begin
 if not (public.has_role('COE') or public.has_role('ACOE')) then raise exception 'Not authorized' using errcode='42501'; end if;
 if nullif(btrim(p_reason),'') is null then raise exception 'Verification reason required'; end if;
 select * into r from public.subjects where id=p_id for update;
 if not found or r.active then raise exception 'Inactive subject required'; end if;
 select c.code into scheme from public.curricula c join public.programmes p on p.id=c.programme_id where c.id=r.curriculum_id and c.active and p.active;
 if scheme is null or not exists(select 1 from public.departments where id=r.department_id and active) then raise exception 'Active curriculum and department required'; end if;
 if r.sessional_applicable then
 if (r.course_category in ('PROJECT','PRACTICE_SCHOOL','INTERNSHIP') or (scheme<>'NEW' and r.course_category in ('AEC','SEC','VAC'))) then raise exception 'Special course requires separate authorized configuration'; end if;
 if scheme='OLD' and r.component='THEORY' and r.classification in ('UNIVERSITY','NUE') then expected_marks:=30; expected_duration:=case when r.code in ('BP105T','BP106RMT','BP106RBT') then 60 else 90 end;
 elsif scheme='OLD' and r.component='PRACTICAL' then expected_marks:=40; expected_duration:=case when r.code in ('BP111P','BP112RBP','BP210P') then 120 else 240 end;
 elsif scheme='NEW' and r.component='THEORY' then expected_marks:=case when r.credits=4 then 20 when r.credits=3 then 15 when r.credits in (1,2) then 10 end; expected_duration:=60;
 elsif scheme='NEW' and r.component='PRACTICAL' then expected_marks:=10; expected_duration:=case when r.weekly_hours=4 then 240 when r.weekly_hours>0 and r.weekly_hours<4 then 180 end;
 end if;
 if expected_marks is null or expected_duration is null or r.max_marks is distinct from expected_marks or r.duration_minutes is distinct from expected_duration then raise exception 'Unsupported or incorrect sessional configuration'; end if;
 end if;
 update public.subjects set active=true where id=p_id;
 insert into public.audit_logs(actor_id,event_type,entity_id,reason) values(auth.uid(),'SUBJECT_ACTIVATED',p_id,p_reason);
end $$;
insert into public.programmes(code,name,active) values('BPHARM','B. Pharmacy',false);
insert into public.curricula(programme_id,code,version,active) select id,v.code,'CATALOG-V1',false from public.programmes cross join (values('OLD'),('NEW')) v(code) where programmes.code='BPHARM';
insert into public.semesters(curriculum_id,number) select c.id,n from public.curricula c join public.programmes p on p.id=c.programme_id cross join generate_series(1,8) n where p.code='BPHARM' and c.version='CATALOG-V1';
insert into public.subjects(curriculum_id,semester_id,department_id,code,title,component,credits,weekly_hours,classification,course_category,sessional_applicable,max_marks,duration_minutes,inclusion_status,active)
select c.id,s.id,d.id,r.code,r.title,r.component,r.credits,r.weekly_hours,r.classification,
case r.source_category when 'Core' then 'CORE' when 'Elective' then 'ELECTIVE' when 'NUE' then 'OTHER' when 'NUE (alternative)' then 'REMEDIAL' when 'AEC' then 'AEC' when 'SEC' then 'SEC' when 'VAC' then 'VAC' when 'Internship' then 'INTERNSHIP' when 'Research project' then 'PROJECT' when 'Project / Practice school' then case when r.code='BP706PS' then 'PRACTICE_SCHOOL' else 'PROJECT' end end,
r.sessional_applicable,r.verified_marks,r.verified_duration_minutes,r.inclusion_status,false
from ieobems_catalog_review.courses r join public.curricula c on c.code=r.scheme and c.version='CATALOG-V1' join public.programmes p on p.id=c.programme_id and p.code='BPHARM' join public.semesters s on s.curriculum_id=c.id and s.number=r.semester join public.departments d on d.code=r.department_code;
do $$ begin if (select count(*) from public.subjects s join public.curricula c on c.id=s.curriculum_id join public.programmes p on p.id=c.programme_id where p.code='BPHARM' and c.version='CATALOG-V1' and not s.active)<>188 then raise exception 'Import count mismatch'; end if; end $$;

insert into public.audit_logs(actor_id,event_type,entity_id,reason) select auth.uid(),'CATALOG_IMPORTED',id,'IEOBEMS-CATALOG-V1; administrator SQL import; subjects inactive' from public.programmes where code='BPHARM';
commit;

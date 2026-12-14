-- IEOBEMS development only. Administrator review; run once after 002C.
-- Foundation only: no client writes, no real student data.
BEGIN;
CREATE TABLE public.students (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 prn text UNIQUE CHECK (prn IS NULL OR (prn=btrim(prn) AND prn<>'')),
 full_name text NOT NULL CHECK (btrim(full_name)<>''),
 created_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE public.student_enrollments (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 student_id uuid NOT NULL REFERENCES public.students(id),
 cohort_id uuid NOT NULL REFERENCES public.cohorts(id),
 roll_number text NOT NULL CHECK (btrim(roll_number)<>''),
 admission_type text NOT NULL CHECK (admission_type IN ('REGULAR','DSY')),
 status text NOT NULL DEFAULT 'ACTIVE' CHECK (status IN ('ACTIVE','WITHDRAWN')),
 UNIQUE(student_id,cohort_id), UNIQUE(id,cohort_id)
);
CREATE TABLE public.practical_batches (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 cohort_id uuid NOT NULL REFERENCES public.cohorts(id),
 code text NOT NULL CHECK (code=btrim(code) AND code<>''),
 UNIQUE(cohort_id,code), UNIQUE(id,cohort_id)
);
CREATE TABLE public.student_batch_allocations (
 enrollment_id uuid PRIMARY KEY,
 cohort_id uuid NOT NULL,
 batch_id uuid NOT NULL,
 FOREIGN KEY(enrollment_id,cohort_id) REFERENCES public.student_enrollments(id,cohort_id),
 FOREIGN KEY(batch_id,cohort_id) REFERENCES public.practical_batches(id,cohort_id)
);
ALTER TABLE public.course_offerings ADD CONSTRAINT course_offerings_id_cohort_key UNIQUE(id,cohort_id);
CREATE TABLE public.student_subject_eligibility (
 enrollment_id uuid NOT NULL,
 cohort_id uuid NOT NULL,
 offering_id uuid NOT NULL,
 status text NOT NULL CHECK (status IN ('ELIGIBLE','NOT_ELIGIBLE','EXEMPT','WITHDRAWN')),
 reason text NOT NULL CHECK (btrim(reason)<>''),
 PRIMARY KEY(enrollment_id,offering_id),
 FOREIGN KEY(enrollment_id,cohort_id) REFERENCES public.student_enrollments(id,cohort_id),
 FOREIGN KEY(offering_id,cohort_id) REFERENCES public.course_offerings(id,cohort_id)
);
CREATE INDEX student_enrollments_cohort_idx ON public.student_enrollments(cohort_id);
CREATE INDEX student_batch_allocations_batch_idx ON public.student_batch_allocations(batch_id);
CREATE INDEX student_subject_eligibility_offering_idx ON public.student_subject_eligibility(offering_id);
DO $$ DECLARE t text; BEGIN
 FOREACH t IN ARRAY ARRAY['students','student_enrollments','practical_batches','student_batch_allocations','student_subject_eligibility'] LOOP
 EXECUTE format('ALTER TABLE public.%I ENABLE ROW LEVEL SECURITY',t);
 EXECUTE format('REVOKE ALL ON public.%I FROM PUBLIC,anon,authenticated',t);
 EXECUTE format('GRANT SELECT ON public.%I TO authenticated',t);
 EXECUTE format('CREATE POLICY student_read ON public.%I FOR SELECT TO authenticated USING (public.has_role(''PRINCIPAL'') OR public.has_role(''COE'') OR public.has_role(''ACOE'') OR public.has_role(''EC''))',t);
 END LOOP;
END $$;
COMMIT;

-- IEOBEMS development only. Administrator review. Run once after 003.
BEGIN;
CREATE TABLE public.subject_assignments (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 offering_id uuid NOT NULL REFERENCES public.course_offerings(id),
 faculty_id uuid NOT NULL REFERENCES public.profiles(id),
 assigned_by uuid NOT NULL REFERENCES public.profiles(id),
 assigned_at timestamptz NOT NULL DEFAULT now(),
 reason text NOT NULL CHECK (btrim(reason)<>''),
 ended_at timestamptz,
 ended_by uuid REFERENCES public.profiles(id),
 end_reason text,
 CHECK ((ended_at IS NULL AND ended_by IS NULL AND end_reason IS NULL) OR
 (ended_at IS NOT NULL AND ended_at>=assigned_at AND ended_by IS NOT NULL AND end_reason IS NOT NULL AND btrim(end_reason)<>'')),
 UNIQUE(id,offering_id)
);
-- One current subject lead per offering; practical batch instructors are separate.
CREATE UNIQUE INDEX subject_assignments_current ON public.subject_assignments(offering_id) WHERE ended_at IS NULL;
CREATE INDEX subject_assignments_faculty ON public.subject_assignments(faculty_id);
CREATE TABLE public.practical_batch_assignments (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 offering_id uuid NOT NULL,
 cohort_id uuid NOT NULL,
 batch_id uuid NOT NULL,
 faculty_id uuid NOT NULL REFERENCES public.profiles(id),
 assigned_by uuid NOT NULL REFERENCES public.profiles(id),
 assigned_at timestamptz NOT NULL DEFAULT now(),
 reason text NOT NULL CHECK (btrim(reason)<>''),
 ended_at timestamptz,
 ended_by uuid REFERENCES public.profiles(id),
 end_reason text,
 FOREIGN KEY(offering_id,cohort_id) REFERENCES public.course_offerings(id,cohort_id),
 FOREIGN KEY(batch_id,cohort_id) REFERENCES public.practical_batches(id,cohort_id),
 CHECK ((ended_at IS NULL AND ended_by IS NULL AND end_reason IS NULL) OR
 (ended_at IS NOT NULL AND ended_at>=assigned_at AND ended_by IS NOT NULL AND end_reason IS NOT NULL AND btrim(end_reason)<>''))
);
CREATE UNIQUE INDEX practical_batch_assignments_current ON public.practical_batch_assignments(offering_id,batch_id) WHERE ended_at IS NULL;
CREATE INDEX practical_batch_assignments_faculty ON public.practical_batch_assignments(faculty_id);
-- Fail closed until controlled operations and scoped access are installed.
ALTER TABLE public.subject_assignments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.practical_batch_assignments ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.subject_assignments,public.practical_batch_assignments FROM PUBLIC,anon,authenticated;
COMMIT;

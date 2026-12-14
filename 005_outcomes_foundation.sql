-- IEOBEMS development only. Administrator review. Run once after 004.
BEGIN;
CREATE TABLE public.programme_outcomes (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 curriculum_id uuid NOT NULL REFERENCES public.curricula(id),
 code text NOT NULL CHECK (code ~ '^PO[1-9][0-9]*$'),
 version integer NOT NULL CHECK (version>0),
 statement text NOT NULL CHECK (btrim(statement)<>''),
 UNIQUE(curriculum_id,code,version), UNIQUE(id,curriculum_id)
);
CREATE TABLE public.programme_specific_outcomes (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 curriculum_id uuid NOT NULL REFERENCES public.curricula(id),
 code text NOT NULL CHECK (code ~ '^PSO[1-9][0-9]*$'),
 version integer NOT NULL CHECK (version>0),
 statement text NOT NULL CHECK (btrim(statement)<>''),
 UNIQUE(curriculum_id,code,version), UNIQUE(id,curriculum_id)
);
ALTER TABLE public.course_offerings ADD CONSTRAINT offering_id_curriculum_unique UNIQUE(id,curriculum_id);
CREATE TABLE public.co_versions (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 offering_id uuid NOT NULL,
 curriculum_id uuid NOT NULL,
 version integer NOT NULL CHECK(version>0),
 status text NOT NULL DEFAULT 'DRAFT' CHECK(status IN ('DRAFT','SUBMITTED','RETURNED','APPROVED','SUPERSEDED')),
 created_by uuid NOT NULL REFERENCES public.profiles(id),
 created_at timestamptz NOT NULL DEFAULT now(),
 approved_by uuid REFERENCES public.profiles(id),
 approved_at timestamptz,
 FOREIGN KEY(offering_id,curriculum_id) REFERENCES public.course_offerings(id,curriculum_id),
 UNIQUE(offering_id,version), UNIQUE(id,curriculum_id),
 CHECK ((status IN ('APPROVED','SUPERSEDED') AND approved_by IS NOT NULL AND approved_at IS NOT NULL AND approved_by<>created_by) OR (status NOT IN ('APPROVED','SUPERSEDED') AND approved_by IS NULL AND approved_at IS NULL))
);
CREATE UNIQUE INDEX co_versions_current_approved ON public.co_versions(offering_id) WHERE status='APPROVED';
CREATE UNIQUE INDEX co_versions_working ON public.co_versions(offering_id) WHERE status IN ('DRAFT','SUBMITTED','RETURNED');
CREATE TABLE public.course_outcomes (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 co_version_id uuid NOT NULL,
 curriculum_id uuid NOT NULL,
 code text NOT NULL CHECK(code ~ '^CO[1-9][0-9]*$'),
 statement text NOT NULL CHECK(btrim(statement)<>''),
 FOREIGN KEY(co_version_id,curriculum_id) REFERENCES public.co_versions(id,curriculum_id),
 UNIQUE(co_version_id,code), UNIQUE(id,curriculum_id)
);
CREATE TABLE public.co_outcome_mappings (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 co_id uuid NOT NULL,
 curriculum_id uuid NOT NULL,
 po_id uuid,
 pso_id uuid,
 strength smallint NOT NULL CHECK(strength BETWEEN 0 AND 3),
 CHECK ((po_id IS NOT NULL) <> (pso_id IS NOT NULL)),
 FOREIGN KEY(co_id,curriculum_id) REFERENCES public.course_outcomes(id,curriculum_id),
 FOREIGN KEY(po_id,curriculum_id) REFERENCES public.programme_outcomes(id,curriculum_id),
 FOREIGN KEY(pso_id,curriculum_id) REFERENCES public.programme_specific_outcomes(id,curriculum_id),
 UNIQUE(co_id,po_id), UNIQUE(co_id,pso_id)
);
-- No row means unmapped; explicit zero is retained separately.
DO $$ DECLARE t text; BEGIN
 FOREACH t IN ARRAY ARRAY['programme_outcomes','programme_specific_outcomes','co_versions','course_outcomes','co_outcome_mappings'] LOOP
 EXECUTE format('ALTER TABLE public.%I ENABLE ROW LEVEL SECURITY',t);
 EXECUTE format('REVOKE ALL ON TABLE public.%I FROM PUBLIC, anon, authenticated',t);
 END LOOP;
END $$;
COMMIT;

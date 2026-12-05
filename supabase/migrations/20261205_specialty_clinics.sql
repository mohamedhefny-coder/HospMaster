-- Add bariatric surgery, internal medicine, and nutrition clinics.
-- Run after 20261205_named_service_workspaces.sql.

alter table public.service_access
  drop constraint if exists service_access_service_check;

alter table public.service_access
  add constraint service_access_service_check check (
    service in (
      'general_surgery',
      'oncology_surgery',
      'pediatric_surgery',
      'neurosurgery',
      'orthopedic_surgery',
      'urology_surgery',
      'vascular_surgery',
      'cardiothoracic_surgery',
      'plastic_surgery',
      'ent_surgery',
      'ophthalmology_surgery',
      'maxillofacial_surgery',
      'obgyn_clinic',
      'pediatrics_clinic',
      'bariatric_surgery_clinic',
      'internal_medicine_clinic',
      'nutrition_clinic',
      'other_waiting_lists'
    )
    or service ~ '^surgery_department_[0-9a-fA-F-]{36}$'
  );

insert into public.service_workspaces (service, is_legacy, display_name)
select clinic.service, true, clinic.display_name
from (
  values
    ('bariatric_surgery_clinic', 'عيادة جراحات السمنة'),
    ('internal_medicine_clinic', 'عيادة الباطنة'),
    ('nutrition_clinic', 'عيادة التغذية')
) as clinic(service, display_name)
where not exists (
  select 1
  from public.service_workspaces workspace
  where workspace.service = clinic.service
    and workspace.is_legacy
);

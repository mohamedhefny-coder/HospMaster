-- Add plastic surgery, cardiovascular, dermatology, and neurosurgery clinics.
-- Run after 20261209_clinic_patients.sql.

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
      'plastic_surgery_clinic',
      'cardiovascular_clinic',
      'vascular_surgery_clinic',
      'dermatology_clinic',
      'neurosurgery_clinic',
      'other_waiting_lists'
    )
    or service ~ '^surgery_department_[0-9a-fA-F-]{36}$'
  );

insert into public.service_workspaces (service, is_legacy, display_name)
select clinic.service, true, clinic.display_name
from (
  values
    ('plastic_surgery_clinic', 'عيادة جراحة التجميل'),
    ('cardiovascular_clinic', 'عيادة القلب والأوعية الدموية'),
    ('vascular_surgery_clinic', 'عيادة جراحة الأوعية الدموية'),
    ('dermatology_clinic', 'عيادة الجلدية'),
    ('neurosurgery_clinic', 'عيادة جراحة المخ والأعصاب')
) as clinic(service, display_name)
where not exists (
  select 1
  from public.service_workspaces workspace
  where workspace.service = clinic.service
    and workspace.is_legacy
);

alter table public.clinic_patients
  drop constraint if exists clinic_patients_service_check;

alter table public.clinic_patients
  add constraint clinic_patients_service_check check (
    service in (
      'pediatrics_clinic',
      'bariatric_surgery_clinic',
      'internal_medicine_clinic',
      'nutrition_clinic',
      'plastic_surgery_clinic',
      'cardiovascular_clinic',
      'vascular_surgery_clinic',
      'dermatology_clinic',
      'neurosurgery_clinic'
    )
  );

notify pgrst, 'reload schema';

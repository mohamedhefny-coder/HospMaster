-- Add vascular surgery clinic service for existing and new workspaces.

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
select 'vascular_surgery_clinic', true, 'عيادة جراحة الأوعية الدموية'
where not exists (
  select 1
  from public.service_workspaces workspace
  where workspace.service = 'vascular_surgery_clinic'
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

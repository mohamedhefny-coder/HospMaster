-- Allow pediatric complaints, diagnoses, formula choices, and medical-history
-- suggestions to use the shared workspace-scoped custom_field_options table.
-- Run after 20261203_service_workspaces.sql and the clinic-patient migrations.

alter table public.custom_field_options
  drop constraint if exists custom_field_options_service_check;

alter table public.custom_field_options
  add constraint custom_field_options_service_check
  check (
    service in (
      'general_surgery',
      'oncology_surgery',
      'obgyn_clinic',
      'pediatrics_clinic',
      'bariatric_surgery_clinic',
      'internal_medicine_clinic',
      'nutrition_clinic',
      'plastic_surgery_clinic',
      'cardiovascular_clinic',
      'dermatology_clinic',
      'neurosurgery_clinic'
    )
    or service ~ '^surgery_department_[0-9a-fA-F-]{36}$'
  );

notify pgrst, 'reload schema';

-- Private before/after photos for plastic surgery clinic patients.
-- Run after 20261209_add_clinic_specialties.sql.

insert into storage.buckets (id, name, public)
values (
  'plastic_surgery_patient_images',
  'plastic_surgery_patient_images',
  false
)
on conflict (id) do nothing;

drop policy if exists "plastic_surgery_patient_images_all"
  on storage.objects;
create policy "plastic_surgery_patient_images_all"
  on storage.objects
  for all to authenticated
  using (
    bucket_id = 'plastic_surgery_patient_images'
    and (storage.foldername(name))[1] = 'workspaces'
    and public.has_service_workspace(
      'plastic_surgery_clinic',
      public.safe_workspace_uuid((storage.foldername(name))[2])
    )
  )
  with check (
    bucket_id = 'plastic_surgery_patient_images'
    and (storage.foldername(name))[1] = 'workspaces'
    and public.has_service_workspace(
      'plastic_surgery_clinic',
      public.safe_workspace_uuid((storage.foldername(name))[2])
    )
  );

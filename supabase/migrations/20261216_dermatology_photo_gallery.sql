-- Private before/after photos for dermatology clinic patients.
-- Run after 20261209_plastic_surgery_photo_gallery.sql.

insert into storage.buckets (id, name, public)
values (
  'dermatology_patient_images',
  'dermatology_patient_images',
  false
)
on conflict (id) do nothing;

drop policy if exists "dermatology_patient_images_all"
  on storage.objects;
create policy "dermatology_patient_images_all"
  on storage.objects
  for all to authenticated
  using (
    bucket_id = 'dermatology_patient_images'
    and (storage.foldername(name))[1] = 'workspaces'
    and public.has_service_workspace(
      'dermatology_clinic',
      public.safe_workspace_uuid((storage.foldername(name))[2])
    )
  )
  with check (
    bucket_id = 'dermatology_patient_images'
    and (storage.foldername(name))[1] = 'workspaces'
    and public.has_service_workspace(
      'dermatology_clinic',
      public.safe_workspace_uuid((storage.foldername(name))[2])
    )
  );

-- Private vascular surgery clinic attachments and before/after photos.

insert into storage.buckets (id, name, public)
values (
  'vascular_surgery_patient_images',
  'vascular_surgery_patient_images',
  false
)
on conflict (id) do nothing;

drop policy if exists "vascular_surgery_patient_images_all"
  on storage.objects;

create policy "vascular_surgery_patient_images_all"
  on storage.objects
  for all to authenticated
  using (
    bucket_id = 'vascular_surgery_patient_images'
    and (storage.foldername(name))[1] = 'workspaces'
    and public.has_service_workspace(
      'vascular_surgery_clinic',
      public.safe_workspace_uuid((storage.foldername(name))[2])
    )
  )
  with check (
    bucket_id = 'vascular_surgery_patient_images'
    and (storage.foldername(name))[1] = 'workspaces'
    and public.has_service_workspace(
      'vascular_surgery_clinic',
      public.safe_workspace_uuid((storage.foldername(name))[2])
    )
  );

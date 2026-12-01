-- Photos attached to OB/GYN patient files.
-- Run after 20261129_obgyn_patients.sql.

alter table public.obgyn_patients
  add column if not exists images jsonb not null default '[]'::jsonb;

grant update (images) on public.obgyn_patients to authenticated;

drop policy if exists "obgyn_patients_update_images" on public.obgyn_patients;
create policy "obgyn_patients_update_images" on public.obgyn_patients
  for update to authenticated
  using (public.has_service('obgyn_clinic'))
  with check (public.has_service('obgyn_clinic'));

insert into storage.buckets (id, name, public)
values ('obgyn_patient_images', 'obgyn_patient_images', false)
on conflict (id) do nothing;

drop policy if exists "obgyn_patient_images_all" on storage.objects;
create policy "obgyn_patient_images_all" on storage.objects
  for all to authenticated
  using (
    bucket_id = 'obgyn_patient_images'
    and public.has_service('obgyn_clinic')
  )
  with check (
    bucket_id = 'obgyn_patient_images'
    and public.has_service('obgyn_clinic')
  );

notify pgrst, 'reload schema';

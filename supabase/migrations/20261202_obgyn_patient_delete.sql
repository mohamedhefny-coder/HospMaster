-- Allow deleting OB/GYN patient files (visits and ultrasounds cascade).
-- Run after 20261129_obgyn_patients.sql.

grant delete on public.obgyn_patients to authenticated;

drop policy if exists "obgyn_patients_delete" on public.obgyn_patients;
create policy "obgyn_patients_delete" on public.obgyn_patients
  for delete to authenticated
  using (public.has_service('obgyn_clinic'));

notify pgrst, 'reload schema';

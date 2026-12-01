-- Allow OB/GYN subscribers to share their own complaint options.
-- Run after 20261127_custom_field_options.sql and 20261118_service_access.sql.

drop policy if exists "custom_field_options_select"
  on public.custom_field_options;
drop policy if exists "custom_field_options_insert"
  on public.custom_field_options;

create policy "custom_field_options_select"
  on public.custom_field_options
  for select to authenticated
  using (
    (
      left(field, 6) = 'obgyn_'
      and public.has_service('obgyn_clinic')
    )
    or (
      left(field, 6) <> 'obgyn_'
      and (
        public.has_service('general_surgery')
        or public.has_service('oncology_surgery')
      )
    )
  );

create policy "custom_field_options_insert"
  on public.custom_field_options
  for insert to authenticated
  with check (
    (
      left(field, 6) = 'obgyn_'
      and public.has_service('obgyn_clinic')
    )
    or (
      left(field, 6) <> 'obgyn_'
      and (
        public.has_service('general_surgery')
        or public.has_service('oncology_surgery')
      )
    )
  );

notify pgrst, 'reload schema';

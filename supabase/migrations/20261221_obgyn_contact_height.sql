-- WhatsApp is nullable so existing records continue to use their phone number.
alter table public.obgyn_patients
  add column if not exists whatsapp text,
  add column if not exists height text not null default '';

notify pgrst, 'reload schema';

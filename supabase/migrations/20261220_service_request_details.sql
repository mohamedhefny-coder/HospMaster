-- Requester name typed on the request form and the admin's reply
-- ("contact us to activate your subscription").
alter table public.service_access
  add column if not exists requester_name text,
  add column if not exists admin_reply text,
  add column if not exists replied_at timestamptz;

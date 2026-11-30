-- WhatsApp number verification for the business registration wizard.
--
-- The `whatsapp-otp` Edge Function (service role) is the only writer of
-- `whatsapp_verifications`: it stores a SHA-256 hash of each 6-digit code,
-- counts failed attempts and stamps `verified_at` on success. Clients have
-- no policies on the table, so codes can never be read from the app.
--
-- `businesses.whatsapp_verified` is computed by a trigger: it is true only
-- when the owner verified that exact number in the last 24 hours, and it
-- cannot be set to true directly from the client.

create table if not exists public.whatsapp_verifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  phone text not null,
  code_hash text not null,
  attempts smallint not null default 0,
  expires_at timestamptz not null,
  verified_at timestamptz,
  created_at timestamptz not null default now()
);

create index if not exists whatsapp_verifications_user_phone_idx
  on public.whatsapp_verifications (user_id, phone, created_at desc);

alter table public.whatsapp_verifications enable row level security;

alter table public.businesses
  add column if not exists whatsapp_verified boolean not null default false;

create or replace function public.set_business_whatsapp_verified()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  -- Unchanged number keeps its previous flag (and blocks forging it).
  if tg_op = 'UPDATE' and new.whatsapp is not distinct from old.whatsapp then
    new.whatsapp_verified := old.whatsapp_verified;
    return new;
  end if;

  new.whatsapp_verified := new.whatsapp is not null and exists (
    select 1
    from public.whatsapp_verifications v
    where v.user_id = new.owner_id
      and v.phone = new.whatsapp
      and v.verified_at is not null
      and v.verified_at > now() - interval '24 hours'
  );
  return new;
end;
$$;

drop trigger if exists businesses_whatsapp_verified on public.businesses;
create trigger businesses_whatsapp_verified
  before insert or update of whatsapp, whatsapp_verified on public.businesses
  for each row execute function public.set_business_whatsapp_verified();

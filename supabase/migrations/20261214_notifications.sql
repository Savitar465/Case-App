-- In-app notifications and trigger when a business creates an offer.
--
--   * public.notifications      – per-user notification rows
--   * trg_notify_new_offer      – after insert on public.offers, notifies all
--                                 users who follow / favorited the business
--                                 (public.business_follows) and have
--                                 public.users.notify_new_offers = true.
--   * Supabase Realtime         – enabled on public.notifications so the app
--                                 receives new notifications live.
--
-- Safe to re-run.

-- ── Table ────────────────────────────────────────────────────────────────
create table if not exists public.notifications (
  id          uuid        primary key default gen_random_uuid(),
  user_id     uuid        not null references auth.users (id) on delete cascade,
  business_id uuid        references public.businesses (id) on delete cascade,
  offer_id    uuid        references public.offers (id) on delete cascade,
  type        text        not null default 'new_offer',
  title       text        not null,
  body        text        not null,
  is_read     boolean     not null default false,
  created_at  timestamptz not null default now()
);

-- If `public.notifications` already existed without defaults or `offer_id`:
alter table public.notifications alter column id set default gen_random_uuid();
alter table public.notifications alter column is_read set default false;
alter table public.notifications alter column created_at set default now();
alter table public.notifications
  add column if not exists offer_id uuid references public.offers (id) on delete cascade;

do $$
begin
  if exists (
    select 1
    from information_schema.columns
    where table_schema = 'public'
      and table_name = 'notifications'
      and column_name = 'created_by'
  ) then
    alter table public.notifications alter column created_by drop not null;
  end if;
end;
$$;

create index if not exists notifications_user_created_idx
  on public.notifications (user_id, created_at desc);

create index if not exists notifications_user_unread_idx
  on public.notifications (user_id, is_read)
  where is_read = false;

-- ── Row level security ───────────────────────────────────────────────────
alter table public.notifications enable row level security;

drop policy if exists notifications_select_own on public.notifications;
create policy notifications_select_own
  on public.notifications for select
  to authenticated
  using (auth.uid() = user_id);

drop policy if exists notifications_update_own on public.notifications;
create policy notifications_update_own
  on public.notifications for update
  to authenticated
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

drop policy if exists notifications_delete_own on public.notifications;
create policy notifications_delete_own
  on public.notifications for delete
  to authenticated
  using (auth.uid() = user_id);

-- ── Trigger: notify followers / favoriters when an offer is created ──────
create or replace function public.notify_followers_on_new_offer()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_business_name text;
  v_owner_id      uuid;
begin
  -- Only notify for active offers.
  if new.is_active is distinct from true then
    return null;
  end if;

  select b.name, b.owner_id
    into v_business_name, v_owner_id
    from public.businesses b
   where b.id = new.business_id;

  if v_business_name is null then
    return null;
  end if;

  insert into public.notifications (
    user_id,
    business_id,
    offer_id,
    type,
    title,
    body
  )
  select
    bf.user_id,
    new.business_id,
    new.id,
    'new_offer',
    'Nueva oferta en ' || v_business_name,
    new.title
  from public.business_follows bf
  left join public.users u on u.id = bf.user_id
  where bf.business_id = new.business_id
    and bf.user_id is distinct from v_owner_id
    and coalesce(u.notify_new_offers, true) = true;

  return null;
end;
$$;

drop trigger if exists trg_notify_new_offer on public.offers;
create trigger trg_notify_new_offer
  after insert on public.offers
  for each row
  execute function public.notify_followers_on_new_offer();

-- ── Realtime ─────────────────────────────────────────────────────────────
do $$
begin
  if not exists (
    select 1
    from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'notifications'
  ) then
    alter publication supabase_realtime add table public.notifications;
  end if;
end;
$$;

notify pgrst, 'reload schema';

-- Add configurable product/service limits per plan and enforce them on insert.
-- Safe to re-run.

-- 1) Add max_items column to public.plans so limits can be updated in DB
--    without releasing a new app version.
alter table public.plans
  add column if not exists max_items integer;

-- Backfill known plans only when max_items is still null.
update public.plans
set max_items = case
  when lower(name) like '%premium%' or lower(name) like '%anual%' then 40
  when lower(name) like '%pro%' or lower(name) like '%trimestral%' or lower(name) like '%mensual%' then 30
  when price <= 0 or lower(name) like '%basico%' or lower(name) like '%básico%' then 10
  else 10
end
where max_items is null;

-- 2) Enforce the user's plan item limit when inserting into public.items.
create or replace function public.enforce_user_plan_item_limit()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_owner_id uuid;
  v_max_items integer;
  v_current_count integer;
begin
  select b.owner_id
    into v_owner_id
  from public.businesses b
  where b.id = new.business_id
    and b.status <> 'deleted';

  if v_owner_id is null then
    return new;
  end if;

  -- Active paid subscription for this user (if any).
  select p.max_items
    into v_max_items
  from public.pro_subscriptions s
  join public.plans p on p.id = s.plan_id
  where s.user_id = v_owner_id
    and s.status = 'active'
    and s.end_date > now()
  order by s.created_at desc
  limit 1;

  -- Fallback to free plan configured in public.plans, or 10.
  if v_max_items is null then
    select p.max_items
      into v_max_items
    from public.plans p
    where p.is_active = true
      and p.price <= 0
    order by p.price asc
    limit 1;
  end if;

  v_max_items := coalesce(v_max_items, 10);

  select count(*)
    into v_current_count
  from public.items i
  join public.businesses b on b.id = i.business_id
  where b.owner_id = v_owner_id
    and b.status <> 'deleted';

  if v_current_count >= v_max_items then
    raise exception 'PLAN_ITEM_LIMIT_REACHED: Tu plan permite hasta % productos o servicios.', v_max_items
      using errcode = 'P0001';
  end if;

  return new;
end;
$$;

drop trigger if exists trg_enforce_user_plan_item_limit on public.items;
create trigger trg_enforce_user_plan_item_limit
  before insert on public.items
  for each row
  execute function public.enforce_user_plan_item_limit();

notify pgrst, 'reload schema';

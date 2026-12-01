-- Promotion types for the owner "Crear oferta" flow.
--
--   * offers.promo_type: flash | discount | quantity | combo
--       - flash:    per-item price for a limited window (start/end_time,
--                   repeat_days), discount_type 'fixed_amount'.
--       - discount: per-item 'percentage' or 'fixed_amount' discount.
--       - quantity: "lleva N paga M"; buy_quantity/pay_quantity, stored as an
--                   equivalent per-unit 'percentage' so older views still
--                   render a sensible badge.
--       - combo:    one row (item_id null) priced at combo_price;
--                   discount_value = regular total − combo_price. Its items
--                   live in offer_items.
--   * offers.id gets a default so inserts without an id work.
-- Safe to re-run.

alter table public.offers
  alter column id set default gen_random_uuid();

alter table public.offers
  add column if not exists promo_type varchar(16) not null default 'flash',
  add column if not exists buy_quantity smallint,
  add column if not exists pay_quantity smallint,
  add column if not exists combo_price numeric;

-- Existing rows without a daily window are plain discounts, not flash.
update public.offers
   set promo_type = 'discount'
 where promo_type = 'flash' and end_time is null;

alter table public.offers drop constraint if exists offers_promo_type_check;
alter table public.offers add constraint offers_promo_type_check
  check (promo_type in ('flash', 'discount', 'quantity', 'combo'));

alter table public.offers drop constraint if exists offers_quantity_check;
alter table public.offers add constraint offers_quantity_check
  check (
    promo_type <> 'quantity'
    or (pay_quantity >= 1 and buy_quantity > pay_quantity)
  );

-- ── Items of a combo ─────────────────────────────────────────────────────
create table if not exists public.offer_items (
  offer_id uuid not null references public.offers (id) on delete cascade,
  item_id uuid not null references public.items (id) on delete cascade,
  quantity smallint not null default 1 check (quantity >= 1),
  primary key (offer_id, item_id)
);

create index if not exists offer_items_item_id_idx
  on public.offer_items (item_id);

alter table public.offer_items enable row level security;

drop policy if exists offer_items_select_all on public.offer_items;
create policy offer_items_select_all on public.offer_items for select
  using (true);

drop policy if exists offer_items_write_owner on public.offer_items;
create policy offer_items_write_owner on public.offer_items for all
  using (
    exists (
      select 1 from public.offers o
       where o.id = offer_id and public.owns_business(o.business_id)
    )
  )
  with check (
    public.owns_item(item_id)
    and exists (
      select 1 from public.offers o
       where o.id = offer_id and public.owns_business(o.business_id)
    )
  );

notify pgrst, 'reload schema';

-- WasteWise: allow missing expiry dates and store suggestion inputs.
-- Safe to run on a project that already has the original food_items table.
begin;

alter table public.food_items
  alter column expiry_date drop not null;

alter table public.food_items
  add column if not exists expiry_mode text not null default 'package';

alter table public.food_items
  add column if not exists purchased_on date;

alter table public.food_items
  add column if not exists item_state text not null default 'whole';

comment on column public.food_items.expiry_date is
  'Optional package or suggested use-by date; null means the date is unknown.';
comment on column public.food_items.expiry_mode is
  'Whether the date came from a package, a WasteWise suggestion, or is unknown.';
comment on column public.food_items.purchased_on is
  'Purchase or preparation date used as the anchor for a suggested date.';
comment on column public.food_items.item_state is
  'Whole/unopened, opened/cut, raw, or cooked/leftovers.';

commit;

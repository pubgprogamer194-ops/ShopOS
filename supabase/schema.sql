-- ShopOS cloud schema
-- Run once in Supabase → SQL editor (or via the integration's SQL tool).
-- The app works fully offline; this schema adds Google sign-in, a shared team
-- room and cross-device sync.

create extension if not exists pgcrypto;

-- ---------------------------------------------------------------- membership
create table if not exists public.shopos_members (
  shop_id    text        not null,
  user_id    uuid        not null references auth.users (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (shop_id, user_id)
);

alter table public.shopos_members enable row level security;

drop policy if exists "members can see their shops" on public.shopos_members;
create policy "members can see their shops" on public.shopos_members
  for select to authenticated
  using (user_id = auth.uid());

-- A signed-in device claims the first shop it sees; everyone else joins it.
create or replace function public.shopos_join(p_shop text)
returns text
language plpgsql
security definer
set search_path = public
as $$
declare
  existing text;
begin
  if auth.uid() is null then
    raise exception 'sign in first';
  end if;

  select shop_id into existing
  from public.shopos_members
  where user_id = auth.uid()
  order by created_at
  limit 1;

  if existing is not null then
    return existing;
  end if;

  insert into public.shopos_members (shop_id, user_id)
  values (coalesce(nullif(p_shop, ''), 'main-shop'), auth.uid())
  on conflict do nothing;

  return coalesce(nullif(p_shop, ''), 'main-shop');
end;
$$;

grant execute on function public.shopos_join(text) to authenticated;

-- --------------------------------------------------------------------- tables
create table if not exists public.shopos_products (
  id         text primary key,
  shop_id    text        not null,
  name       text        not null,
  barcode    text        default '',
  serial     text        default '',
  price      numeric     not null default 0,
  cost       numeric     not null default 0,
  stock      integer     not null default 0,
  category   text        default 'General',
  reorder_at integer     not null default 3,
  created_at timestamptz not null default now()
);

create table if not exists public.shopos_receipts (
  id           text primary key,
  shop_id      text        not null,
  number       text        not null,
  total        numeric     not null default 0,
  items        jsonb       not null default '[]'::jsonb,
  method       text        default 'cash',
  cashier_name text        default '',
  refunded     boolean     not null default false,
  created_at   timestamptz not null default now()
);

create table if not exists public.shopos_expenses (
  id         text primary key,
  shop_id    text        not null,
  title      text        not null,
  amount     numeric     not null default 0,
  category   text        default 'misc',
  note       text        default '',
  by_name    text        default '',
  created_at timestamptz not null default now()
);

create table if not exists public.shopos_messages (
  id          text primary key,
  shop_id     text        not null,
  author_id   text        not null,
  author_name text        not null default '',
  kind        integer     not null default 0,
  text        text        default '',
  media_path  text        default '',
  seconds     integer     not null default 0,
  created_at  timestamptz not null default now()
);

create index if not exists shopos_products_shop_idx  on public.shopos_products (shop_id);
create index if not exists shopos_receipts_shop_idx  on public.shopos_receipts (shop_id, created_at desc);
create index if not exists shopos_expenses_shop_idx  on public.shopos_expenses (shop_id, created_at desc);
create index if not exists shopos_messages_shop_idx  on public.shopos_messages (shop_id, created_at);

-- ------------------------------------------------------------------------ RLS
alter table public.shopos_products enable row level security;
alter table public.shopos_receipts enable row level security;
alter table public.shopos_expenses enable row level security;
alter table public.shopos_messages enable row level security;

drop policy if exists "shop access" on public.shopos_products;
create policy "shop access" on public.shopos_products
  for all to authenticated
  using (shop_id in (select shop_id from public.shopos_members where user_id = auth.uid()))
  with check (shop_id in (select shop_id from public.shopos_members where user_id = auth.uid()));

drop policy if exists "shop access" on public.shopos_receipts;
create policy "shop access" on public.shopos_receipts
  for all to authenticated
  using (shop_id in (select shop_id from public.shopos_members where user_id = auth.uid()))
  with check (shop_id in (select shop_id from public.shopos_members where user_id = auth.uid()));

drop policy if exists "shop access" on public.shopos_expenses;
create policy "shop access" on public.shopos_expenses
  for all to authenticated
  using (shop_id in (select shop_id from public.shopos_members where user_id = auth.uid()))
  with check (shop_id in (select shop_id from public.shopos_members where user_id = auth.uid()));

drop policy if exists "shop access" on public.shopos_messages;
create policy "shop access" on public.shopos_messages
  for all to authenticated
  using (shop_id in (select shop_id from public.shopos_members where user_id = auth.uid()))
  with check (shop_id in (select shop_id from public.shopos_members where user_id = auth.uid()));

-- -------------------------------------------------------------------- storage
insert into storage.buckets (id, name, public)
values ('shopos-media', 'shopos-media', true)
on conflict (id) do nothing;

drop policy if exists "shopos media read" on storage.objects;
create policy "shopos media read" on storage.objects
  for select using (bucket_id = 'shopos-media');

drop policy if exists "shopos media write" on storage.objects;
create policy "shopos media write" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'shopos-media');

-- ------------------------------------------------------------------- realtime
do $$
begin
  alter publication supabase_realtime add table public.shopos_messages;
exception
  when duplicate_object then null;
  when undefined_object then null;
end $$;

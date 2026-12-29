-- SmartBite database: all tables, checks, triggers and security rules.
--
-- How security works here, in two layers:
--   1. GRANT says which actions a role may try on a table.
--   2. Row Level Security (RLS) policies say which rows it may touch.
-- Roles: anon = guest, authenticated = logged-in user (including admins).


-- ============================================================
-- 1. Setup
-- ============================================================

-- PostGIS gives us map points and distances for "near me".
-- It lives in its own schema so its tables do not mix with ours.
create schema if not exists extensions;
create extension if not exists postgis with schema extensions;

-- Helper functions live here. Supabase does not expose this schema in its API.
create schema if not exists private;


-- ============================================================
-- 2. Tables
-- ============================================================

-- One row per account. Email and password stay in auth.users only.
create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  full_name text not null default '' check (char_length(full_name) <= 100),
  role text not null default 'user' check (role in ('user', 'admin')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.restaurants (
  id uuid primary key default gen_random_uuid(),
  name text not null check (char_length(trim(name)) between 1 and 120),
  description text,
  -- The four browse categories in the app
  category text not null
    check (category in ('desi', 'fast_food', 'continental', 'coffee_shop')),
  -- More detail for search, for example {Mughlai, BBQ}
  cuisines text[] not null default '{}',
  area text not null check (char_length(trim(area)) > 0), -- for example Gulberg
  address text,
  phone text check (phone ~ '^\+?[0-9 ()-]{7,20}$'),
  -- Map point. Longitude comes first: POINT(74.35 31.52)
  location extensions.geography (point, 4326),
  -- For example {"mon": {"open": "12:00", "close": "23:30"}}
  opening_hours jsonb not null default '{}'
    check (jsonb_typeof(opening_hours) = 'object'),
  cover_image_url text,
  status text not null default 'draft' check (status in ('draft', 'published')),
  availability_status text not null default 'open' check (
    availability_status in ('open', 'temporarily_closed', 'permanently_closed')
  ),
  availability_updated_at timestamptz not null default now(), -- set by a trigger
  is_sample boolean not null default false, -- true = demo data, shown with a label
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Order and booking links. A restaurant can have several.
create table public.restaurant_links (
  id uuid primary key default gen_random_uuid(),
  restaurant_id uuid not null references public.restaurants (id) on delete cascade,
  link_type text not null check (link_type in ('order', 'booking')),
  label text not null check (char_length(trim(label)) > 0), -- for example Foodpanda
  url text not null check (url ~* '^https?://'),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (restaurant_id, link_type, url)
);

-- A menu groups dishes, for example "Main menu" or "Breakfast".
create table public.menus (
  id uuid primary key default gen_random_uuid(),
  restaurant_id uuid not null references public.restaurants (id) on delete cascade,
  name text not null default 'Main menu' check (char_length(trim(name)) > 0),
  sort_order integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (restaurant_id, name)
);

create table public.menu_items (
  id uuid primary key default gen_random_uuid(),
  menu_id uuid not null references public.menus (id) on delete cascade,
  name text not null check (char_length(trim(name)) between 1 and 150),
  description text,
  section text, -- heading inside the menu, for example "BBQ"
  portion text not null default 'full'
    check (portion in ('half', 'full', 'per_kg', 'serves_2')),
  price integer not null check (price > 0), -- whole rupees (PKR)
  -- When an admin last checked the price. Empty means "Unverified".
  -- The app works out Verified or Verification Due (after 3 months) from this,
  -- because a saved status would become wrong as days pass.
  price_verified_at timestamptz,
  image_url text,
  is_available boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.deals (
  id uuid primary key default gen_random_uuid(),
  restaurant_id uuid not null references public.restaurants (id) on delete cascade,
  title text not null check (char_length(trim(title)) between 1 and 120),
  description text, -- terms, for example "Mon-Thu, dine-in only"
  -- Empty for deals without a percentage, such as "Buy 1 get 1"
  discount_percent integer check (discount_percent between 1 and 100),
  starts_on date not null default current_date,
  ends_on date not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (ends_on >= starts_on)
);

create table public.reviews (
  id uuid primary key default gen_random_uuid(),
  restaurant_id uuid not null references public.restaurants (id) on delete cascade,
  user_id uuid not null default auth.uid()
    references public.profiles (id) on delete cascade,
  rating integer not null check (rating between 1 and 5),
  comment text check (char_length(comment) <= 1000),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (restaurant_id, user_id) -- one review per user per restaurant
);

create table public.favorites (
  user_id uuid not null default auth.uid()
    references public.profiles (id) on delete cascade,
  restaurant_id uuid not null references public.restaurants (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, restaurant_id) -- one favourite per user per restaurant
);

-- One row per user.
create table public.user_preferences (
  user_id uuid primary key default auth.uid()
    references public.profiles (id) on delete cascade,
  categories text[] not null default '{}' check (
    categories <@ array['desi', 'fast_food', 'continental', 'coffee_shop']
  ),
  areas text[] not null default '{}',
  budget_per_person integer check (budget_per_person > 0), -- PKR
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Menu photos read by OCR. Dishes stay here until an admin approves them.
create table public.ocr_extractions (
  id uuid primary key default gen_random_uuid(),
  restaurant_id uuid not null references public.restaurants (id) on delete cascade,
  image_path text not null, -- file path in Supabase Storage
  raw_text text, -- what ML Kit read
  draft_items jsonb not null default '[]' -- dishes suggested by the AI
    check (jsonb_typeof(draft_items) = 'array'),
  status text not null default 'pending'
    check (status in ('pending', 'approved', 'rejected')),
  created_by uuid default auth.uid()
    references public.profiles (id) on delete set null,
  reviewed_by uuid references public.profiles (id) on delete set null,
  reviewed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  -- Pending has no review time. Approved and rejected must have one.
  check ((status = 'pending') = (reviewed_at is null))
);


-- ============================================================
-- 3. Indexes (make common searches faster)
-- ============================================================
-- Primary keys and unique rules already have their own index.

create index on public.restaurants (status, category);
create index on public.restaurants using gist (location);
create index on public.menu_items (menu_id);
create index on public.deals (restaurant_id, ends_on);
create index on public.reviews (user_id);
create index on public.favorites (restaurant_id);
create index on public.ocr_extractions (restaurant_id);


-- ============================================================
-- 4. Functions and triggers
-- ============================================================
-- "set search_path = ''" makes a function use full names only, so nobody can
-- trick it into using a fake table with the same name.

-- Is the current user an admin?
-- "security definer" lets it read profiles without being blocked by RLS.
create function private.is_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.profiles
    where id = (select auth.uid()) and role = 'admin'
  );
$$;

-- Creates a profile when someone signs up.
-- It never reads a role from the sign-up data, because users control that data.
create function private.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, full_name)
  values (
    new.id,
    left(trim(coalesce(new.raw_user_meta_data ->> 'full_name', '')), 100)
  );
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function private.handle_new_user();

-- Stops app users from changing any role, including their own.
-- The first admin is set by hand in the Supabase SQL Editor.
create function private.protect_role()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.role is distinct from old.role
    and current_user in ('anon', 'authenticated') then
    raise exception 'You cannot change your role';
  end if;
  return new;
end;
$$;

create trigger protect_role
  before update on public.profiles
  for each row execute function private.protect_role();

-- If the price changes without a new check, it becomes Unverified.
create function private.check_price_change()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.price is distinct from old.price
    and new.price_verified_at is not distinct from old.price_verified_at then
    new.price_verified_at = null;
  end if;
  return new;
end;
$$;

create trigger check_price_change
  before update on public.menu_items
  for each row execute function private.check_price_change();

-- Saves the time whenever the availability status changes.
create function private.set_availability_time()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.availability_status is distinct from old.availability_status then
    new.availability_updated_at = now();
  else
    new.availability_updated_at = old.availability_updated_at;
  end if;
  return new;
end;
$$;

create trigger set_availability_time
  before update on public.restaurants
  for each row execute function private.set_availability_time();

-- Keeps updated_at correct on every table that has it.
create function private.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create trigger set_updated_at before update on public.profiles
  for each row execute function private.set_updated_at();
create trigger set_updated_at before update on public.restaurants
  for each row execute function private.set_updated_at();
create trigger set_updated_at before update on public.restaurant_links
  for each row execute function private.set_updated_at();
create trigger set_updated_at before update on public.menus
  for each row execute function private.set_updated_at();
create trigger set_updated_at before update on public.menu_items
  for each row execute function private.set_updated_at();
create trigger set_updated_at before update on public.deals
  for each row execute function private.set_updated_at();
create trigger set_updated_at before update on public.reviews
  for each row execute function private.set_updated_at();
create trigger set_updated_at before update on public.user_preferences
  for each row execute function private.set_updated_at();
create trigger set_updated_at before update on public.ocr_extractions
  for each row execute function private.set_updated_at();


-- ============================================================
-- 5. Grants (which actions each role may try)
-- ============================================================

-- Supabase may give wide access to new tables, so remove it all first.
revoke all on
  public.profiles, public.restaurants, public.restaurant_links, public.menus,
  public.menu_items, public.deals, public.reviews, public.favorites,
  public.user_preferences, public.ocr_extractions
from anon, authenticated;

-- Everyone can read the public information.
grant select on
  public.restaurants, public.restaurant_links, public.menus,
  public.menu_items, public.deals, public.reviews
to anon, authenticated;

-- Admins are also "authenticated", so this role needs these actions.
-- The policies below allow them for admins only.
grant insert, update, delete on
  public.restaurants, public.restaurant_links, public.menus,
  public.menu_items, public.deals
to authenticated;
grant select, insert, update, delete on public.ocr_extractions to authenticated;

-- Users can change their name only. The role column is left out on purpose.
grant select, update (full_name) on public.profiles to authenticated;

grant insert (restaurant_id, user_id, rating, comment), update (rating, comment), delete
  on public.reviews to authenticated;
grant select, insert, delete on public.favorites to authenticated;
grant select, insert, update, delete on public.user_preferences to authenticated;

-- service_role is used only by our Edge Functions, never inside the app.
grant select, insert, update, delete on
  public.profiles, public.restaurants, public.restaurant_links, public.menus,
  public.menu_items, public.deals, public.reviews, public.favorites,
  public.user_preferences, public.ocr_extractions
to service_role;

-- Only the admin check may be called, because the policies use it.
revoke all on all functions in schema private from public;
grant usage on schema private to authenticated;
grant execute on function private.is_admin() to authenticated;


-- ============================================================
-- 6. Row Level Security (which rows each role may touch)
-- ============================================================
-- "using" checks existing rows. "with check" checks the new values.
-- "(select ...)" around a function runs it once per query, which is faster.

alter table public.profiles enable row level security;
alter table public.restaurants enable row level security;
alter table public.restaurant_links enable row level security;
alter table public.menus enable row level security;
alter table public.menu_items enable row level security;
alter table public.deals enable row level security;
alter table public.reviews enable row level security;
alter table public.favorites enable row level security;
alter table public.user_preferences enable row level security;
alter table public.ocr_extractions enable row level security;

-- Everyone: read published restaurants and what belongs to them

create policy "Anyone can read published restaurants"
  on public.restaurants for select to anon, authenticated
  using (status = 'published');

create policy "Anyone can read links of published restaurants"
  on public.restaurant_links for select to anon, authenticated
  using (exists (
    select 1 from public.restaurants r
    where r.id = restaurant_id and r.status = 'published'
  ));

create policy "Anyone can read menus of published restaurants"
  on public.menus for select to anon, authenticated
  using (exists (
    select 1 from public.restaurants r
    where r.id = restaurant_id and r.status = 'published'
  ));

create policy "Anyone can read dishes of published restaurants"
  on public.menu_items for select to anon, authenticated
  using (exists (
    select 1 from public.menus m
    join public.restaurants r on r.id = m.restaurant_id
    where m.id = menu_id and r.status = 'published'
  ));

create policy "Anyone can read deals of published restaurants"
  on public.deals for select to anon, authenticated
  using (exists (
    select 1 from public.restaurants r
    where r.id = restaurant_id and r.status = 'published'
  ));

create policy "Anyone can read reviews of published restaurants"
  on public.reviews for select to anon, authenticated
  using (exists (
    select 1 from public.restaurants r
    where r.id = restaurant_id and r.status = 'published'
  ));

-- Admins: full control of restaurant information, including drafts

create policy "Admins manage restaurants"
  on public.restaurants for all to authenticated
  using ((select private.is_admin())) with check ((select private.is_admin()));

create policy "Admins manage links"
  on public.restaurant_links for all to authenticated
  using ((select private.is_admin())) with check ((select private.is_admin()));

create policy "Admins manage menus"
  on public.menus for all to authenticated
  using ((select private.is_admin())) with check ((select private.is_admin()));

create policy "Admins manage dishes"
  on public.menu_items for all to authenticated
  using ((select private.is_admin())) with check ((select private.is_admin()));

create policy "Admins manage deals"
  on public.deals for all to authenticated
  using ((select private.is_admin())) with check ((select private.is_admin()));

create policy "Admins manage OCR records"
  on public.ocr_extractions for all to authenticated
  using ((select private.is_admin())) with check ((select private.is_admin()));

-- Users: only their own rows

create policy "Users read their own profile"
  on public.profiles for select to authenticated
  using (id = (select auth.uid()));

create policy "Users update their own profile"
  on public.profiles for update to authenticated
  using (id = (select auth.uid())) with check (id = (select auth.uid()));

-- Reviews and favourites are only for restaurants users can see.
create policy "Users read their own reviews"
  on public.reviews for select to authenticated
  using (user_id = (select auth.uid()));

create policy "Users add their own reviews"
  on public.reviews for insert to authenticated
  with check (
    user_id = (select auth.uid())
    and exists (
      select 1 from public.restaurants r
      where r.id = restaurant_id and r.status = 'published'
    )
  );

create policy "Users update their own reviews"
  on public.reviews for update to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

create policy "Users delete their own reviews"
  on public.reviews for delete to authenticated
  using (user_id = (select auth.uid()));

create policy "Users read their own favourites"
  on public.favorites for select to authenticated
  using (user_id = (select auth.uid()));

create policy "Users add their own favourites"
  on public.favorites for insert to authenticated
  with check (
    user_id = (select auth.uid())
    and exists (
      select 1 from public.restaurants r
      where r.id = restaurant_id and r.status = 'published'
    )
  );

create policy "Users delete their own favourites"
  on public.favorites for delete to authenticated
  using (user_id = (select auth.uid()));

create policy "Users manage their own preferences"
  on public.user_preferences for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

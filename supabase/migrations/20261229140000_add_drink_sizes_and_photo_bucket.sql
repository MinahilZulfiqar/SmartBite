-- 1. Adds small, medium and large portions, for coffee and drinks.
-- 2. Creates a Storage bucket for restaurant and dish photos.


-- ============================================================
-- 1. Portions
-- ============================================================

-- A check rule cannot be edited, so remove it and add the longer one.
-- Existing dishes keep their portion.
alter table public.menu_items
  drop constraint menu_items_portion_check,
  add constraint menu_items_portion_check check (
    portion in ('half', 'full', 'per_kg', 'serves_2', 'small', 'medium', 'large')
  );


-- ============================================================
-- 2. Photo bucket
-- ============================================================

-- "public" means anyone with a photo's link can see it, also guests.
-- Storage itself refuses files that are too big or not in the list of types.
-- SVG is left out on purpose, because an SVG file can contain code.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'photos',
  'photos',
  true,
  5 * 1024 * 1024, -- 5 MB in bytes
  array['image/jpeg', 'image/png', 'image/webp']
);

-- Supabase already has Row Level Security on for storage.objects, so nobody
-- can upload, change or delete a file until a policy allows it.
-- "for all" includes select, because Storage must find a file before it can
-- replace or delete it. Guests do not need select to open a public photo.
create policy "Admins manage photos"
  on storage.objects for all to authenticated
  using (bucket_id = 'photos' and (select private.is_admin()))
  with check (bucket_id = 'photos' and (select private.is_admin()));

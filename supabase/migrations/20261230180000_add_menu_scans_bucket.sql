-- Creates a private Storage bucket for photos of printed menus.

-- "public" is false, so a link alone does not open a photo. These photos are
-- only for making a draft. They are bigger than dish photos, so 10 MB.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'menu-scans',
  'menu-scans',
  false,
  10 * 1024 * 1024, -- 10 MB in bytes
  array['image/jpeg', 'image/png', 'image/webp']
);

-- Only admins can add, see, change or delete them.
create policy "Admins manage menu scans"
  on storage.objects for all to authenticated
  using (bucket_id = 'menu-scans' and (select private.is_admin()))
  with check (bucket_id = 'menu-scans' and (select private.is_admin()));

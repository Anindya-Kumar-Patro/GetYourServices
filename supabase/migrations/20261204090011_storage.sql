-- File storage (Section 2, step 9). Paths always start with the owning id:
--   work-photos/<partner_id>/...    public read; shop profile/price editors write
--   order-media/<order_id>/...      order's customer and shop (signed URLs)
--   partner-docs/<partner_id>/...   owner and admins only (ID proof, GST...)
--   review-photos/<user_id>/...     public read; the reviewer writes
-- Files are never overwritten (no update policy): upload a new path instead.

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types) values
  ('work-photos', 'work-photos', true, 5242880, array['image/jpeg', 'image/png', 'image/webp']),
  ('order-media', 'order-media', false, 8388608, array['image/jpeg', 'image/png', 'image/webp']),
  ('partner-docs', 'partner-docs', false, 10485760, array['image/jpeg', 'image/png', 'image/webp', 'application/pdf']),
  ('review-photos', 'review-photos', true, 5242880, array['image/jpeg', 'image/png', 'image/webp']);

-- First folder of an object path as a uuid, or null if it is not one.
create function private.path_uuid(p_name text)
returns uuid
language sql
immutable
security invoker
set search_path = ''
as $$
  select case when split_part(p_name, '/', 1) ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
              then split_part(p_name, '/', 1)::uuid end;
$$;
grant execute on function private.path_uuid(text) to anon, authenticated;

-- work-photos (public bucket: reads go through public URLs, no policy needed)
create policy "Shop editors upload work photos" on storage.objects for insert to authenticated
  with check (bucket_id = 'work-photos'
    and ((select private.has_shop_permission(private.path_uuid(name), 'edit_profile'))
         or (select private.has_shop_permission(private.path_uuid(name), 'edit_prices'))));
create policy "Shop editors remove work photos" on storage.objects for delete to authenticated
  using (bucket_id = 'work-photos'
    and ((select private.has_shop_permission(private.path_uuid(name), 'edit_profile'))
         or (select private.has_shop_permission(private.path_uuid(name), 'edit_prices'))));

-- order-media
create policy "Order participants read order photos" on storage.objects for select to authenticated
  using (bucket_id = 'order-media' and (select private.can_see_order(private.path_uuid(name))));
create policy "Order participants upload order photos" on storage.objects for insert to authenticated
  with check (bucket_id = 'order-media' and exists (
    select 1 from public.orders o where o.id = private.path_uuid(name)
      and (o.customer_id = (select auth.uid()) or private.has_shop_permission(o.partner_id, 'update_orders'))));

-- partner-docs
create policy "Owners and admins read shop documents" on storage.objects for select to authenticated
  using (bucket_id = 'partner-docs'
    and ((select private.has_shop_permission(private.path_uuid(name), 'manage_documents')) or (select private.is_admin())));
create policy "Owners upload shop documents" on storage.objects for insert to authenticated
  with check (bucket_id = 'partner-docs' and (select private.has_shop_permission(private.path_uuid(name), 'manage_documents')));
create policy "Owners remove shop documents" on storage.objects for delete to authenticated
  using (bucket_id = 'partner-docs' and (select private.has_shop_permission(private.path_uuid(name), 'manage_documents')));

-- review-photos
create policy "Reviewers upload their photos" on storage.objects for insert to authenticated
  with check (bucket_id = 'review-photos' and private.path_uuid(name) = (select auth.uid()));
create policy "Reviewers remove their photos" on storage.objects for delete to authenticated
  using (bucket_id = 'review-photos' and private.path_uuid(name) = (select auth.uid()));

-- Section 4, step 6 (found by the live check): Storage needs a SELECT policy
-- on an object before it will delete it. work-photos had only insert and
-- delete policies (the public reads them through public URLs, which skip
-- RLS), so removing or replacing a photo left the old file behind.
-- Shop editors may now see their own shop's files through the API.
create policy "Shop editors see their work photos" on storage.objects for select to authenticated
  using (bucket_id = 'work-photos'
    and ((select private.has_shop_permission(private.path_uuid(name), 'edit_profile'))
         or (select private.has_shop_permission(private.path_uuid(name), 'edit_prices'))));

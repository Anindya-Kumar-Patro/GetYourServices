-- DEV ONLY sample data (never a migration; tool/seed_dev.sh refuses other
-- projects). Re-runnable: every row has a fixed id derived from a name and is
-- deleted before it is recreated.
--
-- Sign in with these (code: DEV_TEST_OTP in supabase/.env):
--   +91 90000 00001  customer "Asha Demo" (family, measurements, 9 orders)
--   +91 90000 00002  owner of "Maa Tarini Tailors" (shop 1)
--   +91 90000 00003  staff at shop 1 (EMP-02, no extra toggles)
--   +91 90000 00004  platform admin (super_admin; needs MFA: tool/dev_admin.py)
--   +91 90000 00005  manager at shop 1 (EMP-03, prices + quotes + customer phone)
--   +91 90000 00006  owner of "Rupa Boutique" (shop 4, a second shop to compare)
--   +91 90000 00007  customer "Rina Das" (a second customer to compare)
--   +91 90000 00008  runner at shop 1 (EMP-04; runner access comes later: today sees the shop, no orders)
--   +91 90000 00009  "New Joiner": no shop yet; join shop 1 with invite code DWRTK234
-- Other people use +91 90000 001xx numbers that cannot sign in.
begin;

create temp table seed_ids (kind text, name text, id uuid, primary key (kind, name)) on commit drop;
create function pg_temp.sid(p_kind text, p_name text) returns uuid language sql immutable as
  $$ select md5('dwaartak-seed:' || p_kind || ':' || p_name)::uuid $$;

-- ------------------------------------------------------------ clean previous seed
delete from public.reviews where order_id in (select id from public.orders where code like 'BBS-____-9___');
delete from public.orders where code like 'BBS-____-9___';
delete from public.partners where id in (select pg_temp.sid('shop', n::text) from generate_series(1, 44) n);
delete from public.partners where slug like 'seed-q%';
delete from auth.users where phone like '91900000000_' or phone like '9190000001__' or phone like '9190000002__';

-- ------------------------------------------------------------ people
create function pg_temp.person(p_key text, p_phone text, p_name text, p_area text) returns uuid language plpgsql as $$
declare v uuid := pg_temp.sid('user', p_key);
begin
  -- Auth reads these token columns as strings: they must be '' (not null),
  -- or sign-in fails with "Database error finding user".
  insert into auth.users (instance_id, id, aud, role, phone, phone_confirmed_at, raw_app_meta_data, raw_user_meta_data,
                          created_at, updated_at, confirmation_token, recovery_token, email_change_token_new, email_change,
                          email_change_token_current, phone_change, phone_change_token, reauthentication_token)
  values ('00000000-0000-0000-0000-000000000000', v, 'authenticated', 'authenticated', p_phone, now(),
          '{"provider": "phone", "providers": ["phone"]}', '{}', now(), now(), '', '', '', '', '', '', '', '');
  update public.profiles set display_name = p_name, language = 'en', onboarded_at = now(),
    area_id = (select id from public.areas where slug = p_area) where id = v;
  insert into public.consents (user_id, purpose, granted, policy_version, source) values
    (v, 'terms', true, '2026-12', 'customer_app'), (v, 'privacy_policy', true, '2026-12', 'customer_app'),
    (v, 'whatsapp_updates', true, '2026-12', 'customer_app');
  return v;
end $$;

select pg_temp.person('asha', '919000000001', 'Asha Demo', 'patia');
select pg_temp.person('owner1', '919000000002', 'Tarini Mohanty', 'patia');
select pg_temp.person('staff1', '919000000003', 'Sita Behera', 'patia');
select pg_temp.person('c' || n, '9190000001' || lpad(n::text, 2, '0'),
  (array['Rina Das', 'Priya Sahoo', 'Manas Rout', 'Lipsa Nayak', 'Subrat Panda', 'Ankita Mishra', 'Deepak Jena', 'Smita Pradhan'])[n],
  (array['saheed-nagar', 'nayapalli', 'patia', 'chandrasekharpur', 'jaydev-vihar', 'nayapalli', 'saheed-nagar', 'patia'])[n])
from generate_series(1, 8) n;
select pg_temp.person('owner' || n, '9190000001' || (20 + n), 'Shop owner ' || n, 'saheed-nagar') from generate_series(2, 10) n;
-- Second shop owner and second customer sign in with test numbers.
update auth.users set phone = '919000000006' where id = pg_temp.sid('user', 'owner4');
update public.profiles set display_name = 'Rupa Sahoo' where id = pg_temp.sid('user', 'owner4');
update auth.users set phone = '919000000007' where id = pg_temp.sid('user', 'c1');
select pg_temp.person('admin', '919000000004', 'Dev Admin', 'patia');
select pg_temp.person('manager1', '919000000005', 'Bikash Swain', 'patia');
select pg_temp.person('runner1', '919000000008', 'Raju Nayak', 'patia');
select pg_temp.person('joiner', '919000000009', 'New Joiner', 'nayapalli');
-- Applicants whose shops wait in the admin queue (cannot sign in).
select pg_temp.person('applicant' || n, '9190000001' || (40 + n), 'Applicant ' || n, 'chandrasekharpur') from generate_series(1, 5) n;
insert into public.platform_admins (user_id, role, note) values (pg_temp.sid('user', 'admin'), 'super_admin', 'dev seed');
-- Supabase labels the authenticator QR code with the account email; phone-only
-- accounts cannot enrol TOTP. The dev admin gets a placeholder (reserved .example domain).
update auth.users set email = 'dev-admin@dwaartak.example', email_confirmed_at = now() where id = pg_temp.sid('user', 'admin');

-- ------------------------------------------------------------ shops
create function pg_temp.shop(p_n int, p_name text, p_area text, p_address text, p_cats text[], p_serves text[],
                             p_women boolean, p_rate int, p_hold public.hold_policy, p_token bigint) returns uuid language plpgsql as $$
declare
  v uuid := pg_temp.sid('shop', p_n::text);
  v_owner uuid := pg_temp.sid('user', 'owner' || p_n);
  v_area record;
begin
  select id, city_id into v_area from public.areas where slug = p_area;
  insert into public.partners (id, slug, shop_name, description, city_id, area_id, address, languages, serves,
    status, verified_at, women_tailors_declared, women_tailors_verified_at, hold_policy, token_paise,
    home_measurement_enabled, home_measurement_radius_km, home_measurement_fee_paise, express_enabled, express_surcharge_pct)
  values (v, 'seed-' || p_n || '-' || regexp_replace(lower(p_name), '[^a-z0-9]+', '-', 'g'), p_name,
    'Sample shop for development.', v_area.city_id, v_area.id, p_address, array['or', 'hi', 'en'], p_serves,
    'live', now() - interval '60 days', p_women, case when p_women then now() - interval '30 days' end,
    p_hold, p_token, p_n in (1, 4, 8), case when p_n in (1, 4, 8) then 5 end, case when p_n in (1, 4, 8) then 10000 end,
    p_n in (1, 3), case when p_n in (1, 3) then 30 end);
  insert into public.partner_private (partner_id, upi_id) values (v, 'seedshop' || p_n || '@okaxis');
  insert into public.partner_categories (partner_id, category_id) select v, id from public.service_categories where slug = any (p_cats);
  insert into public.partner_members (partner_id, user_id, role, employee_code) values (v, v_owner, 'owner', 'EMP-01');
  insert into public.commission_rates (partner_id, rate_bps, effective_from, reason) values (v, p_rate, current_date - 60, 'seed');
  insert into public.partner_agreements (partner_id, version, rate_bps, accepted_by) values (v, '2026-12', p_rate, v_owner);
  -- Mon-Sat 10:00-13:30 and 15:00-20:30; shop 3 and 7 open Sunday mornings too.
  insert into public.partner_hours (partner_id, weekday, opens, closes)
  select v, d, t.o, t.c from generate_series(1, 6) d, (values ('10:00'::time, '13:30'::time), ('15:00', '20:30')) t(o, c);
  if p_n in (3, 7) then
    insert into public.partner_hours (partner_id, weekday, opens, closes) values (v, 7, '09:00', '13:00');
  end if;
  return v;
end $$;

select pg_temp.shop(1, 'Maa Tarini Tailors', 'patia', 'Plot 214, near KIIT Square, Patia', array['tailoring', 'alteration'], array['women', 'kids'], true, 1000, 'no_payment', null);
select pg_temp.shop(2, 'Sparkle Laundry & Dry Clean', 'patia', 'Shop 6, Damana Road, Patia', array['laundry', 'dry_clean'], array['women', 'men', 'kids'], false, 1000, 'no_payment', null);
select pg_temp.shop(3, 'Bunakar Handloom Corner', 'patia', 'Lane 3, Patia Market', array['fabric'], array['women', 'men'], false, 800, 'token_required', 20000);
select pg_temp.shop(4, 'Rupa Boutique', 'saheed-nagar', '1st floor, Unit 2 Market, Saheed Nagar', array['tailoring', 'embroidery'], array['women'], true, 1200, 'no_payment', null);
select pg_temp.shop(5, 'Quick Fix Alterations', 'saheed-nagar', 'Kiosk 12, Saheed Nagar Haat', array['alteration'], array['women', 'men'], false, 1000, 'no_payment', null);
select pg_temp.shop(6, 'Kalinga Dry Cleaners', 'saheed-nagar', 'Near Ram Mandir, Saheed Nagar', array['dry_clean', 'laundry'], array['women', 'men'], false, 1000, 'no_payment', null);
select pg_temp.shop(7, 'Kansa Thread Handlooms', 'saheed-nagar', 'Shop 3, Janpath, Saheed Nagar', array['fabric'], array['women'], false, 1000, 'token_required', 50000);
select pg_temp.shop(8, 'Laxmi Ladies Tailor', 'nayapalli', 'Plot 77, Nayapalli Main Road', array['tailoring', 'alteration'], array['women', 'kids'], true, 1000, 'no_payment', null);
select pg_temp.shop(9, 'Fresh Fold Laundry', 'nayapalli', 'Near Nayapalli Post Office', array['laundry'], array['women', 'men', 'kids'], false, 1000, 'no_payment', null);
select pg_temp.shop(10, 'Aari Art Studio', 'nayapalli', 'Lane 5, Nayapalli', array['embroidery', 'tailoring'], array['women'], true, 1000, 'no_payment', null);

insert into public.partner_members (partner_id, user_id, role, employee_code, can_edit_prices, can_send_quotes, can_see_customer_phone, invited_by)
values (pg_temp.sid('shop', '1'), pg_temp.sid('user', 'staff1'), 'staff', 'EMP-02', false, false, false, pg_temp.sid('user', 'owner1')),
       (pg_temp.sid('shop', '1'), pg_temp.sid('user', 'manager1'), 'manager', 'EMP-03', true, true, true, pg_temp.sid('user', 'owner1')),
       (pg_temp.sid('shop', '1'), pg_temp.sid('user', 'runner1'), 'runner', 'EMP-04', false, false, false, pg_temp.sid('user', 'owner1'));
-- Pending invite for "New Joiner" (+91 90000 00009), code DWRTK234 (dev only).
insert into public.partner_invites (partner_id, phone, role, code_hash, created_by, expires_at)
values (pg_temp.sid('shop', '1'), '+919000000009', 'staff', encode(extensions.digest('DWRTK234', 'sha256'), 'hex'),
        pg_temp.sid('user', 'owner1'), now() + interval '30 days');

-- Shops waiting for the admin: one per stage, plus a declared (unverified) women-tailors badge,
-- documents to review and a suspended shop.
insert into public.partners (id, slug, shop_name, description, city_id, area_id, address, languages, serves, status, women_tailors_declared, hold_policy)
select pg_temp.sid('shop', 'q' || v.n), 'seed-q' || v.n, v.name, 'Applicant shop for development.',
       a.city_id, a.id, v.addr, array['or', 'en'], array['women'], v.st::public.partner_status, v.women, 'no_payment'
from (values (1, 'Swagat Tailors', 'Plot 9, Chandrasekharpur', 'draft', false),
             (2, 'Mamata Stitching Centre', 'Lane 2, Chandrasekharpur', 'submitted', true),
             (3, 'Shine Dry Clean', 'Near Infocity, Chandrasekharpur', 'under_review', false),
             (4, 'Nandini Ladies Corner', 'Market Road, Chandrasekharpur', 'rejected', true),
             (5, 'City Press & Wash', 'Sector 6, Chandrasekharpur', 'suspended', false)) as v(n, name, addr, st, women)
join public.areas a on a.slug = 'chandrasekharpur';
insert into public.partner_members (partner_id, user_id, role, employee_code)
select pg_temp.sid('shop', 'q' || n), pg_temp.sid('user', 'applicant' || n), 'owner', 'EMP-01' from generate_series(1, 5) n;
insert into public.partner_categories (partner_id, category_id)
select pg_temp.sid('shop', 'q' || v.n), c.id from (values (1, 'tailoring'), (2, 'tailoring'), (3, 'dry_clean'), (4, 'tailoring'), (5, 'laundry')) v(n, cat)
join public.service_categories c on c.slug = v.cat;
insert into public.partner_documents (partner_id, kind, storage_path, status, review_note, uploaded_by)
select pg_temp.sid('shop', 'q' || v.n), v.kind::public.doc_kind, pg_temp.sid('shop', 'q' || v.n) || '/' || v.file, v.st::public.doc_status, v.note,
       pg_temp.sid('user', 'applicant' || v.n)
from (values (2, 'id_proof', 'aadhaar.jpg', 'pending', null), (2, 'shop_proof', 'shop_front.jpg', 'pending', null),
             (3, 'id_proof', 'pan.jpg', 'approved', null), (3, 'gst', 'gst_certificate.pdf', 'pending', null),
             (4, 'shop_proof', 'blurry.jpg', 'rejected', 'Photo unreadable, please upload again')) v(n, kind, file, st, note);
-- Shop 8 declared women tailors after verification was dropped: shows in the admin queue.
update public.partners set women_tailors_verified_at = null where id = pg_temp.sid('shop', '8');
insert into public.partner_holidays (partner_id, from_date, to_date, note)
values (pg_temp.sid('shop', '4'), current_date + 10, current_date + 12, 'Family function');

-- ------------------------------------------------------------ services (~60)
insert into public.services (partner_id, category_id, garment_type_id, flow_type, pricing_mode, price_paise, turnaround_days, daily_capacity, express_allowed)
select pg_temp.sid('shop', v.shop::text), c.id, g.id, v.flow::public.flow_type, v.mode::public.pricing_mode, v.price, v.days, v.cap, v.express
from (values
  (1, 'blouse', 'custom_order', 'from', 45000, 4, 6, true), (1, 'salwar_kameez', 'custom_order', 'from', 80000, 6, 3, false),
  (1, 'kurta', 'custom_order', 'from', 55000, 5, 4, false), (1, 'petticoat', 'custom_order', 'fixed', 15000, 2, 10, true),
  (1, 'kids_frock', 'custom_order', 'from', 40000, 4, 3, false), (1, 'hemming', 'quick_job', 'per_piece', 6000, 1, 20, true),
  (1, 'fitting', 'quick_job', 'from', 12000, 2, 10, false), (1, 'fall_pico', 'quick_job', 'per_piece', 8000, 1, 15, true),
  (2, 'wash_fold', 'quick_job', 'per_kg', 7000, 2, 60, false), (2, 'wash_iron', 'quick_job', 'per_kg', 9000, 2, 50, false),
  (2, 'iron_only', 'quick_job', 'per_piece', 1200, 1, 150, false), (2, 'saree_dry_clean', 'quick_job', 'per_piece', 18000, 3, 25, false),
  (2, 'suit_dry_clean', 'quick_job', 'per_piece', 35000, 3, 15, false), (2, 'lehenga_dry_clean', 'quick_job', 'per_piece', 60000, 4, 6, false),
  (4, 'blouse', 'custom_order', 'from', 70000, 6, 4, false), (4, 'lehenga', 'custom_order', 'from', 450000, 15, 1, false),
  (4, 'salwar_kameez', 'custom_order', 'from', 120000, 7, 2, false), (4, 'kurta', 'custom_order', 'from', 90000, 6, 3, false),
  (4, 'aari_work', 'custom_order', 'from', 150000, 10, 2, false), (4, 'zari_border', 'custom_order', 'from', 60000, 6, 3, false),
  (4, 'hand_embroidery', 'custom_order', 'from', 90000, 8, 2, false),
  (5, 'hemming', 'quick_job', 'per_piece', 5000, 0, 30, false), (5, 'fitting', 'quick_job', 'from', 10000, 1, 15, false),
  (5, 'zip_replacement', 'quick_job', 'per_piece', 8000, 1, 20, false), (5, 'fall_pico', 'quick_job', 'per_piece', 7000, 1, 20, false),
  (6, 'saree_dry_clean', 'quick_job', 'per_piece', 20000, 3, 30, false), (6, 'suit_dry_clean', 'quick_job', 'per_piece', 38000, 3, 20, false),
  (6, 'lehenga_dry_clean', 'quick_job', 'per_piece', 65000, 4, 8, false), (6, 'wash_iron', 'quick_job', 'per_kg', 10000, 2, 40, false),
  (6, 'iron_only', 'quick_job', 'per_piece', 1500, 1, 100, false),
  (8, 'blouse', 'custom_order', 'from', 40000, 4, 8, false), (8, 'salwar_kameez', 'custom_order', 'from', 70000, 5, 4, false),
  (8, 'kurta', 'custom_order', 'from', 50000, 5, 4, false), (8, 'petticoat', 'custom_order', 'fixed', 14000, 2, 12, false),
  (8, 'kids_frock', 'custom_order', 'from', 35000, 4, 4, false), (8, 'hemming', 'quick_job', 'per_piece', 5000, 1, 20, false),
  (8, 'fitting', 'quick_job', 'from', 10000, 2, 10, false), (8, 'zip_replacement', 'quick_job', 'per_piece', 7000, 1, 15, false),
  (9, 'wash_fold', 'quick_job', 'per_kg', 6000, 1, 80, false), (9, 'wash_iron', 'quick_job', 'per_kg', 8500, 2, 60, false),
  (9, 'iron_only', 'quick_job', 'per_piece', 1000, 1, 200, false),
  (10, 'aari_work', 'custom_order', 'from', 120000, 9, 2, false), (10, 'zari_border', 'custom_order', 'from', 50000, 5, 4, false),
  (10, 'hand_embroidery', 'custom_order', 'from', 80000, 7, 3, false), (10, 'blouse', 'custom_order', 'from', 60000, 6, 3, false),
  (10, 'lehenga', 'custom_order', 'from', 380000, 14, 1, false)
) as v(shop, garment, flow, mode, price, days, cap, express)
join public.garment_types g on g.slug = v.garment
join public.service_categories c on c.id = g.category_id;

insert into public.services (partner_id, category_id, custom_name, flow_type, pricing_mode, price_paise, turnaround_days, daily_capacity)
select pg_temp.sid('shop', v.shop::text), c.id, v.name, 'custom_order', v.mode::public.pricing_mode, v.price, v.days, v.cap
from (values (1, 'tailoring', 'Bridal blouse with lining', 'quote_only', null::bigint, 8, 1),
             (4, 'tailoring', 'Designer saree blouse', 'quote_only', null, 8, 2),
             (8, 'tailoring', 'School uniform set', 'fixed', 45000, 4, 6),
             (10, 'embroidery', 'Name embroidery on kurta', 'fixed', 25000, 3, 5)) as v(shop, cat, name, mode, price, days, cap)
join public.service_categories c on c.slug = v.cat;

insert into public.catalogue_items (partner_id, category_id, name, description, price_paise, unit, stock_status, attributes, hold_policy, token_paise)
select pg_temp.sid('shop', v.shop::text), c.id, v.name, v.descr, v.price, v.unit, v.stock::public.stock_status, v.attrs::jsonb,
       v.hold::public.hold_policy, v.token
from (values
  (3, 'Sambalpuri cotton, maroon and cream', 'Handwoven, soft finish', 65000, 'metre', 'in_stock', '{"fabric": "cotton", "origin": "Bargarh", "width_cm": 112}', null, null::bigint),
  (3, 'Bomkai silk saree, temple border', 'Six yards with blouse piece', 1450000, 'piece', 'low', '{"fabric": "silk", "origin": "Ganjam"}', null, null),
  (3, 'Khandua silk dupatta', 'Ikat weave', 320000, 'piece', 'in_stock', '{"fabric": "silk", "origin": "Nuapatna"}', 'no_payment', null),
  (3, 'Kotpad cotton, natural dye', 'Tribal handloom', 85000, 'metre', 'out', '{"fabric": "cotton", "origin": "Koraput", "width_cm": 100}', null, null),
  (7, 'Pasapalli ikat silk', 'Chequered motif', 280000, 'metre', 'in_stock', '{"fabric": "silk", "origin": "Sonepur", "width_cm": 112}', null, null),
  (7, 'Habaspuri cotton saree', 'With blouse piece', 380000, 'piece', 'in_stock', '{"fabric": "cotton", "origin": "Kalahandi"}', null, null),
  (7, 'Plain cotton lining', 'For blouses and kurtas', 9000, 'metre', 'in_stock', '{"fabric": "cotton", "width_cm": 100}', 'no_payment', null)
) as v(shop, name, descr, price, unit, stock, attrs, hold, token)
join public.service_categories c on c.slug = 'fabric';

-- ------------------------------------------------------------ 30 more shops across the city (Section 3 discovery)
-- Shops 11-44: 23 areas, every category, varied hours (today may be a Sunday:
-- a third open on Sundays), metrics, badges, pickup and home measurement.
create temp table more_shops (n int primary key, name text, area text, kind text, serves text[], women boolean,
                              mult numeric, sunday boolean) on commit drop;
insert into more_shops values
  (11, 'Jai Jagannath Tailors', 'chandrasekharpur', 'tailor', '{women,men}', false, 1.0, true),
  (12, 'Silk Route Dry Cleaners', 'jaydev-vihar', 'dryclean', '{women,men}', false, 1.15, false),
  (13, 'Mahalaxmi Ladies Tailor', 'khandagiri', 'tailor', '{women,kids}', true, 0.85, false),
  (14, 'Old Town Darzi', 'old-town', 'tailor_men', '{men}', false, 0.8, true),
  (15, 'Clean & Crisp Laundry', 'rasulgarh', 'laundry', '{women,men,kids}', false, 1.0, true),
  (16, 'Kalinga Embroidery House', 'bapuji-nagar', 'embroidery', '{women}', true, 1.1, false),
  (17, 'Shree Ram Alterations', 'ashok-nagar', 'alter', '{women,men}', false, 0.9, false),
  (18, 'Utkal Handloom House', 'kharavela-nagar', 'fabric', '{women,men}', false, 1.0, true),
  (19, 'Campus Laundromat', 'vani-vihar', 'laundry', '{women,men}', false, 0.8, true),
  (20, 'Swastik Tailoring', 'acharya-vihar', 'tailor', '{women,men,kids}', false, 1.0, false),
  (21, 'Fresh Press Ironing', 'irc-village', 'laundry', '{women,men,kids}', false, 0.9, false),
  (22, 'Sakhi Boutique', 'sailashree-vihar', 'embroidery', '{women}', true, 1.3, false),
  (23, 'Niladri Dry Clean', 'niladri-vihar', 'dryclean', '{women,men}', false, 1.0, true),
  (24, 'Damana Fit & Fix', 'damana', 'alter', '{women,men,kids}', false, 0.85, true),
  (25, 'Baramunda Stitch Point', 'baramunda', 'tailor', '{women}', false, 0.9, false),
  (26, 'Jagamara Wash House', 'jagamara', 'laundry', '{women,men,kids}', false, 0.85, false),
  (27, 'Laxmisagar Silks', 'laxmisagar', 'fabric', '{women}', false, 1.2, false),
  (28, 'Mancheswar Garment Care', 'mancheswar', 'dryclean', '{women,men}', false, 0.9, true),
  (29, 'Patrapada Tailors', 'patrapada', 'tailor', '{women,men}', false, 0.8, false),
  (30, 'Bomikhal Zari Works', 'bomikhal', 'embroidery', '{women}', false, 1.0, false),
  (31, 'Patia Quick Stitch', 'patia', 'alter', '{women,men}', false, 1.0, true),
  (32, 'KIIT Road Laundry', 'patia', 'laundry', '{women,men}', false, 0.9, true),
  (33, 'Sundari Ladies Tailors', 'saheed-nagar', 'tailor', '{women,kids}', true, 1.15, false),
  (34, 'Nayapalli Dhobi Ghar', 'nayapalli', 'dryclean', '{women,men,kids}', false, 0.85, true),
  (35, 'Sambalpuri Saree Ghar', 'chandrasekharpur', 'fabric', '{women}', false, 1.1, true),
  (36, 'Infocity Express Tailors', 'chandrasekharpur', 'tailor_men', '{men,women}', false, 1.25, false),
  (37, 'Rasulgarh Rafoo Centre', 'rasulgarh', 'alter', '{women,men}', false, 0.75, false),
  (38, 'Odisha Aari Studio', 'jaydev-vihar', 'embroidery', '{women}', true, 1.2, true),
  (39, 'Khandagiri Dry Cleaners', 'khandagiri', 'dryclean', '{women,men}', false, 0.95, false),
  (40, 'Vani Vihar Boutique', 'vani-vihar', 'tailor', '{women}', false, 1.05, false),
  -- Shoe laundry (added 2026-12-06)
  (41, 'Sole Revive Shoe Laundry', 'patia', 'shoe', '{women,men,kids}', false, 1.0, true),
  (42, 'Kicks Care Studio', 'saheed-nagar', 'shoe', '{women,men}', false, 1.2, false),
  (43, 'Shoe Spa Bhubaneswar', 'jaydev-vihar', 'shoe', '{women,men,kids}', false, 1.1, true),
  (44, 'Clean Steps', 'nayapalli', 'shoe', '{women,men,kids}', false, 0.85, false);

create temp table kind_cats (kind text, cats text[]) on commit drop;
insert into kind_cats values ('tailor', '{tailoring,alteration}'), ('tailor_men', '{tailoring,alteration}'),
  ('alter', '{alteration}'), ('laundry', '{laundry}'), ('dryclean', '{dry_clean,laundry}'),
  ('embroidery', '{embroidery,tailoring}'), ('fabric', '{fabric}'), ('shoe', '{shoe_care}');

select pg_temp.person('owner' || m.n, '919000000' || (200 + m.n), 'Shop owner ' || m.n, m.area) from more_shops m;
select pg_temp.shop(m.n, m.name, m.area, 'Shop ' || (m.n - 10) || ', ' || initcap(replace(m.area, '-', ' ')) || ', Bhubaneswar',
                    k.cats, m.serves, m.women, (array[800, 1000, 1000, 1200])[1 + m.n % 4],
                    (case when m.kind = 'fabric' and m.n % 2 = 1 then 'token_required' else 'no_payment' end)::public.hold_policy,
                    case when m.kind = 'fabric' and m.n % 2 = 1 then 30000 end)
from more_shops m join kind_cats k using (kind);

-- Sunday hours for a third of them; pickup for laundry/dry clean; home measurement for some tailors.
insert into public.partner_hours (partner_id, weekday, opens, closes)
select pg_temp.sid('shop', m.n::text), 7, '10:00', '19:00' from more_shops m where m.sunday;
update public.partners p set
  pickup_enabled = m.kind in ('laundry', 'dryclean', 'shoe') and m.n % 2 = 0,
  pickup_radius_km = case when m.kind in ('laundry', 'dryclean', 'shoe') and m.n % 2 = 0 then 4 end,
  pickup_fee_paise = case when m.kind in ('laundry', 'dryclean', 'shoe') and m.n % 2 = 0 then 3000 end,
  home_measurement_enabled = m.kind like 'tailor%' and m.n % 3 = 0,
  home_measurement_radius_km = case when m.kind like 'tailor%' and m.n % 3 = 0 then 5 end,
  home_measurement_fee_paise = case when m.kind like 'tailor%' and m.n % 3 = 0 then 10000 end,
  express_enabled = m.n in (11, 36),
  express_surcharge_pct = case when m.n in (11, 36) then 30 end,
  accepting_requests = m.n <> 29   -- one shop has paused requests
from more_shops m where p.id = pg_temp.sid('shop', m.n::text);

insert into public.services (partner_id, category_id, garment_type_id, flow_type, pricing_mode, price_paise, turnaround_days, daily_capacity, express_allowed)
select pg_temp.sid('shop', m.n::text), c.id, g.id, t.flow::public.flow_type, t.mode::public.pricing_mode,
       (round(t.price * m.mult / 500) * 500)::bigint, t.days, t.cap, m.n in (11, 36) and t.flow = 'custom_order'
from more_shops m
join (values
  ('tailor', 'blouse', 'custom_order', 'from', 45000, 4, 6), ('tailor', 'salwar_kameez', 'custom_order', 'from', 80000, 6, 3),
  ('tailor', 'kurta', 'custom_order', 'from', 55000, 5, 4), ('tailor', 'petticoat', 'custom_order', 'fixed', 15000, 2, 10),
  ('tailor', 'kids_frock', 'custom_order', 'from', 40000, 4, 3), ('tailor', 'hemming', 'quick_job', 'per_piece', 6000, 1, 20),
  ('tailor', 'fall_pico', 'quick_job', 'per_piece', 8000, 1, 15),
  ('tailor_men', 'shirt', 'custom_order', 'from', 60000, 5, 5), ('tailor_men', 'trousers', 'custom_order', 'from', 65000, 5, 5),
  ('tailor_men', 'kurta', 'custom_order', 'from', 60000, 5, 4), ('tailor_men', 'fitting', 'quick_job', 'from', 12000, 2, 10),
  ('tailor_men', 'hemming', 'quick_job', 'per_piece', 6000, 1, 20),
  ('alter', 'hemming', 'quick_job', 'per_piece', 5000, 0, 30), ('alter', 'fitting', 'quick_job', 'from', 10000, 1, 15),
  ('alter', 'zip_replacement', 'quick_job', 'per_piece', 8000, 1, 20), ('alter', 'fall_pico', 'quick_job', 'per_piece', 7000, 1, 20),
  ('laundry', 'wash_fold', 'quick_job', 'per_kg', 7000, 2, 60), ('laundry', 'wash_iron', 'quick_job', 'per_kg', 9000, 2, 50),
  ('laundry', 'iron_only', 'quick_job', 'per_piece', 1200, 1, 150),
  ('dryclean', 'saree_dry_clean', 'quick_job', 'per_piece', 18000, 3, 25), ('dryclean', 'suit_dry_clean', 'quick_job', 'per_piece', 35000, 3, 15),
  ('dryclean', 'lehenga_dry_clean', 'quick_job', 'per_piece', 60000, 4, 6), ('dryclean', 'wash_iron', 'quick_job', 'per_kg', 9500, 2, 40),
  ('dryclean', 'iron_only', 'quick_job', 'per_piece', 1400, 1, 100),
  ('embroidery', 'aari_work', 'custom_order', 'from', 140000, 10, 2), ('embroidery', 'zari_border', 'custom_order', 'from', 55000, 6, 3),
  ('embroidery', 'hand_embroidery', 'custom_order', 'from', 85000, 8, 2), ('embroidery', 'blouse', 'custom_order', 'from', 65000, 6, 3),
  ('shoe', 'sneaker_clean', 'quick_job', 'per_piece', 25000, 2, 20), ('shoe', 'leather_shoe_care', 'quick_job', 'per_piece', 20000, 2, 15),
  ('shoe', 'sandal_clean', 'quick_job', 'per_piece', 12000, 1, 25), ('shoe', 'sole_whitening', 'quick_job', 'per_piece', 15000, 2, 20)
) as t(kind, garment, flow, mode, price, days, cap) on t.kind = m.kind
join public.garment_types g on g.slug = t.garment
join public.service_categories c on c.id = g.category_id;

insert into public.catalogue_items (partner_id, category_id, name, description, price_paise, unit, stock_status, attributes)
select pg_temp.sid('shop', m.n::text), c.id, v.name, v.descr, (round(v.price * m.mult / 500) * 500)::bigint, v.unit,
       v.stock::public.stock_status, v.attrs::jsonb
from more_shops m
cross join (values
  ('Sambalpuri cotton saree', 'Bandha weave with blouse piece', 260000, 'piece', 'in_stock', '{"fabric": "cotton", "origin": "Bargarh"}'),
  ('Khandua silk, temple border', 'Nuapatna ikat', 950000, 'piece', 'low', '{"fabric": "silk", "origin": "Nuapatna"}'),
  ('Cotton kurta fabric', 'Soft handloom, plain dyed', 32000, 'metre', 'in_stock', '{"fabric": "cotton", "width_cm": 110}'),
  ('Tussar silk dupatta', 'Natural tussar', 180000, 'piece', 'in_stock', '{"fabric": "tussar silk"}')
) as v(name, descr, price, unit, stock, attrs)
join public.service_categories c on c.slug = 'fabric'
where m.kind = 'fabric';

-- Map positions near each area's centre (spread a few hundred metres), all 40 shops.
update public.partners p set
  lat = a.lat + (((g.n * 37) % 17) - 8) * 0.0006,
  lng = a.lng + (((g.n * 53) % 19) - 9) * 0.0006
from generate_series(1, 44) g(n), public.areas a
where p.id = pg_temp.sid('shop', g.n::text) and a.id = p.area_id;

-- ------------------------------------------------------------ orders in every status
create function pg_temp.order_(p_no int, p_status public.order_status, p_customer text, p_shop int, p_garment text,
                               p_qty numeric, p_days int, p_age interval) returns uuid language plpgsql as $$
declare
  v uuid := pg_temp.sid('order', p_no::text);
  s public.services%rowtype;
  v_cust uuid := pg_temp.sid('user', p_customer);
  v_created timestamptz := now() - p_age;
begin
  select * into s from public.services where partner_id = pg_temp.sid('shop', p_shop::text)
    and garment_type_id = (select id from public.garment_types where slug = p_garment);
  insert into public.orders (id, code, city_id, customer_id, customer_name, partner_id, flow_type, category_id, status,
    mode, respond_by, promised_ready_date, amount_estimated_paise, amount_final_paise, amount_paid_paise, payment_mode,
    paid_at, commission_rate_bps, delivered_at, completed_at, cancelled_at, status_note, created_at, updated_at)
  select v, 'BBS-' || to_char(now() at time zone 'Asia/Kolkata', 'YYMM') || '-' || (9000 + p_no), 1, v_cust,
    (select display_name from public.profiles where id = v_cust), s.partner_id, s.flow_type, s.category_id, p_status,
    'shop_visit', case when p_status = 'requested' then now() + interval '40 minutes' end,
    (v_created at time zone 'Asia/Kolkata')::date + p_days,
    (s.price_paise * p_qty)::bigint,
    case when p_status in ('received', 'in_progress', 'ready', 'delivered', 'completed', 'disputed') then (s.price_paise * p_qty)::bigint end,
    case when p_status in ('delivered', 'completed', 'disputed') then (s.price_paise * p_qty)::bigint end,
    case when p_status in ('delivered', 'completed', 'disputed') then 'upi' end,
    case when p_status in ('delivered', 'completed', 'disputed') then v_created + make_interval(days => p_days) end,
    (select rate_bps from public.commission_rates where partner_id = s.partner_id limit 1),
    case when p_status in ('delivered', 'completed', 'disputed') then v_created + make_interval(days => p_days) end,
    case when p_status = 'completed' then v_created + make_interval(days => p_days + 1) end,
    case when p_status in ('cancelled_by_customer', 'cancelled_by_partner') then v_created + interval '2 hours' end,
    case when p_status in ('declined', 'cancelled_by_customer', 'cancelled_by_partner', 'no_show', 'disputed') then 'Sample reason' end,
    v_created, v_created;
  insert into public.order_items (order_id, service_id, service_version, garment_type_id, label, pricing_mode, qty, unit_price_paise)
  select v, s.id, s.version, s.garment_type_id, g.name ->> 'en', s.pricing_mode, p_qty, s.price_paise
  from public.garment_types g where g.id = s.garment_type_id;
  insert into public.order_events (order_id, kind, to_status, actor_id, actor_role, created_at)
  values (v, 'created', 'requested'::public.order_status, v_cust, 'customer', v_created);
  -- History like a real order: the shop accepts first (that is what the
  -- reply-rate metric counts), then the order moves to its current status.
  if p_status in ('declined', 'expired', 'cancelled_by_customer') then
    insert into public.order_events (order_id, kind, from_status, to_status, actor_role, employee_code, created_at)
    values (v, 'status', 'requested', p_status,
            case p_status when 'declined' then 'shop' when 'expired' then 'system' else 'customer' end,
            case when p_status = 'declined' then 'EMP-01' end, v_created + interval '25 minutes');
  elsif p_status <> 'requested' then
    insert into public.order_events (order_id, kind, from_status, to_status, actor_role, employee_code, created_at)
    values (v, 'status', 'requested', 'accepted', 'shop', 'EMP-01', v_created + interval '25 minutes');
    if p_status <> 'accepted' then
      insert into public.order_events (order_id, kind, from_status, to_status, actor_role, employee_code, created_at)
      values (v, 'status', 'accepted', p_status,
              case when p_status = 'disputed' then 'customer' when p_status in ('quote_expired', 'no_show') then 'system' else 'shop' end,
              case when p_status not in ('disputed', 'quote_expired', 'no_show') then 'EMP-01' end,
              least(v_created + interval '1 day', now()));
    end if;
  end if;
  return v;
end $$;

select pg_temp.order_(n, v.st::public.order_status, v.cust, v.shop, v.garment, v.qty, v.days, v.age::interval)
from (values
  (1, 'requested', 'asha', 1, 'blouse', 2, 4, '10 minutes'),
  (2, 'accepted', 'asha', 1, 'salwar_kameez', 1, 6, '3 hours'),
  (3, 'quoted', 'c1', 4, 'lehenga', 1, 15, '1 day'),
  (4, 'confirmed', 'asha', 4, 'blouse', 1, 6, '2 days'),
  (5, 'measuring', 'c2', 8, 'kurta', 2, 5, '2 days'),
  (6, 'in_progress', 'asha', 1, 'kurta', 1, 5, '3 days'),
  (7, 'trial_ready', 'c3', 10, 'blouse', 1, 6, '5 days'),
  (8, 'ready', 'asha', 8, 'blouse', 3, 4, '4 days'),
  (9, 'delivered', 'c4', 1, 'petticoat', 2, 2, '3 days'),
  (10, 'completed', 'asha', 2, 'saree_dry_clean', 2, 3, '12 days'),
  (11, 'completed', 'c5', 2, 'wash_fold', 1, 2, '20 days'),
  (12, 'completed', 'c6', 9, 'wash_iron', 1, 2, '9 days'),
  (13, 'completed', 'c7', 1, 'blouse', 1, 4, '25 days'),
  (14, 'declined', 'c8', 4, 'lehenga', 1, 15, '6 days'),
  (15, 'expired', 'c1', 5, 'hemming', 2, 1, '2 days'),
  (16, 'received', 'asha', 6, 'suit_dry_clean', 1, 3, '1 day'),
  (17, 'no_show', 'c2', 9, 'wash_fold', 1, 1, '8 days'),
  (18, 'cancelled_by_customer', 'c3', 8, 'salwar_kameez', 1, 5, '7 days'),
  (19, 'cancelled_by_partner', 'c4', 10, 'aari_work', 1, 9, '10 days'),
  (20, 'disputed', 'c5', 6, 'saree_dry_clean', 1, 3, '6 days'),
  (21, 'quote_expired', 'c6', 4, 'aari_work', 1, 10, '4 days')
) as v(n, st, cust, shop, garment, qty, days, age);

-- The quoted order needs an open quote (the timer job expires quotes).
insert into public.quotes (order_id, version, line_items, total_paise, advance_paise, ready_date, valid_until, created_by)
values (pg_temp.sid('order', '3'), 1, '[{"label": "Bridal lehenga with lining", "paise": 520000}]', 520000, 100000,
        current_date + 15, now() + interval '20 hours', pg_temp.sid('user', 'owner4'));

-- Catalogue holds
create function pg_temp.hold(p_no int, p_status public.order_status, p_customer text, p_item text, p_qty numeric) returns void language plpgsql as $$
declare
  v uuid := pg_temp.sid('order', p_no::text);
  ci public.catalogue_items%rowtype;
  v_cust uuid := pg_temp.sid('user', p_customer);
begin
  select * into ci from public.catalogue_items where name = p_item;
  insert into public.orders (id, code, city_id, customer_id, customer_name, partner_id, flow_type, category_id, status,
    slot_start, slot_end, respond_by, hold_expires_at, amount_estimated_paise, token_paise, token_received_at, commission_rate_bps)
  values (v, 'BBS-' || to_char(now() at time zone 'Asia/Kolkata', 'YYMM') || '-' || (9000 + p_no), 1, v_cust,
    (select display_name from public.profiles where id = v_cust), ci.partner_id, 'catalogue', ci.category_id, p_status,
    now() + interval '1 day', now() + interval '1 day 1 hour',
    case when p_status = 'hold_requested' then now() + interval '50 minutes' end,
    case when p_status = 'awaiting_token' then now() + interval '25 minutes' when p_status = 'reserved' then now() + interval '1 day 1 hour' end,
    (ci.price_paise * p_qty)::bigint,
    case when p_status in ('awaiting_token', 'reserved') then coalesce(ci.token_paise, (select token_paise from public.partners where id = ci.partner_id)) end,
    case when p_status = 'reserved' then now() - interval '1 hour' end,
    1000);
  insert into public.order_items (order_id, catalogue_item_id, label, qty, unit_price_paise) values (v, ci.id, ci.name, p_qty, ci.price_paise);
  insert into public.order_events (order_id, kind, to_status, actor_id, actor_role) values (v, 'created', p_status, v_cust, 'customer');
end $$;
select pg_temp.hold(22, 'hold_requested', 'asha', 'Khandua silk dupatta', 1);
select pg_temp.hold(23, 'awaiting_token', 'asha', 'Pasapalli ikat silk', 2.5);
select pg_temp.hold(24, 'reserved', 'c7', 'Sambalpuri cotton, maroon and cream', 3);

-- Reviews on completed orders
insert into public.reviews (order_id, customer_id, partner_id, rating, body, reviewer_name, partner_reply, reply_at)
select o.id, o.customer_id, o.partner_id, v.rating, v.body, split_part(o.customer_name, ' ', 1), v.reply, case when v.reply is not null then now() end
from (values (10, 5::smallint, 'Saree came back spotless, on the promised day.', 'Thank you!'),
             (11, 4::smallint, 'Neatly folded. Slightly late pickup.', null),
             (12, 5::smallint, 'Fast and cheap.', null),
             (13, 4::smallint, 'Good fit, needed one small change.', 'Glad we could fix it the same day.')) as v(n, rating, body, reply)
join public.orders o on o.id = pg_temp.sid('order', v.n::text);

-- ------------------------------------------------------------ customer data and admin extras
-- Asha's family and measurements; shared with shop 1 (so its staff can see them).
insert into public.family_members (id, customer_id, name, relation, gender, age_band) values
  (pg_temp.sid('family', 'asha-self'), pg_temp.sid('user', 'asha'), 'Asha', 'self', 'female', 'adult'),
  (pg_temp.sid('family', 'asha-mother'), pg_temp.sid('user', 'asha'), 'Kamala', 'parent', 'female', 'senior'),
  (pg_temp.sid('family', 'asha-daughter'), pg_temp.sid('user', 'asha'), 'Mitu', 'child', 'female', 'child'),
  (pg_temp.sid('family', 'rina-self'), pg_temp.sid('user', 'c1'), 'Rina', 'self', 'female', 'adult');
insert into public.measurement_sets (family_member_id, template_id, "values", display_unit, notes, created_by)
select pg_temp.sid('family', v.fm), t.id, v.vals::jsonb, 'in', v.notes, pg_temp.sid('user', v.who)
from (values
  ('asha-self', 'blouse', '{"bust": 864, "waist": 737, "shoulder": 356, "blouse_length": 381, "sleeve_length": 254, "armhole": 406}', 'Prefers deep back neck', 'asha'),
  ('asha-self', 'kurta_salwar', '{"bust": 864, "waist": 737, "hip": 965, "shoulder": 356, "kurta_length": 1067, "sleeve_length": 457}', null, 'asha'),
  ('asha-mother', 'blouse', '{"bust": 965, "waist": 864, "shoulder": 381, "blouse_length": 406, "sleeve_length": 305}', 'Elbow sleeves', 'asha'),
  ('rina-self', 'blouse', '{"bust": 838, "waist": 711, "shoulder": 343, "blouse_length": 368, "sleeve_length": 229}', null, 'c1')
) as v(fm, tpl, vals, notes, who)
join public.measurement_templates t on t.slug = v.tpl;
insert into public.measurement_shares (family_member_id, partner_id) values
  (pg_temp.sid('family', 'asha-self'), pg_temp.sid('shop', '1'));
update public.orders set family_member_id = pg_temp.sid('family', 'asha-self')
where id in (pg_temp.sid('order', '1'), pg_temp.sid('order', '2'), pg_temp.sid('order', '6'));

-- Runner EMP-04 is assigned two shop-1 orders (ready for when runners get access to assigned orders).
update public.orders set assigned_member_id = (select id from public.partner_members
  where partner_id = pg_temp.sid('shop', '1') and employee_code = 'EMP-04')
where id in (pg_temp.sid('order', '6'), pg_temp.sid('order', '9'));

-- Shop 1 is full on the day after tomorrow (ready-date preview skips it).
insert into public.capacity_overrides (partner_id, day, capacity) values (pg_temp.sid('shop', '1'), current_date + 2, 0);

-- Admin queue: a pending account deletion (cannot sign in) and an audit trail.
insert into public.account_deletions (user_id, requested_at, execute_after)
values (pg_temp.sid('user', 'c8'), now() - interval '2 hours', now() + interval '22 hours');
insert into public.audit_log (actor_id, action, entity, entity_id, reason, after)
values (pg_temp.sid('user', 'admin'), 'set_shop_status', 'partners', pg_temp.sid('shop', 'q5')::text, 'Repeated no-shows reported by customers', '{"status": "suspended"}'),
       (pg_temp.sid('user', 'admin'), 'review_document', 'partner_documents', pg_temp.sid('shop', 'q4')::text, 'Photo unreadable', '{"status": "rejected"}');

-- A few analytics events for the admin to read.
insert into public.analytics_events (user_id, app, name, props, created_at)
select pg_temp.sid('user', v.who), v.app, v.name, v.props::jsonb, now() - (v.mins || ' minutes')::interval
from (values ('asha', 'customer', 'app_open', '{}', 90), ('asha', 'customer', 'search', '{"group": "tailoring", "query_length": 6}', 88),
             ('asha', 'customer', 'partner_view', '{}', 85), ('c1', 'customer', 'app_open', '{}', 60),
             ('owner1', 'partner', 'app_open', '{}', 30)) v(who, app, name, props, mins);

-- Order history for shops 11-40, so the nightly metrics job computes real,
-- varied numbers (it needs >= 5 data points; typed-in metrics would be wiped
-- overnight). Shops 14, 21, 28, 35 stay "new" (no history); fabric shops sell
-- stock, not services, so they have none either.
create temp table hist (no int, n int, k int) on commit drop;
insert into hist select 100 + (m.n - 11) * 8 + k, m.n, k
from more_shops m, generate_series(1, 8) k
where m.n % 7 <> 0 and m.kind <> 'fabric' and (k <= 6 or m.n % 3 = 0);
select pg_temp.order_(h.no, (case when h.k <= 6 then 'completed' else 'expired' end)::public.order_status,
  'c' || (1 + (h.n + h.k) % 8), h.n,
  (select g.slug from public.services s join public.garment_types g on g.id = s.garment_type_id
   where s.partner_id = pg_temp.sid('shop', h.n::text) order by s.price_paise, g.slug limit 1),
  1, 2, ((3 + h.k * 3) || ' days')::interval)
from hist h;
-- Reply times vary by shop; every 4th shop delivered two orders late.
update public.order_events e set created_at = o.created_at + ((5 + (h.n * 7) % 45) || ' minutes')::interval
from hist h join public.orders o on o.id = pg_temp.sid('order', h.no::text)
where e.order_id = o.id and e.kind = 'status' and e.to_status = 'accepted' and h.k <= 6;
update public.orders o set delivered_at = o.delivered_at + interval '2 days'
from hist h where o.id = pg_temp.sid('order', h.no::text) and h.n % 4 = 0 and h.k in (2, 5);
insert into public.reviews (order_id, customer_id, partner_id, rating, body, reviewer_name)
select o.id, o.customer_id, o.partner_id, (5 - (h.n * h.k) % (1 + h.n % 3))::smallint,  -- some shops all 5s, some mixed
       (array['Neat work and on time.', 'Good, a little slow on the phone.', 'Very happy, will come again.',
              'Fair price.', 'Finishing could be better.'])[1 + (h.n * h.k) % 5],
       split_part(o.customer_name, ' ', 1)
from hist h join public.orders o on o.id = pg_temp.sid('order', h.no::text)
where h.k <= 6 and (h.n + h.k) % 4 <> 0;   -- not every order gets a review

-- Dummy public numbers so Call / WhatsApp show on shop pages. +91 1xxxx is
-- not a mobile series in India, so nothing real is dialled.
update public.partners
set phone_public = '+911234500' || lpad(substring(slug from '^seed-([0-9]+)-'), 3, '0')
where slug ~ '^seed-[0-9]+-' and status = 'live';

-- An upcoming holiday for the first shop, so the page shows one.
delete from public.partner_holidays where partner_id = pg_temp.sid('shop', '1');
insert into public.partner_holidays (partner_id, from_date, to_date, note)
values (pg_temp.sid('shop', '1'), (now() at time zone 'Asia/Kolkata')::date + 17, (now() at time zone 'Asia/Kolkata')::date + 19, 'Family wedding');

select private.refresh_partner_metrics();

select (select count(*) from public.partners where slug like 'seed-%') as shops,
       (select count(*) from public.services s join public.partners p on p.id = s.partner_id where p.slug like 'seed-%') as services,
       (select count(*) from public.catalogue_items c join public.partners p on p.id = c.partner_id where p.slug like 'seed-%') as items,
       (select count(*) from public.orders where code like 'BBS-____-9___') as orders,
       (select count(distinct status) from public.orders where code like 'BBS-____-9___') as statuses,
       (select count(*) from public.partners where slug like 'seed-q%') as queue_shops,
       (select count(distinct area_id) from public.partners where slug ~ '^seed-[0-9]') as shop_areas,
       (select count(*) from public.partners where slug ~ '^seed-[0-9]' and rating_avg is not null) as rated_shops,
       (select count(*) from auth.users where phone like '91900000000_') as test_logins;
commit;

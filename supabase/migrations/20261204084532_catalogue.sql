-- What shops sell (Section 2, step 4).
--   measurement_templates and garment_types (admin-managed, translated),
--   services (price, turnaround, daily capacity), capacity_overrides,
--   catalogue_items (fabric and other stock, with hold rules).
-- The ready-date calculation needs booked orders and lands with orders (step 6).

create type public.pricing_mode as enum ('fixed', 'from', 'per_kg', 'per_metre', 'per_piece', 'quote_only');
create type public.stock_status as enum ('in_stock', 'low', 'out');

-- ---------------------------------------------------------------- reference
-- fields: [{"key": "bust", "label": {"en": "Bust", ...}, "min_mm": 500,
--           "max_mm": 1600, "required": true}, ...]  (values stored in mm)
create function private.is_measurement_fields(j jsonb)
returns boolean
language sql
immutable
security invoker
set search_path = ''
as $$
  select jsonb_typeof(j) = 'array'
    and jsonb_array_length(j) between 1 and 40
    and not exists (
      select 1 from jsonb_array_elements(j) f
      where jsonb_typeof(f) <> 'object'
         or coalesce(f ->> 'key', '') !~ '^[a-z][a-z0-9_]{1,30}$'
         or not private.is_i18n(f -> 'label')
         or jsonb_typeof(f -> 'min_mm') <> 'number'
         or jsonb_typeof(f -> 'max_mm') <> 'number'
         or (f ->> 'min_mm')::numeric < 0
         or (f ->> 'min_mm')::numeric >= (f ->> 'max_mm')::numeric
         or jsonb_typeof(f -> 'required') <> 'boolean'
    )
    and (select count(distinct f ->> 'key') from jsonb_array_elements(j) f) = jsonb_array_length(j);
$$;

create table public.measurement_templates (
  id smallint generated always as identity primary key,
  slug text not null unique check (slug ~ '^[a-z0-9]+(_[a-z0-9]+)*$'),
  name jsonb not null check (private.is_i18n(name)),
  fields jsonb not null check (private.is_measurement_fields(fields)),
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.garment_types (
  id smallint generated always as identity primary key,
  category_id smallint not null references public.service_categories (id),
  slug text not null unique check (slug ~ '^[a-z0-9]+(_[a-z0-9]+)*$'),
  name jsonb not null check (private.is_i18n(name)),
  measurement_template_id smallint references public.measurement_templates (id),
  sort smallint not null default 0,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index garment_types_category_idx on public.garment_types (category_id);
create index garment_types_template_idx on public.garment_types (measurement_template_id);

create trigger measurement_templates_touch before update on public.measurement_templates
for each row execute function private.touch_updated_at();
create trigger garment_types_touch before update on public.garment_types
for each row execute function private.touch_updated_at();

alter table public.measurement_templates enable row level security;
alter table public.garment_types enable row level security;
create policy "Anyone reads measurement templates" on public.measurement_templates for select to anon, authenticated using (true);
create policy "Super admins add measurement templates" on public.measurement_templates for insert to authenticated
  with check ((select private.is_super_admin()));
create policy "Super admins edit measurement templates" on public.measurement_templates for update to authenticated
  using ((select private.is_super_admin())) with check ((select private.is_super_admin()));
create policy "Anyone reads garment types" on public.garment_types for select to anon, authenticated using (true);
create policy "Super admins add garment types" on public.garment_types for insert to authenticated
  with check ((select private.is_super_admin()));
create policy "Super admins edit garment types" on public.garment_types for update to authenticated
  using ((select private.is_super_admin())) with check ((select private.is_super_admin()));
revoke all on table public.measurement_templates, public.garment_types from anon, authenticated;
grant select on table public.measurement_templates, public.garment_types to anon, authenticated;
grant insert, update on table public.measurement_templates, public.garment_types to authenticated;

-- ---------------------------------------------------------------- services
create table public.services (
  id uuid primary key default gen_random_uuid(),
  partner_id uuid not null references public.partners (id) on delete cascade,
  category_id smallint not null references public.service_categories (id),
  garment_type_id smallint references public.garment_types (id),
  custom_name text check (length(btrim(custom_name)) between 2 and 80),   -- shop's own wording
  flow_type public.flow_type not null,
  pricing_mode public.pricing_mode not null,
  price_paise bigint check (price_paise >= 0),
  turnaround_days smallint not null check (turnaround_days between 0 and 90),
  daily_capacity smallint not null check (daily_capacity between 1 and 1000),
  express_allowed boolean not null default false,
  active boolean not null default true,
  version integer not null default 1,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (garment_type_id is not null or custom_name is not null),
  check ((pricing_mode = 'quote_only') = (price_paise is null)),
  check (flow_type <> 'catalogue')   -- stock is sold as catalogue_items
);
create index services_partner_idx on public.services (partner_id, active);
create index services_category_idx on public.services (category_id);
create index services_garment_idx on public.services (garment_type_id);
create index services_custom_name_trgm_idx on public.services using gin (custom_name extensions.gin_trgm_ops);

-- A service must be in one of the shop's categories, use a flow the category
-- allows, and its garment type must belong to that category. Price changes
-- bump version (orders keep the price they were made at).
create function private.services_validate()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not exists (select 1 from public.partner_categories
                 where partner_id = new.partner_id and category_id = new.category_id) then
    raise exception 'the shop does not offer this category' using errcode = '23514';
  end if;
  if not exists (select 1 from public.service_categories
                 where id = new.category_id and new.flow_type = any (flow_types)) then
    raise exception 'this category does not use flow %', new.flow_type using errcode = '23514';
  end if;
  if new.garment_type_id is not null and not exists (
      select 1 from public.garment_types where id = new.garment_type_id and category_id = new.category_id) then
    raise exception 'garment type is not in this category' using errcode = '23514';
  end if;
  if tg_op = 'UPDATE' then
    if new.partner_id <> old.partner_id then
      raise exception 'a service cannot move to another shop' using errcode = '23514';
    end if;
    if (new.price_paise, new.pricing_mode) is distinct from (old.price_paise, old.pricing_mode) then
      new.version := old.version + 1;
    else
      new.version := old.version;
    end if;
  end if;
  return new;
end;
$$;
revoke execute on function private.services_validate() from public, anon, authenticated;
create trigger services_validate before insert or update on public.services
for each row execute function private.services_validate();
create trigger services_touch before update on public.services
for each row execute function private.touch_updated_at();

-- Capacity for one day (festival rush, short-staffed). service_id null = every
-- service that day; 0 = take nothing that day.
create table public.capacity_overrides (
  id bigint generated always as identity primary key,
  partner_id uuid not null references public.partners (id) on delete cascade,
  day date not null,
  service_id uuid references public.services (id) on delete cascade,
  capacity smallint not null check (capacity between 0 and 1000),
  unique nulls not distinct (partner_id, day, service_id)
);
create index capacity_overrides_service_idx on public.capacity_overrides (service_id);

-- ---------------------------------------------------------------- catalogue
create table public.catalogue_items (
  id uuid primary key default gen_random_uuid(),
  partner_id uuid not null references public.partners (id) on delete cascade,
  category_id smallint not null references public.service_categories (id),
  name text not null check (length(btrim(name)) between 2 and 100),
  description text check (length(description) <= 1000),
  photos text[] not null default '{}' check (cardinality(photos) <= 10),   -- work-photos/<partner_id>/...
  price_paise bigint not null check (price_paise >= 0),
  unit text not null check (unit in ('metre', 'piece', 'set')),
  stock_status public.stock_status not null default 'in_stock',
  attributes jsonb not null default '{}' check (jsonb_typeof(attributes) = 'object'),  -- fabric, origin, width_cm...
  hold_policy public.hold_policy,                -- null = the shop's setting
  token_paise bigint check (token_paise > 0),    -- null = the shop's setting
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (hold_policy is distinct from 'token_required' or token_paise is not null)
);
comment on table public.catalogue_items is 'Stock sold at the shop (Flow C). No returns in v1: shown before booking.';
create index catalogue_items_partner_idx on public.catalogue_items (partner_id, active);
create index catalogue_items_category_idx on public.catalogue_items (category_id);
create index catalogue_items_name_trgm_idx on public.catalogue_items using gin (name extensions.gin_trgm_ops);

create function private.catalogue_items_validate()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not exists (select 1 from public.partner_categories pc join public.service_categories c on c.id = pc.category_id
                 where pc.partner_id = new.partner_id and pc.category_id = new.category_id
                   and 'catalogue' = any (c.flow_types)) then
    raise exception 'the shop does not sell stock in this category' using errcode = '23514';
  end if;
  if tg_op = 'UPDATE' and new.partner_id <> old.partner_id then
    raise exception 'an item cannot move to another shop' using errcode = '23514';
  end if;
  if exists (select 1 from unnest(new.photos) p where p !~ ('^' || new.partner_id::text || '/')) then
    raise exception 'photos must be in the shop''s own folder' using errcode = '23514';
  end if;
  return new;
end;
$$;
revoke execute on function private.catalogue_items_validate() from public, anon, authenticated;
create trigger catalogue_items_validate before insert or update on public.catalogue_items
for each row execute function private.catalogue_items_validate();
create trigger catalogue_items_touch before update on public.catalogue_items
for each row execute function private.touch_updated_at();

-- ---------------------------------------------------------------- RLS
alter table public.services enable row level security;
alter table public.capacity_overrides enable row level security;
alter table public.catalogue_items enable row level security;

create policy "Anon reads active services of live shops" on public.services for select to anon
  using (active and (select private.is_live_shop(partner_id)));
create policy "Services: live and active, own shop, or admin" on public.services for select to authenticated
  using ((active and (select private.is_live_shop(partner_id)))
         or (select private.has_shop_permission(partner_id, 'view_shop')) or (select private.is_admin()));
create policy "Price editors add services" on public.services for insert to authenticated
  with check ((select private.has_shop_permission(partner_id, 'edit_prices')));
create policy "Price editors change services" on public.services for update to authenticated
  using ((select private.has_shop_permission(partner_id, 'edit_prices')))
  with check ((select private.has_shop_permission(partner_id, 'edit_prices')));
revoke all on table public.services from anon, authenticated;
grant select on table public.services to anon, authenticated;
grant insert (partner_id, category_id, garment_type_id, custom_name, flow_type, pricing_mode, price_paise,
              turnaround_days, daily_capacity, express_allowed, active),
      update (garment_type_id, custom_name, pricing_mode, price_paise, turnaround_days, daily_capacity,
              express_allowed, active)
  on table public.services to authenticated;   -- deactivate, never delete (orders point at services)

create policy "Shop members read capacity overrides; admins all" on public.capacity_overrides for select to authenticated
  using ((select private.has_shop_permission(partner_id, 'view_shop')) or (select private.is_admin()));
create policy "Hours editors add capacity overrides" on public.capacity_overrides for insert to authenticated
  with check ((select private.has_shop_permission(partner_id, 'edit_hours')));
create policy "Hours editors change capacity overrides" on public.capacity_overrides for update to authenticated
  using ((select private.has_shop_permission(partner_id, 'edit_hours')))
  with check ((select private.has_shop_permission(partner_id, 'edit_hours')));
create policy "Hours editors remove capacity overrides" on public.capacity_overrides for delete to authenticated
  using ((select private.has_shop_permission(partner_id, 'edit_hours')));
revoke all on table public.capacity_overrides from anon, authenticated;
grant select, delete on table public.capacity_overrides to authenticated;
grant insert (partner_id, day, service_id, capacity), update (capacity) on table public.capacity_overrides to authenticated;

create policy "Anon reads active items of live shops" on public.catalogue_items for select to anon
  using (active and (select private.is_live_shop(partner_id)));
create policy "Items: live and active, own shop, or admin" on public.catalogue_items for select to authenticated
  using ((active and (select private.is_live_shop(partner_id)))
         or (select private.has_shop_permission(partner_id, 'view_shop')) or (select private.is_admin()));
create policy "Price editors add items" on public.catalogue_items for insert to authenticated
  with check ((select private.has_shop_permission(partner_id, 'edit_prices')));
create policy "Price editors change items" on public.catalogue_items for update to authenticated
  using ((select private.has_shop_permission(partner_id, 'edit_prices')))
  with check ((select private.has_shop_permission(partner_id, 'edit_prices')));
revoke all on table public.catalogue_items from anon, authenticated;
grant select on table public.catalogue_items to anon, authenticated;
grant insert (partner_id, category_id, name, description, photos, price_paise, unit, stock_status, attributes,
              hold_policy, token_paise, active),
      update (name, description, photos, price_paise, unit, stock_status, attributes, hold_policy, token_paise, active)
  on table public.catalogue_items to authenticated;

-- ---------------------------------------------------------------- seed
-- TODO(l10n-review): every Odia/Hindi label below is a machine draft.
insert into public.measurement_templates (slug, name, fields) values
('blouse', '{"en": "Blouse", "or": "ବ୍ଲାଉଜ୍", "hi": "ब्लाउज़"}', '[
  {"key": "bust", "label": {"en": "Bust", "or": "ଛାତି", "hi": "छाती"}, "min_mm": 500, "max_mm": 1700, "required": true},
  {"key": "waist", "label": {"en": "Waist", "or": "କଟି", "hi": "कमर"}, "min_mm": 400, "max_mm": 1700, "required": true},
  {"key": "shoulder", "label": {"en": "Shoulder", "or": "କାନ୍ଧ", "hi": "कंधा"}, "min_mm": 250, "max_mm": 600, "required": true},
  {"key": "blouse_length", "label": {"en": "Blouse length", "or": "ବ୍ଲାଉଜ୍ ଲମ୍ବ", "hi": "ब्लाउज़ की लंबाई"}, "min_mm": 250, "max_mm": 700, "required": true},
  {"key": "sleeve_length", "label": {"en": "Sleeve length", "or": "ହାତ ଲମ୍ବ", "hi": "आस्तीन की लंबाई"}, "min_mm": 50, "max_mm": 700, "required": true},
  {"key": "sleeve_round", "label": {"en": "Sleeve round", "or": "ହାତ ଗୋଲେଇ", "hi": "आस्तीन की गोलाई"}, "min_mm": 150, "max_mm": 600, "required": false},
  {"key": "armhole", "label": {"en": "Armhole", "or": "ବାହୁମୂଳ", "hi": "आर्महोल"}, "min_mm": 250, "max_mm": 650, "required": false},
  {"key": "front_neck", "label": {"en": "Front neck depth", "or": "ଆଗ ବେକ ଗଭୀରତା", "hi": "आगे गले की गहराई"}, "min_mm": 50, "max_mm": 350, "required": false},
  {"key": "back_neck", "label": {"en": "Back neck depth", "or": "ପଛ ବେକ ଗଭୀରତା", "hi": "पीछे गले की गहराई"}, "min_mm": 50, "max_mm": 400, "required": false}
]'),
('kurta_salwar', '{"en": "Kurta and salwar", "or": "କୁର୍ତ୍ତା ଓ ସାଲୱାର", "hi": "कुर्ता और सलवार"}', '[
  {"key": "bust", "label": {"en": "Bust / chest", "or": "ଛାତି", "hi": "छाती"}, "min_mm": 500, "max_mm": 1800, "required": true},
  {"key": "waist", "label": {"en": "Waist", "or": "କଟି", "hi": "कमर"}, "min_mm": 400, "max_mm": 1800, "required": true},
  {"key": "hip", "label": {"en": "Hip", "or": "ନିତମ୍ବ", "hi": "कूल्हा"}, "min_mm": 500, "max_mm": 1900, "required": true},
  {"key": "shoulder", "label": {"en": "Shoulder", "or": "କାନ୍ଧ", "hi": "कंधा"}, "min_mm": 250, "max_mm": 650, "required": true},
  {"key": "kurta_length", "label": {"en": "Kurta length", "or": "କୁର୍ତ୍ତା ଲମ୍ବ", "hi": "कुर्ते की लंबाई"}, "min_mm": 400, "max_mm": 1500, "required": true},
  {"key": "sleeve_length", "label": {"en": "Sleeve length", "or": "ହାତ ଲମ୍ବ", "hi": "आस्तीन की लंबाई"}, "min_mm": 50, "max_mm": 800, "required": true},
  {"key": "bottom_length", "label": {"en": "Salwar / pant length", "or": "ସାଲୱାର ଲମ୍ବ", "hi": "सलवार की लंबाई"}, "min_mm": 600, "max_mm": 1300, "required": false},
  {"key": "bottom_round", "label": {"en": "Bottom opening", "or": "ତଳ ଗୋଲେଇ", "hi": "मोहरी"}, "min_mm": 150, "max_mm": 700, "required": false}
]'),
('shirt', '{"en": "Shirt", "or": "ସାର୍ଟ", "hi": "शर्ट"}', '[
  {"key": "chest", "label": {"en": "Chest", "or": "ଛାତି", "hi": "छाती"}, "min_mm": 600, "max_mm": 1800, "required": true},
  {"key": "waist", "label": {"en": "Waist", "or": "କଟି", "hi": "कमर"}, "min_mm": 500, "max_mm": 1800, "required": true},
  {"key": "shoulder", "label": {"en": "Shoulder", "or": "କାନ୍ଧ", "hi": "कंधा"}, "min_mm": 300, "max_mm": 650, "required": true},
  {"key": "shirt_length", "label": {"en": "Shirt length", "or": "ସାର୍ଟ ଲମ୍ବ", "hi": "शर्ट की लंबाई"}, "min_mm": 500, "max_mm": 1000, "required": true},
  {"key": "sleeve_length", "label": {"en": "Sleeve length", "or": "ହାତ ଲମ୍ବ", "hi": "आस्तीन की लंबाई"}, "min_mm": 150, "max_mm": 800, "required": true},
  {"key": "collar", "label": {"en": "Collar", "or": "କଲର", "hi": "कॉलर"}, "min_mm": 300, "max_mm": 550, "required": false}
]'),
('trousers', '{"en": "Trousers", "or": "ପ୍ୟାଣ୍ଟ", "hi": "पैंट"}', '[
  {"key": "waist", "label": {"en": "Waist", "or": "କଟି", "hi": "कमर"}, "min_mm": 500, "max_mm": 1700, "required": true},
  {"key": "hip", "label": {"en": "Hip", "or": "ନିତମ୍ବ", "hi": "कूल्हा"}, "min_mm": 600, "max_mm": 1900, "required": true},
  {"key": "length", "label": {"en": "Length", "or": "ଲମ୍ବ", "hi": "लंबाई"}, "min_mm": 600, "max_mm": 1300, "required": true},
  {"key": "inseam", "label": {"en": "Inseam", "or": "ଭିତର ଲମ୍ବ", "hi": "अंदर की लंबाई"}, "min_mm": 400, "max_mm": 1000, "required": false},
  {"key": "thigh", "label": {"en": "Thigh", "or": "ଜଙ୍ଘ", "hi": "जांघ"}, "min_mm": 350, "max_mm": 1000, "required": false},
  {"key": "bottom_round", "label": {"en": "Bottom opening", "or": "ତଳ ଗୋଲେଇ", "hi": "मोहरी"}, "min_mm": 250, "max_mm": 700, "required": false}
]'),
('kids_frock', '{"en": "Kids frock", "or": "ପିଲାଙ୍କ ଫ୍ରକ୍", "hi": "बच्चों का फ्रॉक"}', '[
  {"key": "chest", "label": {"en": "Chest", "or": "ଛାତି", "hi": "छाती"}, "min_mm": 400, "max_mm": 900, "required": true},
  {"key": "waist", "label": {"en": "Waist", "or": "କଟି", "hi": "कमर"}, "min_mm": 350, "max_mm": 900, "required": true},
  {"key": "length", "label": {"en": "Length", "or": "ଲମ୍ବ", "hi": "लंबाई"}, "min_mm": 300, "max_mm": 1100, "required": true},
  {"key": "shoulder", "label": {"en": "Shoulder", "or": "କାନ୍ଧ", "hi": "कंधा"}, "min_mm": 150, "max_mm": 400, "required": false}
]');

insert into public.garment_types (category_id, slug, name, measurement_template_id, sort)
select c.id, v.slug, v.name::jsonb, t.id, v.sort
from (values
  ('tailoring',  'blouse',          '{"en": "Blouse", "or": "ବ୍ଲାଉଜ୍", "hi": "ब्लाउज़"}', 'blouse', 1),
  ('tailoring',  'salwar_kameez',   '{"en": "Salwar kameez", "or": "ସାଲୱାର କାମିଜ୍", "hi": "सलवार कमीज़"}', 'kurta_salwar', 2),
  ('tailoring',  'kurta',           '{"en": "Kurta", "or": "କୁର୍ତ୍ତା", "hi": "कुर्ता"}', 'kurta_salwar', 3),
  ('tailoring',  'lehenga',         '{"en": "Lehenga", "or": "ଲେହେଙ୍ଗା", "hi": "लहंगा"}', 'kurta_salwar', 4),
  ('tailoring',  'petticoat',       '{"en": "Petticoat", "or": "ସାୟା", "hi": "पेटीकोट"}', null, 5),
  ('tailoring',  'shirt',           '{"en": "Shirt", "or": "ସାର୍ଟ", "hi": "शर्ट"}', 'shirt', 6),
  ('tailoring',  'trousers',        '{"en": "Trousers", "or": "ପ୍ୟାଣ୍ଟ", "hi": "पैंट"}', 'trousers', 7),
  ('tailoring',  'kids_frock',      '{"en": "Kids frock", "or": "ପିଲାଙ୍କ ଫ୍ରକ୍", "hi": "बच्चों का फ्रॉक"}', 'kids_frock', 8),
  ('alteration', 'hemming',         '{"en": "Hemming", "or": "ହେମିଂ", "hi": "तुरपाई"}', null, 1),
  ('alteration', 'fitting',         '{"en": "Fitting (take in / let out)", "or": "ଫିଟିଂ", "hi": "फिटिंग"}', null, 2),
  ('alteration', 'zip_replacement', '{"en": "Zip replacement", "or": "ଜିପ୍ ବଦଳ", "hi": "ज़िप बदलना"}', null, 3),
  ('alteration', 'fall_pico',       '{"en": "Saree fall and pico", "or": "ଶାଢ଼ୀ ଫଲ୍ ଓ ପିକୋ", "hi": "साड़ी फॉल और पिको"}', null, 4),
  ('laundry',    'wash_fold',       '{"en": "Wash and fold", "or": "ଧୁଆ ଓ ଭାଙ୍ଗ", "hi": "धुलाई और तह"}', null, 1),
  ('laundry',    'wash_iron',       '{"en": "Wash and iron", "or": "ଧୁଆ ଓ ଇସ୍ତ୍ରୀ", "hi": "धुलाई और प्रेस"}', null, 2),
  ('laundry',    'iron_only',       '{"en": "Iron only", "or": "କେବଳ ଇସ୍ତ୍ରୀ", "hi": "सिर्फ़ प्रेस"}', null, 3),
  ('dry_clean',  'saree_dry_clean', '{"en": "Saree", "or": "ଶାଢ଼ୀ", "hi": "साड़ी"}', null, 1),
  ('dry_clean',  'suit_dry_clean',  '{"en": "Suit / blazer", "or": "ସୁଟ୍", "hi": "सूट"}', null, 2),
  ('dry_clean',  'lehenga_dry_clean', '{"en": "Lehenga", "or": "ଲେହେଙ୍ଗା", "hi": "लहंगा"}', null, 3),
  ('embroidery', 'aari_work',       '{"en": "Aari work", "or": "ଆରି କାମ", "hi": "आरी का काम"}', null, 1),
  ('embroidery', 'zari_border',     '{"en": "Zari border", "or": "ଜରି ବର୍ଡର", "hi": "ज़री बॉर्डर"}', null, 2),
  ('embroidery', 'hand_embroidery', '{"en": "Hand embroidery", "or": "ହାତ ଏମ୍ବ୍ରଏଡେରୀ", "hi": "हाथ की कढ़ाई"}', null, 3)
) as v(category, slug, name, template, sort)
join public.service_categories c on c.slug = v.category
left join public.measurement_templates t on t.slug = v.template;

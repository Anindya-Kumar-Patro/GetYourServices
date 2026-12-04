-- Foundation for everything else (Section 2, step 2).
--   private schema for helpers, translated-name check, languages,
--   states > cities > areas, profiles (+ auth.users triggers), platform
--   admins (MFA required), consents (DPDP), audit log, timer settings.
-- Design: docs/SCHEMA.md. Every table: RLS on, explicit grants.

-- ---------------------------------------------------------------- schemas
-- Helpers live in `private`, which the Data API never exposes.
create schema if not exists private;
revoke all on schema private from public;

create extension if not exists pg_trgm with schema extensions;

-- Keeps updated_at honest. Trigger-only.
create function private.touch_updated_at()
returns trigger
language plpgsql
security invoker
set search_path = ''
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;
revoke execute on function private.touch_updated_at() from public, anon, authenticated;

-- A translated name: {"en": "...", "or": "...", ...}. English is required
-- (the last fallback); every other key is a language code with a non-empty
-- string. A new language never needs a schema change.
create function private.is_i18n(j jsonb)
returns boolean
language sql
immutable
security invoker
set search_path = ''
as $$
  select jsonb_typeof(j) = 'object'
    and coalesce(length(btrim(j ->> 'en')), 0) > 0
    and not exists (
      select 1 from jsonb_each(j) e
      where e.key !~ '^[a-z]{2,3}$'
         or jsonb_typeof(e.value) <> 'string'
         or length(btrim(e.value #>> '{}')) = 0
    );
$$;

-- ---------------------------------------------------------------- admins
create type public.admin_role as enum ('super_admin', 'support');

create table public.platform_admins (
  user_id uuid primary key references auth.users (id) on delete cascade,
  role public.admin_role not null,
  granted_by uuid references auth.users (id) on delete set null,
  granted_at timestamptz not null default now(),
  note text
);
comment on table public.platform_admins is
  'Our team. Granted only with tool/grant_admin.sh (SQL), never from an app.';
create index platform_admins_granted_by_idx on public.platform_admins (granted_by);

-- The caller's admin role, but only in an MFA-verified session (aal2).
-- security definer: reads platform_admins without needing a policy for it.
create function private.admin_role()
returns public.admin_role
language sql
stable
security definer
set search_path = ''
as $$
  select pa.role
  from public.platform_admins pa
  where pa.user_id = (select auth.uid())
    and coalesce((select auth.jwt()) ->> 'aal', '') = 'aal2';
$$;

-- SQL-standard bodies (begin atomic) bind private.admin_role() when created,
-- so callers need execute on it but no usage on the private schema.
create function private.is_admin()
returns boolean
language sql
stable
security invoker
set search_path = ''
begin atomic
  select private.admin_role() is not null;
end;

create function private.is_super_admin()
returns boolean
language sql
stable
security invoker
set search_path = ''
begin atomic
  select private.admin_role() = 'super_admin'::public.admin_role;
end;

revoke execute on function private.admin_role(), private.is_admin(), private.is_super_admin() from public;
grant execute on function private.admin_role(), private.is_admin(), private.is_super_admin() to anon, authenticated;

alter table public.platform_admins enable row level security;
-- The admin app asks "am I an admin?" before MFA, so a user sees own row.
create policy "Users see their own admin row"
on public.platform_admins for select to authenticated
using ((select auth.uid()) = user_id);
revoke all on table public.platform_admins from anon, authenticated;
grant select on table public.platform_admins to authenticated;

-- ---------------------------------------------------------------- audit
create table public.audit_log (
  id bigint generated always as identity primary key,
  actor_id uuid references auth.users (id) on delete set null,
  action text not null,
  entity text not null,
  entity_id text,
  before jsonb,
  after jsonb,
  reason text,
  created_at timestamptz not null default now()
);
comment on table public.audit_log is
  'Admin and sensitive actions. Written only by functions; admins read.';
create index audit_log_entity_idx on public.audit_log (entity, entity_id);
create index audit_log_actor_idx on public.audit_log (actor_id);
create index audit_log_created_idx on public.audit_log (created_at desc);

alter table public.audit_log enable row level security;
create policy "Admins read the audit log"
on public.audit_log for select to authenticated
using ((select private.is_admin()));
revoke all on table public.audit_log from anon, authenticated;
grant select on table public.audit_log to authenticated;

-- Functions call this to record an action; never exposed.
create function private.audit(
  p_action text, p_entity text, p_entity_id text,
  p_before jsonb, p_after jsonb, p_reason text
)
returns void
language sql
security definer
set search_path = ''
as $$
  insert into public.audit_log (actor_id, action, entity, entity_id, before, after, reason)
  values ((select auth.uid()), p_action, p_entity, p_entity_id, p_before, p_after, p_reason);
$$;
revoke execute on function private.audit(text, text, text, jsonb, jsonb, text) from public, anon, authenticated;

-- ---------------------------------------------------------------- places
create table public.languages (
  code text primary key check (code ~ '^[a-z]{2,3}$'),
  native_name text not null,
  english_name text not null,
  script text not null check (script ~ '^[A-Z][a-z]{3}$'), -- ISO 15924
  sort smallint not null default 0,
  active boolean not null default true
);
comment on table public.languages is
  'Languages the apps offer. Adding one: a row here + ARB file + font + WhatsApp templates.';

create table public.states (
  id smallint generated always as identity primary key,
  code text not null unique check (code ~ '^[A-Z]{2}$'),
  name jsonb not null check (private.is_i18n(name)),
  default_language text not null references public.languages (code),
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index states_default_language_idx on public.states (default_language);

create table public.cities (
  id smallint generated always as identity primary key,
  state_id smallint not null references public.states (id),
  slug text not null unique check (slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$'),
  -- Order-code prefix, e.g. BBS-2612-0042.
  code text not null unique check (code ~ '^[A-Z]{3}$'),
  name jsonb not null check (private.is_i18n(name)),
  timezone text not null default 'Asia/Kolkata',
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index cities_state_idx on public.cities (state_id);

create table public.areas (
  id integer generated always as identity primary key,
  city_id smallint not null references public.cities (id),
  slug text not null check (slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$'),
  name jsonb not null check (private.is_i18n(name)),
  sort smallint not null default 0,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (city_id, slug)
);

create trigger states_touch before update on public.states
for each row execute function private.touch_updated_at();
create trigger cities_touch before update on public.cities
for each row execute function private.touch_updated_at();
create trigger areas_touch before update on public.areas
for each row execute function private.touch_updated_at();

-- Everyone reads (pickers work before sign-in); super admins add and edit;
-- nobody deletes (deactivate instead, rows are referenced).
alter table public.languages enable row level security;
alter table public.states enable row level security;
alter table public.cities enable row level security;
alter table public.areas enable row level security;

create policy "Anyone reads languages" on public.languages for select to anon, authenticated using (true);
create policy "Super admins add languages" on public.languages for insert to authenticated with check ((select private.is_super_admin()));
create policy "Super admins edit languages" on public.languages for update to authenticated
  using ((select private.is_super_admin())) with check ((select private.is_super_admin()));

create policy "Anyone reads states" on public.states for select to anon, authenticated using (true);
create policy "Super admins add states" on public.states for insert to authenticated with check ((select private.is_super_admin()));
create policy "Super admins edit states" on public.states for update to authenticated
  using ((select private.is_super_admin())) with check ((select private.is_super_admin()));

create policy "Anyone reads cities" on public.cities for select to anon, authenticated using (true);
create policy "Super admins add cities" on public.cities for insert to authenticated with check ((select private.is_super_admin()));
create policy "Super admins edit cities" on public.cities for update to authenticated
  using ((select private.is_super_admin())) with check ((select private.is_super_admin()));

create policy "Anyone reads areas" on public.areas for select to anon, authenticated using (true);
create policy "Super admins add areas" on public.areas for insert to authenticated with check ((select private.is_super_admin()));
create policy "Super admins edit areas" on public.areas for update to authenticated
  using ((select private.is_super_admin())) with check ((select private.is_super_admin()));

revoke all on table public.languages, public.states, public.cities, public.areas from anon, authenticated;
grant select on table public.languages, public.states, public.cities, public.areas to anon, authenticated;
grant insert, update on table public.languages, public.states, public.cities, public.areas to authenticated;

-- ---------------------------------------------------------------- profiles
create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  display_name text check (display_name is null or length(btrim(display_name)) between 1 and 80),
  -- Verified mobile, E.164. Mirrored from auth.users after the WhatsApp OTP;
  -- users cannot write it directly.
  phone text check (phone ~ '^\+[1-9][0-9]{7,14}$'),
  phone_verified_at timestamptz,
  language text references public.languages (code),
  area_id integer references public.areas (id),
  onboarded_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
comment on column public.profiles.phone is 'PII: never log, never put in notifications payloads or analytics.';
create index profiles_area_idx on public.profiles (area_id);
create index profiles_language_idx on public.profiles (language);

create trigger profiles_touch before update on public.profiles
for each row execute function private.touch_updated_at();

alter table public.profiles enable row level security;
create policy "Users read their own profile" on public.profiles for select to authenticated
  using ((select auth.uid()) = id);
create policy "Admins read profiles" on public.profiles for select to authenticated
  using ((select private.is_admin()));
create policy "Users edit their own profile" on public.profiles for update to authenticated
  using ((select auth.uid()) = id) with check ((select auth.uid()) = id);
revoke all on table public.profiles from anon, authenticated;
grant select on table public.profiles to authenticated;
-- Column grant: phone and the verification time are not user-writable.
grant update (display_name, language, area_id, onboarded_at) on table public.profiles to authenticated;

-- auth.users stores the phone without "+"; normalise to E.164.
create function private.e164(p text)
returns text
language sql
immutable
security invoker
set search_path = ''
as $$
  select case
    when p is null or btrim(p) = '' then null
    when left(p, 1) = '+' then p
    else '+' || p
  end;
$$;

create function private.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, phone, phone_verified_at)
  values (
    new.id,
    case when new.phone_confirmed_at is not null then private.e164(new.phone) end,
    new.phone_confirmed_at
  );
  return new;
end;
$$;

-- A phone is mirrored only once it is confirmed (WhatsApp OTP passed).
create function private.sync_user_phone()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.profiles
  set phone = case when new.phone_confirmed_at is not null then private.e164(new.phone) end,
      phone_verified_at = case when new.phone_confirmed_at is not null and nullif(btrim(new.phone), '') is not null
                               then new.phone_confirmed_at end
  where id = new.id;
  return new;
end;
$$;
revoke execute on function private.handle_new_user(), private.sync_user_phone() from public, anon, authenticated;

create trigger on_auth_user_created
after insert on auth.users
for each row execute function private.handle_new_user();

create trigger on_auth_user_phone_changed
after update of phone, phone_confirmed_at on auth.users
for each row
when (old.phone is distinct from new.phone or old.phone_confirmed_at is distinct from new.phone_confirmed_at)
execute function private.sync_user_phone();

-- ---------------------------------------------------------------- consents
-- India's DPDP Act: record what each person agreed to, and let them
-- withdraw. Append-only; the latest row per purpose is the current state.
-- Measurement sharing with a shop is recorded per shop in measurement_shares.
create type public.consent_purpose as enum ('terms', 'privacy_policy', 'whatsapp_updates', 'marketing');

create table public.consents (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  purpose public.consent_purpose not null,
  granted boolean not null,
  policy_version text not null check (length(btrim(policy_version)) between 1 and 20),
  source text not null check (source in ('customer_app', 'partner_app', 'admin_web')),
  created_at timestamptz not null default now()
);
create index consents_user_purpose_idx on public.consents (user_id, purpose, created_at desc);

alter table public.consents enable row level security;
create policy "Users read their own consents" on public.consents for select to authenticated
  using ((select auth.uid()) = user_id);
create policy "Users record their own consents" on public.consents for insert to authenticated
  with check ((select auth.uid()) = user_id);
create policy "Admins read consents" on public.consents for select to authenticated
  using ((select private.is_admin()));
revoke all on table public.consents from anon, authenticated;
grant select on table public.consents to authenticated;
grant insert (user_id, purpose, granted, policy_version, source) on table public.consents to authenticated;

-- ---------------------------------------------------------------- app_config
-- Timers and thresholds (decided 2026-12-04). Admin-editable.
alter table public.app_config
  add column request_reply_minutes smallint not null default 60
    check (request_reply_minutes between 5 and 1440),   -- counted in shop opening time
  add column quote_valid_hours smallint not null default 24
    check (quote_valid_hours between 1 and 168),
  add column token_confirm_minutes smallint not null default 30
    check (token_confirm_minutes between 5 and 240),
  add column over_estimate_pct smallint not null default 15
    check (over_estimate_pct between 0 and 100),
  add column auto_complete_hours smallint not null default 72
    check (auto_complete_hours between 1 and 720),
  add column staff_revert_minutes smallint not null default 30
    check (staff_revert_minutes between 0 and 1440);

create policy "Super admins edit app config" on public.app_config for update to authenticated
  using ((select private.is_super_admin())) with check ((select private.is_super_admin()));
grant update (min_version, maintenance_mode, request_reply_minutes, quote_valid_hours,
              token_confirm_minutes, over_estimate_pct, auto_complete_hours, staff_revert_minutes)
  on table public.app_config to authenticated;

-- ---------------------------------------------------------------- seed
-- Reference data every environment needs. Odia/Hindi names are machine
-- drafts: TODO(l10n-review) — fix with an update migration or the admin panel.
insert into public.languages (code, native_name, english_name, script, sort) values
  ('en', 'English', 'English', 'Latn', 1),
  ('or', 'ଓଡ଼ିଆ', 'Odia', 'Orya', 2),
  ('hi', 'हिन्दी', 'Hindi', 'Deva', 3);

insert into public.states (code, name, default_language) values
  ('OD', '{"en": "Odisha", "or": "ଓଡ଼ିଶା", "hi": "ओडिशा"}', 'or');

insert into public.cities (state_id, slug, code, name)
select id, 'bhubaneswar', 'BBS', '{"en": "Bhubaneswar", "or": "ଭୁବନେଶ୍ୱର", "hi": "भुवनेश्वर"}'
from public.states where code = 'OD';

insert into public.areas (city_id, slug, name, sort)
select c.id, v.slug, v.name::jsonb, v.sort
from public.cities c, (values
  ('saheed-nagar', '{"en": "Saheed Nagar", "or": "ସହିଦ ନଗର", "hi": "शहीद नगर"}', 1),
  ('nayapalli', '{"en": "Nayapalli", "or": "ନୟାପଲ୍ଲୀ", "hi": "नयापल्ली"}', 2),
  ('chandrasekharpur', '{"en": "Chandrasekharpur", "or": "ଚନ୍ଦ୍ରଶେଖରପୁର", "hi": "चंद्रशेखरपुर"}', 3),
  ('patia', '{"en": "Patia", "or": "ପଟିଆ", "hi": "पटिया"}', 4),
  ('jaydev-vihar', '{"en": "Jaydev Vihar", "or": "ଜୟଦେବ ବିହାର", "hi": "जयदेव विहार"}', 5),
  ('khandagiri', '{"en": "Khandagiri", "or": "ଖଣ୍ଡଗିରି", "hi": "खंडगिरि"}', 6),
  ('old-town', '{"en": "Old Town", "or": "ପୁରୁଣା ସହର", "hi": "ओल्ड टाउन"}', 7),
  ('rasulgarh', '{"en": "Rasulgarh", "or": "ରସୁଲଗଡ଼", "hi": "रसूलगढ़"}', 8),
  ('bapuji-nagar', '{"en": "Bapuji Nagar", "or": "ବାପୁଜୀ ନଗର", "hi": "बापूजी नगर"}', 9),
  ('ashok-nagar', '{"en": "Ashok Nagar", "or": "ଅଶୋକ ନଗର", "hi": "अशोक नगर"}', 10),
  ('kharavela-nagar', '{"en": "Kharavela Nagar", "or": "ଖାରବେଳ ନଗର", "hi": "खारवेल नगर"}', 11),
  ('bhoi-nagar', '{"en": "Bhoi Nagar", "or": "ଭୋଇ ନଗର", "hi": "भोई नगर"}', 12),
  ('satya-nagar', '{"en": "Satya Nagar", "or": "ସତ୍ୟ ନଗର", "hi": "सत्य नगर"}', 13),
  ('vani-vihar', '{"en": "Vani Vihar", "or": "ବାଣୀ ବିହାର", "hi": "वाणी विहार"}', 14),
  ('acharya-vihar', '{"en": "Acharya Vihar", "or": "ଆଚାର୍ଯ୍ୟ ବିହାର", "hi": "आचार्य विहार"}', 15),
  ('irc-village', '{"en": "IRC Village", "or": "ଆଇଆରସି ଭିଲେଜ", "hi": "आईआरसी विलेज"}', 16),
  ('sailashree-vihar', '{"en": "Sailashree Vihar", "or": "ଶୈଳଶ୍ରୀ ବିହାର", "hi": "शैलश्री विहार"}', 17),
  ('niladri-vihar', '{"en": "Niladri Vihar", "or": "ନୀଳାଦ୍ରି ବିହାର", "hi": "नीलाद्रि विहार"}', 18),
  ('damana', '{"en": "Damana", "or": "ଦମଣ", "hi": "दमण"}', 19),
  ('baramunda', '{"en": "Baramunda", "or": "ବାରମୁଣ୍ଡା", "hi": "बारामुंडा"}', 20),
  ('jagamara', '{"en": "Jagamara", "or": "ଜଗମରା", "hi": "जगमरा"}', 21),
  ('patrapada', '{"en": "Patrapada", "or": "ପାତ୍ରପଡ଼ା", "hi": "पात्रपाड़ा"}', 22),
  ('tamando', '{"en": "Tamando", "or": "ଟମାଣ୍ଡୋ", "hi": "टमांडो"}', 23),
  ('jharpada', '{"en": "Jharpada", "or": "ଝାରପଡ଼ା", "hi": "झारपाड़ा"}', 24),
  ('laxmisagar', '{"en": "Laxmisagar", "or": "ଲକ୍ଷ୍ମୀସାଗର", "hi": "लक्ष्मीसागर"}', 25),
  ('badagada', '{"en": "Badagada", "or": "ବଡ଼ଗଡ଼", "hi": "बड़गड़ा"}', 26),
  ('bjb-nagar', '{"en": "BJB Nagar", "or": "ବିଜେବି ନଗର", "hi": "बीजेबी नगर"}', 27),
  ('forest-park', '{"en": "Forest Park", "or": "ଫରେଷ୍ଟ ପାର୍କ", "hi": "फॉरेस्ट पार्क"}', 28),
  ('bomikhal', '{"en": "Bomikhal", "or": "ବୋମିଖାଲ", "hi": "बोमिखाल"}', 29),
  ('mancheswar', '{"en": "Mancheswar", "or": "ମଞ୍ଚେଶ୍ୱର", "hi": "मंचेश्वर"}', 30),
  ('palasuni', '{"en": "Palasuni", "or": "ପଲାସୁଣି", "hi": "पलासुनी"}', 31),
  ('gandamunda', '{"en": "Gandamunda", "or": "ଗଣ୍ଡାମୁଣ୍ଡା", "hi": "गंडामुंडा"}', 32),
  ('pokhariput', '{"en": "Pokhariput", "or": "ପୋଖରିପୁଟ", "hi": "पोखरीपुट"}', 33),
  ('aiginia', '{"en": "Aiginia", "or": "ଆଇଗିଣିଆ", "hi": "आइगिनिया"}', 34),
  ('dumduma', '{"en": "Dumduma", "or": "ଡୁମଡୁମା", "hi": "डुमडुमा"}', 35),
  ('sundarpada', '{"en": "Sundarpada", "or": "ସୁନ୍ଦରପଦା", "hi": "सुंदरपदा"}', 36),
  ('raghunathpur', '{"en": "Raghunathpur", "or": "ରଘୁନାଥପୁର", "hi": "रघुनाथपुर"}', 37),
  ('siripur', '{"en": "Siripur", "or": "ସିରିପୁର", "hi": "सिरिपुर"}', 38),
  ('gautam-nagar', '{"en": "Gautam Nagar", "or": "ଗୌତମ ନଗର", "hi": "गौतम नगर"}', 39),
  ('nalco-nagar', '{"en": "Nalco Nagar", "or": "ନାଲକୋ ନଗର", "hi": "नाल्को नगर"}', 40),
  ('kalinga-nagar', '{"en": "Kalinga Nagar", "or": "କଳିଙ୍ଗ ନଗର", "hi": "कलिंग नगर"}', 41),
  ('hanspal', '{"en": "Hanspal", "or": "ହଂସପାଳ", "hi": "हंसपाल"}', 42)
) as v(slug, name, sort)
where c.code = 'BBS';

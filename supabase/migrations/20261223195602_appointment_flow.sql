-- Section 6 step 1a: salon and beauty bookings are a fourth flow.
-- A new enum value can't be used in the transaction that adds it, so the
-- tables and rules that use it are in the next migration
-- (salon_appointments).
alter type public.flow_type add value if not exists 'appointment';

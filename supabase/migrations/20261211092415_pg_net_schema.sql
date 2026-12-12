-- pg_net was created in the public schema (step 3), which the security
-- advisor flags. It can't be moved with ALTER EXTENSION, so it is dropped
-- and created again in `extensions`. Its functions stay in the `net` schema,
-- so private.kick_push() (net.http_post) is unchanged. No queued requests
-- need keeping: the push job sends again every minute.
drop extension if exists pg_net;
create extension pg_net with schema extensions;

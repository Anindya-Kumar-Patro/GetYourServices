// Staff sign-in with shop code + EMP ID + password (user decision 2026-12-08:
// a shared shop phone, so staff needn't receive a WhatsApp code each time).
//
// The person must have signed in once with their own mobile + WhatsApp code
// and set a password. This function turns (shop code, EMP ID) into that
// account's phone on the server, signs in with phone + password, and returns
// only the session tokens: never the phone number. Every miss (unknown shop,
// unknown or removed EMP ID, no password yet, wrong password) gets the same
// answer. 5 misses per EMP ID in 15 minutes, or 20 per network address in an
// hour, lock further tries for a while (counted in the database).
// Nothing typed here is logged.
//
// Env (set by Supabase for every Edge Function):
//   SUPABASE_URL
//   SUPABASE_SECRET_KEYS / SUPABASE_SERVICE_ROLE_KEY       database lookups (service role)
//   SUPABASE_PUBLISHABLE_KEYS / SUPABASE_ANON_KEY          the Auth password sign-in
// Deploy with --no-verify-jwt: the caller isn't signed in yet.

export type Env = (name: string) => string | undefined;

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function json(status: number, body: unknown): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...cors, "Content-Type": "application/json" },
  });
}

const invalid = () => json(401, { error: "invalid" });

/** First key of a JSON map env var like {"default": "sb_secret_..."}, else the legacy one. */
function key(env: Env, map: string, legacy: string): string | undefined {
  const raw = env(map);
  if (raw) {
    try {
      const parsed = JSON.parse(raw) as Record<string, string>;
      const first = parsed["default"] ?? Object.values(parsed)[0];
      if (first) return first;
    } catch {
      // fall through to the legacy key
    }
  }
  return env(legacy);
}

/** "2", "02", "emp2", "EMP-02" → "EMP-02"; null when it isn't an EMP ID. */
export function normaliseEmployeeCode(input: string): string | null {
  const m = /^\s*(?:emp\s*-?\s*)?(\d{1,4})\s*$/i.exec(input ?? "");
  if (!m) return null;
  const n = parseInt(m[1], 10);
  if (n < 1) return null;
  return "EMP-" + String(n).padStart(2, "0");
}

export function normaliseShopCode(input: string): string | null {
  const s = (input ?? "").replace(/\s|-/g, "").toUpperCase();
  return /^[A-HJ-NP-Z2-9]{6}$/.test(s) ? s : null;
}

export async function handle(
  req: Request,
  env: Env,
  fetchImpl: typeof fetch = fetch,
  sleep: (ms: number) => Promise<void> = (ms) => new Promise((r) => setTimeout(r, ms)),
): Promise<Response> {
  if (req.method === "OPTIONS") return new Response(null, { status: 204, headers: cors });
  if (req.method !== "POST") return json(405, { error: "method" });

  const url = env("SUPABASE_URL");
  const secret = key(env, "SUPABASE_SECRET_KEYS", "SUPABASE_SERVICE_ROLE_KEY");
  const publishable = key(env, "SUPABASE_PUBLISHABLE_KEYS", "SUPABASE_ANON_KEY");
  if (!url || !secret || !publishable) return json(500, { error: "setup" });

  let body: { shop_code?: unknown; employee_code?: unknown; password?: unknown };
  try {
    body = await req.json();
  } catch {
    return json(400, { error: "bad_request" });
  }
  const shop = normaliseShopCode(String(body.shop_code ?? ""));
  const emp = normaliseEmployeeCode(String(body.employee_code ?? ""));
  const password = typeof body.password === "string" ? body.password : "";
  if (!shop || !emp || password.length < 6 || password.length > 72) return invalid();

  const ip = (req.headers.get("x-forwarded-for") ?? "").split(",")[0].trim() || "unknown";
  const db = (fn: string, args: Record<string, unknown>) =>
    fetchImpl(`${url}/rest/v1/rpc/${fn}`, {
      method: "POST",
      headers: { apikey: secret, Authorization: `Bearer ${secret}`, "Content-Type": "application/json" },
      body: JSON.stringify(args),
    });
  const record = (ok: boolean) =>
    db("staff_login_record", { p_shop_code: shop, p_employee_code: emp, p_ip: ip, p_ok: ok }).catch(() => undefined);

  const check = await db("staff_login_check", { p_shop_code: shop, p_employee_code: emp, p_ip: ip });
  if (!check.ok) return json(503, { error: "unavailable" });
  const [row] = (await check.json()) as { outcome: string; phone: string | null }[];
  if (row?.outcome === "limited") return json(429, { error: "too_many" });
  if (row?.outcome !== "ok" || !row.phone) {
    await record(false);
    await sleep(400); // about as long as a real password check
    return invalid();
  }

  const auth = await fetchImpl(`${url}/auth/v1/token?grant_type=password`, {
    method: "POST",
    headers: { apikey: publishable, "Content-Type": "application/json" },
    body: JSON.stringify({ phone: row.phone, password }),
  });
  if (!auth.ok) {
    await record(false);
    return auth.status === 429 ? json(429, { error: "too_many" }) : invalid();
  }
  const session = (await auth.json()) as Record<string, unknown>;
  await record(true);
  // The session's user object (with the phone) stays here; the app fetches
  // its own user with the access token.
  return json(200, {
    access_token: session.access_token,
    refresh_token: session.refresh_token,
    expires_in: session.expires_in,
    token_type: session.token_type,
  });
}

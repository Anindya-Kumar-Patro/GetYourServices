// Sends the push queue (notifications, Section 5 step 3) through Firebase
// Cloud Messaging (HTTP v1). Called every minute by pg_cron + pg_net with a
// shared secret (x-push-secret; deploy with --no-verify-jwt). Claims a batch
// (claim_push_batch), sends one message per device token, then reports each
// outcome (report_push): sent, skipped (no device), or failed (retried by
// the database). Tokens Firebase no longer knows are forgotten.
// Never logs tokens, names or message text.

import { textFor } from "./texts.ts";

export type Env = (name: string) => string | undefined;

type Claimed = {
  id: string;
  kind: string;
  params: Record<string, unknown>;
  order_id: string | null;
  thread_id: string | null;
  urgent: boolean;
  audience: string;
  language: string;
  tokens: string[];
};

type ServiceAccount = { client_email: string; private_key: string; project_id: string; token_uri?: string };

function key(env: Env, map: string, legacy: string): string | undefined {
  const raw = env(map);
  if (raw) {
    try {
      const parsed = JSON.parse(raw) as Record<string, string>;
      const first = parsed["default"] ?? Object.values(parsed)[0];
      if (first) return first;
    } catch {
      // legacy below
    }
  }
  return env(legacy);
}

function sameSecret(a: string, b: string): boolean {
  const x = new TextEncoder().encode(a);
  const y = new TextEncoder().encode(b);
  let diff = x.length ^ y.length;
  for (let i = 0; i < Math.max(x.length, y.length); i++) diff |= (x[i] ?? 0) ^ (y[i] ?? 0);
  return diff === 0;
}

const b64url = (bytes: Uint8Array) =>
  btoa(String.fromCharCode(...bytes)).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");

async function signJwt(sa: ServiceAccount, now: number): Promise<string> {
  const enc = new TextEncoder();
  const header = b64url(enc.encode(JSON.stringify({ alg: "RS256", typ: "JWT" })));
  const claims = b64url(
    enc.encode(
      JSON.stringify({
        iss: sa.client_email,
        scope: "https://www.googleapis.com/auth/firebase.messaging",
        aud: sa.token_uri ?? "https://oauth2.googleapis.com/token",
        iat: now,
        exp: now + 3600,
      }),
    ),
  );
  const pem = sa.private_key.replace(/-----[^-]+-----/g, "").replace(/\s+/g, "");
  const der = Uint8Array.from(atob(pem), (c) => c.charCodeAt(0));
  const k = await crypto.subtle.importKey("pkcs8", der, { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" }, false, ["sign"]);
  const sig = new Uint8Array(await crypto.subtle.sign("RSASSA-PKCS1-v1_5", k, enc.encode(`${header}.${claims}`)));
  return `${header}.${claims}.${b64url(sig)}`;
}

let cached: { token: string; until: number } | null = null;

async function accessToken(sa: ServiceAccount, fetchImpl: typeof fetch, now: number): Promise<string | null> {
  if (cached && cached.until > now + 60) return cached.token;
  const res = await fetchImpl(sa.token_uri ?? "https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion: await signJwt(sa, now),
    }),
  });
  if (!res.ok) return null;
  const j = (await res.json()) as { access_token: string; expires_in: number };
  cached = { token: j.access_token, until: now + (j.expires_in ?? 3600) };
  return j.access_token;
}

/// For tests: forget the cached Google access token.
export function resetTokenCache() {
  cached = null;
}

export function message(n: Claimed, token: string) {
  const t = textFor(n.kind, n.params, n.language);
  const data: Record<string, string> = { kind: n.kind, notification_id: n.id, audience: n.audience };
  if (n.order_id) data.order_id = n.order_id;
  if (n.thread_id) data.thread_id = n.thread_id;
  const tag = n.order_id ?? n.thread_id ?? n.id;
  return {
    message: {
      token,
      notification: { title: t.title, body: t.body },
      data,
      android: { priority: n.urgent ? "HIGH" : "NORMAL", notification: { tag } },
      webpush: { headers: { Urgency: n.urgent ? "high" : "normal" }, notification: { tag } },
    },
  };
}

export async function handle(
  req: Request,
  env: Env,
  fetchImpl: typeof fetch = fetch,
  now = () => Math.floor(Date.now() / 1000),
): Promise<Response> {
  if (req.method !== "POST") return new Response("method", { status: 405 });
  const expected = env("PUSH_SECRET");
  const given = req.headers.get("x-push-secret") ?? "";
  if (!expected || !sameSecret(given, expected)) return new Response("forbidden", { status: 403 });

  const url = env("SUPABASE_URL");
  const secret = key(env, "SUPABASE_SECRET_KEYS", "SUPABASE_SERVICE_ROLE_KEY");
  const saRaw = env("FCM_SERVICE_ACCOUNT");
  if (!url || !secret || !saRaw) return new Response("setup", { status: 500 });
  let sa: ServiceAccount;
  try {
    sa = JSON.parse(saRaw) as ServiceAccount;
  } catch {
    return new Response("setup", { status: 500 });
  }
  const db = { apikey: secret, Authorization: `Bearer ${secret}`, "Content-Type": "application/json" };

  const claim = await fetchImpl(`${url}/rest/v1/rpc/claim_push_batch`, {
    method: "POST",
    headers: db,
    body: JSON.stringify({ p_limit: 100 }),
  });
  if (!claim.ok) return new Response("claim failed", { status: 502 });
  const batch = (await claim.json()) as Claimed[];
  if (batch.length === 0) return Response.json({ claimed: 0, sent: 0, skipped: 0, failed: 0 });

  const results: { id: string; status: string; error?: string; dead_tokens?: string[] }[] = [];
  const needsGoogle = batch.some((n) => n.tokens.length > 0);
  const access = needsGoogle ? await accessToken(sa, fetchImpl, now()) : null;

  for (const n of batch) {
    if (n.tokens.length === 0) {
      results.push({ id: n.id, status: "skipped" });
      continue;
    }
    if (!access) {
      results.push({ id: n.id, status: "failed", error: "google auth" });
      continue;
    }
    let delivered = 0;
    const dead: string[] = [];
    let lastError = "";
    for (const token of n.tokens) {
      const res = await fetchImpl(`https://fcm.googleapis.com/v1/projects/${sa.project_id}/messages:send`, {
        method: "POST",
        headers: { Authorization: `Bearer ${access}`, "Content-Type": "application/json" },
        body: JSON.stringify(message(n, token)),
      });
      if (res.ok) {
        delivered++;
        continue;
      }
      const body = (await res.json().catch(() => ({}))) as {
        error?: { status?: string; details?: { errorCode?: string }[] };
      };
      const code = body.error?.details?.find((d) => d.errorCode)?.errorCode ?? body.error?.status ?? `${res.status}`;
      if (code === "UNREGISTERED" || code === "INVALID_ARGUMENT" || res.status === 404) dead.push(token);
      lastError = code;
    }
    if (delivered > 0) results.push({ id: n.id, status: "sent", dead_tokens: dead });
    else if (dead.length === n.tokens.length) results.push({ id: n.id, status: "skipped", dead_tokens: dead });
    else results.push({ id: n.id, status: "failed", error: lastError, dead_tokens: dead });
  }

  const report = await fetchImpl(`${url}/rest/v1/rpc/report_push`, {
    method: "POST",
    headers: db,
    body: JSON.stringify({ p_results: results }),
  });
  if (!report.ok) return new Response("report failed", { status: 502 });
  const count = (s: string) => results.filter((r) => r.status === s).length;
  return Response.json({ claimed: batch.length, sent: count("sent"), skipped: count("skipped"), failed: count("failed") });
}

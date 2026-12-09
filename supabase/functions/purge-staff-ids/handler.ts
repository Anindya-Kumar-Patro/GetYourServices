// Deletes employee ID copies 90 days after the employee was removed
// (user decision 2026-12-08). Files can only be deleted through the Storage
// API, so this runs as an Edge Function: list what's due (database), delete
// each file, then its record. A file that fails to delete keeps its record,
// so the next run tries again. Paths and contents are never logged.
//
// Called on a schedule with the service-role key (deploy with JWT checks on).
// NOT scheduled yet: waits with the other storage clean-up (paused by the user).

export type Env = (name: string) => string | undefined;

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

export async function handle(req: Request, env: Env, fetchImpl: typeof fetch = fetch): Promise<Response> {
  if (req.method !== "POST") return new Response("method", { status: 405 });
  const url = env("SUPABASE_URL");
  const secret = key(env, "SUPABASE_SECRET_KEYS", "SUPABASE_SERVICE_ROLE_KEY");
  if (!url || !secret) return new Response("setup", { status: 500 });
  const headers = { apikey: secret, Authorization: `Bearer ${secret}`, "Content-Type": "application/json" };

  const due = await fetchImpl(`${url}/rest/v1/rpc/due_employee_ids`, { method: "POST", headers, body: "{}" });
  if (!due.ok) return new Response("lookup failed", { status: 502 });
  const rows = (await due.json()) as { id: string; storage_path: string }[];

  let deleted = 0;
  let failed = 0;
  for (const row of rows) {
    const file = await fetchImpl(`${url}/storage/v1/object/partner-docs`, {
      method: "DELETE",
      headers,
      body: JSON.stringify({ prefixes: [row.storage_path] }),
    });
    if (!file.ok) {
      failed++;
      continue;
    }
    const rec = await fetchImpl(`${url}/rest/v1/employee_ids?id=eq.${encodeURIComponent(row.id)}`, {
      method: "DELETE",
      headers,
    });
    if (rec.ok) deleted++;
    else failed++;
  }
  return Response.json({ due: rows.length, deleted, failed });
}

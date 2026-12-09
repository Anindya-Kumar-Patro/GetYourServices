// deno test supabase/functions/purge-staff-ids
import { assertEquals } from "jsr:@std/assert@1";
import { handle } from "./handler.ts";

const env = (n: string) => ({ SUPABASE_URL: "https://x.supabase.co", SUPABASE_SERVICE_ROLE_KEY: "svc" })[n];

function fake(due: { id: string; storage_path: string }[], failFile = new Set<string>()) {
  const calls: string[] = [];
  const impl = (async (input: string | URL | Request, init?: RequestInit) => {
    const url = String(input);
    calls.push(`${init?.method} ${url.replace("https://x.supabase.co", "")}`);
    if (url.endsWith("/rpc/due_employee_ids")) return Response.json(due);
    if (url.includes("/storage/v1/object/partner-docs")) {
      const path = JSON.parse(String(init?.body)).prefixes[0];
      return failFile.has(path) ? new Response("no", { status: 500 }) : Response.json([{ name: path }]);
    }
    if (url.includes("/rest/v1/employee_ids")) return new Response(null, { status: 204 });
    return new Response("?", { status: 404 });
  }) as typeof fetch;
  return { calls, impl };
}

const post = () => new Request("https://fn/purge-staff-ids", { method: "POST" });

Deno.test("deletes each due file, then its record", async () => {
  const f = fake([{ id: "a", storage_path: "p/staff/m/1.jpg" }, { id: "b", storage_path: "p/staff/n/2.pdf" }]);
  const res = await handle(post(), env, f.impl);
  assertEquals(await res.json(), { due: 2, deleted: 2, failed: 0 });
  assertEquals(f.calls, [
    "POST /rest/v1/rpc/due_employee_ids",
    "DELETE /storage/v1/object/partner-docs",
    "DELETE /rest/v1/employee_ids?id=eq.a",
    "DELETE /storage/v1/object/partner-docs",
    "DELETE /rest/v1/employee_ids?id=eq.b",
  ]);
});

Deno.test("a file that fails to delete keeps its record for the next run", async () => {
  const f = fake([{ id: "a", storage_path: "p/staff/m/1.jpg" }], new Set(["p/staff/m/1.jpg"]));
  assertEquals(await (await handle(post(), env, f.impl)).json(), { due: 1, deleted: 0, failed: 1 });
  assertEquals(f.calls.some((c) => c.includes("employee_ids?id")), false);
});

Deno.test("nothing due, nothing deleted", async () => {
  assertEquals(await (await handle(post(), env, fake([]).impl)).json(), { due: 0, deleted: 0, failed: 0 });
});

// deno test supabase/functions/staff-sign-in
import { assertEquals } from "jsr:@std/assert@1";
import { handle, normaliseEmployeeCode, normaliseShopCode } from "./handler.ts";

const env = (name: string) =>
  ({
    SUPABASE_URL: "https://x.supabase.co",
    SUPABASE_SECRET_KEYS: JSON.stringify({ default: "sb_secret_test" }),
    SUPABASE_PUBLISHABLE_KEYS: JSON.stringify({ default: "sb_publishable_test" }),
  })[name];

type Call = { url: string; body: Record<string, unknown>; apikey: string | null };

/** A fake Supabase: lookup outcome + whether the password is right. */
function fake(outcome: "ok" | "unknown" | "limited", passwordOk = true, authStatus?: number) {
  const calls: Call[] = [];
  const impl = (async (input: string | URL | Request, init?: RequestInit) => {
    const url = String(input);
    const body = JSON.parse(String(init?.body ?? "{}"));
    calls.push({ url, body, apikey: new Headers(init?.headers).get("apikey") });
    if (url.endsWith("/rpc/staff_login_check")) {
      return Response.json([{ outcome, phone: outcome === "ok" ? "919822222222" : null }]);
    }
    if (url.endsWith("/rpc/staff_login_record")) return new Response(null, { status: 204 });
    if (url.includes("/auth/v1/token")) {
      if (authStatus) return new Response("{}", { status: authStatus });
      return passwordOk
        ? Response.json({
          access_token: "at",
          refresh_token: "rt",
          expires_in: 3600,
          token_type: "bearer",
          user: { phone: "919822222222" },
        })
        : Response.json({ error: "invalid_grant" }, { status: 400 });
    }
    return new Response("not found", { status: 404 });
  }) as typeof fetch;
  return { calls, impl };
}

const req = (body: unknown, ip = "203.0.113.9") =>
  new Request("https://fn/staff-sign-in", {
    method: "POST",
    headers: { "content-type": "application/json", "x-forwarded-for": `${ip}, 10.0.0.1` },
    body: JSON.stringify(body),
  });
const noSleep = () => Promise.resolve();
const good = { shop_code: "abc234", employee_code: "emp 2", password: "secret-pass" };

Deno.test("EMP IDs and shop codes are read the way people type them", () => {
  assertEquals(normaliseEmployeeCode("2"), "EMP-02");
  assertEquals(normaliseEmployeeCode("EMP-02"), "EMP-02");
  assertEquals(normaliseEmployeeCode(" emp12 "), "EMP-12");
  assertEquals(normaliseEmployeeCode("0"), null);
  assertEquals(normaliseEmployeeCode("EMP-AB"), null);
  assertEquals(normaliseShopCode("abc-234"), "ABC234");
  assertEquals(normaliseShopCode("ABC10O"), null); // 0, 1 and O are never in a code
});

Deno.test("right password: tokens only, never the phone number", async () => {
  const f = fake("ok");
  const res = await handle(req(good), env, f.impl, noSleep);
  assertEquals(res.status, 200);
  const body = await res.json();
  assertEquals(body, { access_token: "at", refresh_token: "rt", expires_in: 3600, token_type: "bearer" });
  assertEquals(JSON.stringify(body).includes("9198"), false);
  const check = f.calls.find((c) => c.url.endsWith("staff_login_check"))!;
  assertEquals(check.body, { p_shop_code: "ABC234", p_employee_code: "EMP-02", p_ip: "203.0.113.9" });
  assertEquals(check.apikey, "sb_secret_test");
  const auth = f.calls.find((c) => c.url.includes("/auth/v1/token"))!;
  assertEquals(auth.apikey, "sb_publishable_test");
  assertEquals(f.calls.find((c) => c.url.endsWith("staff_login_record"))!.body.p_ok, true);
});

Deno.test("wrong password and unknown EMP ID get the same answer", async () => {
  const wrong = fake("ok", false);
  const unknown = fake("unknown");
  const a = await handle(req(good), env, wrong.impl, noSleep);
  const b = await handle(req(good), env, unknown.impl, noSleep);
  assertEquals([a.status, await a.text()], [b.status, await b.text()]);
  assertEquals(a.status, 401);
  // Both misses are counted; the unknown one never reaches Auth.
  assertEquals(wrong.calls.find((c) => c.url.endsWith("staff_login_record"))!.body.p_ok, false);
  assertEquals(unknown.calls.some((c) => c.url.includes("/auth/v1/token")), false);
});

Deno.test("locked after too many misses", async () => {
  const f = fake("limited");
  const res = await handle(req(good), env, f.impl, noSleep);
  assertEquals(res.status, 429);
  assertEquals(f.calls.length, 1);
});

Deno.test("Auth's own rate limit is passed on as too many tries", async () => {
  const res = await handle(req(good), env, fake("ok", true, 429).impl, noSleep);
  assertEquals(res.status, 429);
});

Deno.test("malformed input is refused without touching the database", async () => {
  const f = fake("ok");
  for (const body of [{}, { ...good, shop_code: "x" }, { ...good, employee_code: "boss" }, { ...good, password: "123" }]) {
    assertEquals((await handle(req(body), env, f.impl, noSleep)).status, 401);
  }
  const bad = new Request("https://fn/staff-sign-in", { method: "POST", body: "{not json" });
  assertEquals((await handle(bad, env, f.impl, noSleep)).status, 400);
  assertEquals(f.calls.length, 0);
});

Deno.test("browsers: preflight answered, other methods refused", async () => {
  const pre = await handle(new Request("https://fn/staff-sign-in", { method: "OPTIONS" }), env, fake("ok").impl);
  assertEquals(pre.status, 204);
  assertEquals(pre.headers.get("Access-Control-Allow-Origin"), "*");
  assertEquals((await handle(new Request("https://fn/staff-sign-in"), env, fake("ok").impl)).status, 405);
});

Deno.test("legacy key names still work", async () => {
  const legacy = (name: string) =>
    ({ SUPABASE_URL: "https://x.supabase.co", SUPABASE_SERVICE_ROLE_KEY: "svc", SUPABASE_ANON_KEY: "anon" })[name];
  const f = fake("ok");
  assertEquals((await handle(req(good), legacy, f.impl, noSleep)).status, 200);
  assertEquals(f.calls[0].apikey, "svc");
});

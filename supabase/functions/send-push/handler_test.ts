// deno test supabase/functions/send-push
import { assert, assertEquals } from "jsr:@std/assert@1";
import { handle, message, resetTokenCache } from "./handler.ts";
import { textFor } from "./texts.ts";

async function testKeyPem(): Promise<string> {
  const pair = await crypto.subtle.generateKey(
    { name: "RSASSA-PKCS1-v1_5", modulusLength: 2048, publicExponent: new Uint8Array([1, 0, 1]), hash: "SHA-256" },
    true,
    ["sign", "verify"],
  );
  const der = new Uint8Array(await crypto.subtle.exportKey("pkcs8", pair.privateKey));
  return `-----BEGIN PRIVATE KEY-----\n${btoa(String.fromCharCode(...der))}\n-----END PRIVATE KEY-----\n`;
}

const pem = await testKeyPem();
const env = (n: string) =>
  ({
    SUPABASE_URL: "https://x.supabase.co",
    SUPABASE_SERVICE_ROLE_KEY: "svc",
    PUSH_SECRET: "s3cret",
    FCM_SERVICE_ACCOUNT: JSON.stringify({ client_email: "fcm@p.iam", private_key: pem, project_id: "dwaartak-dev" }),
  })[n];

type Row = { id: string; kind: string; tokens: string[]; language?: string; urgent?: boolean };

function fake(batch: Row[], fcm: (token: string) => Response = () => Response.json({ name: "m" })) {
  const sent: { token: string; body: Record<string, unknown> }[] = [];
  let reported: unknown = null;
  // deno-lint-ignore require-await
  const impl = (async (input: string | URL | Request, init?: RequestInit) => {
    const url = String(input);
    if (url.endsWith("/rpc/claim_push_batch")) {
      return Response.json(
        batch.map((b) => ({
          params: { order_code: "BBS-2612-0042", shop_name: "Olga Laundry" },
          order_id: "o1",
          thread_id: null,
          audience: "customer",
          language: "en",
          urgent: false,
          ...b,
        })),
      );
    }
    if (url === "https://oauth2.googleapis.com/token") return Response.json({ access_token: "ya29", expires_in: 3600 });
    if (url.includes("fcm.googleapis.com")) {
      const body = JSON.parse(String(init?.body));
      sent.push({ token: body.message.token, body });
      return fcm(body.message.token);
    }
    if (url.endsWith("/rpc/report_push")) {
      reported = JSON.parse(String(init?.body)).p_results;
      return Response.json(1);
    }
    return new Response("?", { status: 404 });
  }) as typeof fetch;
  return { impl, sent, reported: () => reported };
}

const post = (secret = "s3cret") =>
  new Request("https://fn/send-push", { method: "POST", headers: { "x-push-secret": secret } });

Deno.test("refuses calls without the shared secret", async () => {
  const f = fake([]);
  assertEquals((await handle(post("nope"), env, f.impl)).status, 403);
  assertEquals((await handle(new Request("https://fn", { method: "POST" }), env, f.impl)).status, 403);
});

Deno.test("sends to every device, skips people without one, reports each", async () => {
  resetTokenCache();
  const f = fake([
    { id: "n1", kind: "request_accepted", tokens: ["tokA", "tokB"] },
    { id: "n2", kind: "request_accepted", tokens: [] },
  ]);
  const res = await handle(post(), env, f.impl);
  assertEquals(await res.json(), { claimed: 2, sent: 1, skipped: 1, failed: 0 });
  assertEquals(f.sent.map((s) => s.token), ["tokA", "tokB"]);
  assertEquals(f.reported(), [
    { id: "n1", status: "sent", dead_tokens: [] },
    { id: "n2", status: "skipped" },
  ]);
});

Deno.test("forgets tokens Firebase no longer knows; a temporary error is retried", async () => {
  resetTokenCache();
  const gone = () =>
    Response.json({ error: { status: "NOT_FOUND", details: [{ errorCode: "UNREGISTERED" }] } }, { status: 404 });
  const busy = () => Response.json({ error: { status: "UNAVAILABLE" } }, { status: 503 });
  const f = fake(
    [
      { id: "n1", kind: "new_request", tokens: ["old", "good"] },
      { id: "n2", kind: "new_request", tokens: ["busy"] },
    ],
    (t) => (t === "old" ? gone() : t === "busy" ? busy() : Response.json({ name: "m" })),
  );
  await handle(post(), env, f.impl);
  assertEquals(f.reported(), [
    { id: "n1", status: "sent", dead_tokens: ["old"] },
    { id: "n2", status: "failed", error: "UNAVAILABLE", dead_tokens: [] },
  ]);
});

Deno.test("the message: text in the person's language, ids as data, no personal details", () => {
  const m = message(
    {
      id: "n1",
      kind: "request_accepted",
      params: { order_code: "BBS-2612-0042", shop_name: "Olga Laundry" },
      order_id: "o1",
      thread_id: null,
      urgent: true,
      audience: "customer",
      language: "hi",
      tokens: [],
    },
    "tok",
  ).message;
  assertEquals(m.notification.title, "Olga Laundry ने आपका अनुरोध स्वीकार किया");
  assertEquals(m.data, { kind: "request_accepted", notification_id: "n1", audience: "customer", order_id: "o1" });
  assertEquals(m.android.priority, "HIGH");
});

Deno.test("every kind has text in all three languages; unknown kinds fall back", () => {
  for (const kind of ["new_request", "request_accepted", "request_declined", "request_expired", "request_missed",
    "request_cancelled", "order_cancelled_by_shop", "items_received", "order_ready", "chat_message",
    "approve_amount", "amount_approved", "ready_date_revised"]) {
    for (const lang of ["en", "or", "hi"]) {
      const t = textFor(kind, { order_code: "X", shop_name: "S" }, lang);
      assert(t.title.length > 0 && t.body.length > 0, `${kind} ${lang}`);
    }
  }
  assertEquals(textFor("something_new", {}, "en").title, "Dwaartak");
  assertEquals(textFor("new_request", { order_code: "X" }, "bn").title, "New request X");
});

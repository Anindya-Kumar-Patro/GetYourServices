// deno test supabase/functions/whatsapp-otp
import { assertEquals, assertStringIncludes } from "jsr:@std/assert@1";
import { Webhook } from "npm:standardwebhooks@1.0.0";
import { handle } from "./handler.ts";

const rawSecret = btoa("test-secret-for-the-send-sms-hook!");
const hookSecret = `v1,whsec_${rawSecret}`;

function signed(body: unknown, secret = rawSecret): Request {
  const text = JSON.stringify(body);
  const id = "msg_1";
  const ts = new Date();
  const sig = new Webhook(secret).sign(id, ts, text);
  return new Request("http://x/whatsapp-otp", {
    method: "POST",
    headers: {
      "webhook-id": id,
      "webhook-timestamp": Math.floor(ts.getTime() / 1000).toString(),
      "webhook-signature": sig,
    },
    body: text,
  });
}

const payload = { user: { phone: "919800000001" }, sms: { otp: "482913" } };
const fullEnv = (overrides: Record<string, string | undefined> = {}) => (name: string) =>
  ({
    SEND_SMS_HOOK_SECRET: hookSecret,
    WHATSAPP_TOKEN: "token",
    WHATSAPP_PHONE_NUMBER_ID: "12345",
    ...overrides,
  } as Record<string, string | undefined>)[name];

Deno.test("sends the authentication template with the code", async () => {
  let sent: { url: string; body: Record<string, unknown>; auth: string | null } | undefined;
  const fakeFetch = (async (url: string, init: RequestInit) => {
    sent = { url, body: JSON.parse(init.body as string), auth: new Headers(init.headers).get("Authorization") };
    return new Response("{}", { status: 200 });
  }) as unknown as typeof fetch;
  const res = await handle(signed(payload), fullEnv(), fakeFetch);
  assertEquals(res.status, 200);
  assertEquals(sent?.url, "https://graph.facebook.com/v23.0/12345/messages");
  assertEquals(sent?.auth, "Bearer token");
  assertEquals(sent?.body.to, "919800000001");
  const template = sent?.body.template as { name: string; components: { parameters: { text: string }[] }[] };
  assertEquals(template.name, "dwaartak_otp");
  assertEquals(template.components[0].parameters[0].text, "482913");
  assertEquals(template.components[1].parameters[0].text, "482913");
});

Deno.test("rejects a request without a valid signature", async () => {
  const res = await handle(signed(payload, btoa("some-other-secret-value-1234567!!")), fullEnv(), fetch);
  assertEquals(res.status, 401);
});

Deno.test("says WhatsApp is not available until Meta credentials are set", async () => {
  const res = await handle(signed(payload), fullEnv({ WHATSAPP_TOKEN: undefined }), fetch);
  assertEquals(res.status, 503);
  assertStringIncludes((await res.json()).error.message, "not available yet");
});

Deno.test("reports a Meta failure without logging the phone or code", async () => {
  const logged: string[] = [];
  const original = console.error;
  console.error = (...args: unknown[]) => logged.push(args.join(" "));
  try {
    const failing = (async () => new Response('{"error": "919800000001"}', { status: 400 })) as unknown as typeof fetch;
    const res = await handle(signed(payload), fullEnv(), failing);
    assertEquals(res.status, 502);
  } finally {
    console.error = original;
  }
  assertEquals(logged.some((l) => l.includes("919800000001") || l.includes("482913")), false);
});

Deno.test("rejects malformed numbers and codes", async () => {
  const res = await handle(signed({ user: { phone: "12" }, sms: { otp: "x" } }), fullEnv(), fetch);
  assertEquals(res.status, 400);
});

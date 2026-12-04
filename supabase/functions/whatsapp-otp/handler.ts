// Send SMS hook → WhatsApp authentication template (Meta WhatsApp Cloud API).
//
// Supabase Auth calls this instead of an SMS provider whenever it needs to
// send a phone OTP (verifying a mobile number). Test numbers configured in
// Auth never reach it. The phone number and the code are never logged.
//
// Env (Edge Function secrets):
//   SEND_SMS_HOOK_SECRET       "v1,whsec_..." from the Auth hook settings
//   WHATSAPP_TOKEN             Meta system-user access token
//   WHATSAPP_PHONE_NUMBER_ID   sender id from WhatsApp Manager
//   WHATSAPP_OTP_TEMPLATE      approved authentication template (default dwaartak_otp)
//   WHATSAPP_OTP_LANGUAGE      template language code (default en)
//   WHATSAPP_API_VERSION       Graph API version (default v23.0)
import { Webhook } from "npm:standardwebhooks@1.0.0";

export type Env = (name: string) => string | undefined;

type HookPayload = { user: { phone?: string }; sms: { otp: string } };

function json(status: number, body: unknown): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });
}

function hookError(status: number, message: string): Response {
  // Auth shows `message` to the app; keep it user-safe.
  return json(status, { error: { http_code: status, message } });
}

export async function handle(req: Request, env: Env, fetchImpl: typeof fetch = fetch): Promise<Response> {
  if (req.method !== "POST") return hookError(405, "Method not allowed");

  const secret = env("SEND_SMS_HOOK_SECRET");
  if (!secret) return hookError(500, "Phone verification is not set up");

  const body = await req.text();
  let payload: HookPayload;
  try {
    payload = new Webhook(secret.replace(/^v1,whsec_/, "")).verify(
      body,
      Object.fromEntries(req.headers),
    ) as HookPayload;
  } catch {
    return hookError(401, "Invalid signature");
  }

  const phone = (payload.user?.phone ?? "").replace(/\D/g, "");
  const otp = payload.sms?.otp ?? "";
  if (!/^[1-9]\d{7,14}$/.test(phone) || !/^\d{4,10}$/.test(otp)) {
    return hookError(400, "Invalid phone number");
  }

  const token = env("WHATSAPP_TOKEN");
  const phoneNumberId = env("WHATSAPP_PHONE_NUMBER_ID");
  if (!token || !phoneNumberId) {
    return hookError(503, "WhatsApp verification is not available yet. Please try again later.");
  }

  const version = env("WHATSAPP_API_VERSION") ?? "v23.0";
  const res = await fetchImpl(`https://graph.facebook.com/${version}/${phoneNumberId}/messages`, {
    method: "POST",
    headers: { Authorization: `Bearer ${token}`, "Content-Type": "application/json" },
    body: JSON.stringify({
      messaging_product: "whatsapp",
      recipient_type: "individual",
      to: phone,
      type: "template",
      template: {
        name: env("WHATSAPP_OTP_TEMPLATE") ?? "dwaartak_otp",
        language: { code: env("WHATSAPP_OTP_LANGUAGE") ?? "en" },
        components: [
          { type: "body", parameters: [{ type: "text", text: otp }] },
          // Copy-code button of an authentication template.
          { type: "button", sub_type: "url", index: "0", parameters: [{ type: "text", text: otp }] },
        ],
      },
    }),
  });

  if (!res.ok) {
    // Status only: the response body can echo the phone number.
    console.error(`whatsapp-otp: Meta API responded ${res.status}`);
    return hookError(502, "Could not send the WhatsApp code. Please try again.");
  }
  await res.body?.cancel();
  return json(200, {});
}

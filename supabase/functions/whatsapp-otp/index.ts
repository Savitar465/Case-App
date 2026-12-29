// Sends and verifies 6-digit WhatsApp codes for the business registration
// wizard. Deploy with: supabase functions deploy whatsapp-otp
//
// Body: { action: "send", phone: "+59170000000" }
//       { action: "verify", phone: "+59170000000", code: "123456" }
//
// Secrets (supabase secrets set ...):
//   WHATSAPP_PROVIDER      "meta" | "twilio" | "log"  (default "log")
//   OTP_PEPPER             random string mixed into the code hash
//   -- meta (WhatsApp Cloud API, authentication template with a code param):
//   META_WA_TOKEN, META_WA_PHONE_NUMBER_ID, META_WA_TEMPLATE_NAME,
//   META_WA_TEMPLATE_LANG (default "es")
//   -- twilio (WhatsApp sender + approved Content template with {{1}}):
//   TWILIO_ACCOUNT_SID, TWILIO_AUTH_TOKEN, TWILIO_WHATSAPP_FROM,
//   TWILIO_CONTENT_SID
//   -- log: the code is only printed in the function logs (development).
//   OTP_DEBUG_RETURN_CODE  "true" also returns it as `debug_code` (dev only!)
//   -- test mode (QA / store reviewers): no WhatsApp message is sent and the
//   code is always OTP_TEST_CODE. Turn off with OTP_TEST_MODE=false.
//   OTP_TEST_MODE          "true" enables it (default off)
//   OTP_TEST_CODE          fixed 6-digit code (default "000000")
//   OTP_TEST_PHONES        optional comma-separated E.164 list; when set, only
//                          those numbers use test mode, the rest get real codes

import { createClient } from "npm:@supabase/supabase-js@2.45.4";

const CODE_TTL_MINUTES = 10;
const RESEND_COOLDOWN_SECONDS = 60;
const MAX_SENDS_PER_HOUR = 5;
const MAX_ATTEMPTS = 5;
const PHONE_PATTERN = /^\+[1-9]\d{7,14}$/;
const DEFAULT_TEST_CODE = "000000";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
};

const admin = createClient(
  Deno.env.get("SUPABASE_URL")!,
  Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  { auth: { persistSession: false } },
);

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return error(405, "method_not_allowed", "Método no permitido");

  const jwt = req.headers.get("Authorization")?.replace(/^Bearer\s+/i, "");
  const { data: auth } = jwt ? await admin.auth.getUser(jwt) : { data: null };
  const user = auth?.user;
  if (!user) return error(401, "unauthorized", "Inicia sesión para verificar tu número");

  let body: { action?: string; phone?: string; code?: string };
  try {
    body = await req.json();
  } catch {
    return error(400, "bad_request", "Solicitud inválida");
  }

  const phone = (body.phone ?? "").replace(/[\s-]/g, "");
  if (!PHONE_PATTERN.test(phone)) {
    return error(400, "invalid_phone", "El número de WhatsApp no es válido");
  }

  try {
    if (body.action === "send") return await sendCode(user.id, phone);
    if (body.action === "verify") return await verifyCode(user.id, phone, body.code ?? "");
    return error(400, "bad_request", "Acción desconocida");
  } catch (e) {
    console.error("whatsapp-otp failed", e);
    return error(500, "internal", "No pudimos procesar la verificación");
  }
});

async function sendCode(userId: string, phone: string): Promise<Response> {
  const hourAgo = new Date(Date.now() - 60 * 60 * 1000).toISOString();
  const { data: recent, error: recentError } = await admin
    .from("whatsapp_verifications")
    .select("created_at")
    .eq("user_id", userId)
    .gte("created_at", hourAgo)
    .order("created_at", { ascending: false });
  if (recentError) throw recentError;

  const testMode = isTestPhone(phone);
  // Testers resend a lot; the hourly cap only protects real WhatsApp sends.
  if (!testMode && (recent?.length ?? 0) >= MAX_SENDS_PER_HOUR) {
    return error(429, "too_many_requests", "Demasiados intentos. Prueba de nuevo en una hora.");
  }
  const last = recent?.[0]?.created_at;
  if (last) {
    const wait = RESEND_COOLDOWN_SECONDS - (Date.now() - Date.parse(last)) / 1000;
    if (wait > 0) {
      return error(429, "cooldown", `Espera ${Math.ceil(wait)} segundos para reenviar el código.`, {
        retry_after: Math.ceil(wait),
      });
    }
  }

  const code = testMode ? testCode() : generateCode();
  const { data: row, error: insertError } = await admin
    .from("whatsapp_verifications")
    .insert({
      user_id: userId,
      phone,
      code_hash: await hashCode(phone, code),
      expires_at: new Date(Date.now() + CODE_TTL_MINUTES * 60 * 1000).toISOString(),
    })
    .select("id")
    .single();
  if (insertError) throw insertError;

  try {
    if (testMode) console.log(`[whatsapp-otp] test mode for ${phone}, code ${code}`);
    else await deliver(phone, code);
  } catch (e) {
    console.error("WhatsApp delivery failed", e);
    // A code that never arrived must not count against the rate limit.
    await admin.from("whatsapp_verifications").delete().eq("id", row.id);
    return error(502, "delivery_failed", "No pudimos enviar el código por WhatsApp. Revisa el número.");
  }

  const debug = Deno.env.get("OTP_DEBUG_RETURN_CODE") === "true" ? { debug_code: code } : {};
  return json(200, { ok: true, expires_in: CODE_TTL_MINUTES * 60, resend_in: RESEND_COOLDOWN_SECONDS, ...debug });
}

async function verifyCode(userId: string, phone: string, code: string): Promise<Response> {
  if (!/^\d{6}$/.test(code)) return error(400, "invalid_code", "El código debe tener 6 dígitos");

  const { data: row, error: selectError } = await admin
    .from("whatsapp_verifications")
    .select("id, code_hash, attempts, expires_at")
    .eq("user_id", userId)
    .eq("phone", phone)
    .is("verified_at", null)
    .order("created_at", { ascending: false })
    .limit(1)
    .maybeSingle();
  if (selectError) throw selectError;

  if (!row || Date.parse(row.expires_at) < Date.now()) {
    return error(410, "expired", "El código expiró. Solicita uno nuevo.");
  }
  if (row.attempts >= MAX_ATTEMPTS) {
    return error(429, "too_many_attempts", "Demasiados intentos fallidos. Solicita un código nuevo.");
  }

  if ((await hashCode(phone, code)) !== row.code_hash) {
    await admin
      .from("whatsapp_verifications")
      .update({ attempts: row.attempts + 1 })
      .eq("id", row.id);
    return error(400, "wrong_code", "El código es incorrecto");
  }

  const { error: updateError } = await admin
    .from("whatsapp_verifications")
    .update({ verified_at: new Date().toISOString() })
    .eq("id", row.id);
  if (updateError) throw updateError;
  return json(200, { ok: true, verified: true });
}

// ── Delivery providers ─────────────────────────────────────────────────────
async function deliver(phone: string, code: string): Promise<void> {
  const provider = Deno.env.get("WHATSAPP_PROVIDER") ?? "log";
  if (provider === "meta") return await sendWithMeta(phone, code);
  if (provider === "twilio") return await sendWithTwilio(phone, code);
  console.log(`[whatsapp-otp] code for ${phone}: ${code}`);
}

async function sendWithMeta(phone: string, code: string): Promise<void> {
  const phoneNumberId = requireEnv("META_WA_PHONE_NUMBER_ID");
  const res = await fetch(`https://graph.facebook.com/v21.0/${phoneNumberId}/messages`, {
    method: "POST",
    headers: {
      Authorization: `Bearer ${requireEnv("META_WA_TOKEN")}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify({
      messaging_product: "whatsapp",
      to: phone.replace("+", ""),
      type: "template",
      template: {
        name: requireEnv("META_WA_TEMPLATE_NAME"),
        language: { code: Deno.env.get("META_WA_TEMPLATE_LANG") ?? "es" },
        components: [
          { type: "body", parameters: [{ type: "text", text: code }] },
          // Authentication templates carry a "copy code" button.
          { type: "button", sub_type: "url", index: "0", parameters: [{ type: "text", text: code }] },
        ],
      },
    }),
  });
  if (!res.ok) throw new Error(`Meta ${res.status}: ${await res.text()}`);
}

async function sendWithTwilio(phone: string, code: string): Promise<void> {
  const sid = requireEnv("TWILIO_ACCOUNT_SID");
  const form = new URLSearchParams({
    From: `whatsapp:${requireEnv("TWILIO_WHATSAPP_FROM")}`,
    To: `whatsapp:${phone}`,
    ContentSid: requireEnv("TWILIO_CONTENT_SID"),
    ContentVariables: JSON.stringify({ "1": code }),
  });
  const res = await fetch(`https://api.twilio.com/2010-04-01/Accounts/${sid}/Messages.json`, {
    method: "POST",
    headers: {
      Authorization: `Basic ${btoa(`${sid}:${requireEnv("TWILIO_AUTH_TOKEN")}`)}`,
      "Content-Type": "application/x-www-form-urlencoded",
    },
    body: form,
  });
  if (!res.ok) throw new Error(`Twilio ${res.status}: ${await res.text()}`);
}

// ── Helpers ────────────────────────────────────────────────────────────────
function isTestPhone(phone: string): boolean {
  if (Deno.env.get("OTP_TEST_MODE") !== "true") return false;
  const allowList = (Deno.env.get("OTP_TEST_PHONES") ?? "")
    .split(",")
    .map((p) => p.replace(/[\s-]/g, ""))
    .filter((p) => p.length > 0);
  return allowList.length === 0 || allowList.includes(phone);
}

function testCode(): string {
  const code = Deno.env.get("OTP_TEST_CODE") ?? DEFAULT_TEST_CODE;
  if (!/^\d{6}$/.test(code)) throw new Error("OTP_TEST_CODE must be 6 digits");
  return code;
}

function generateCode(): string {
  const value = crypto.getRandomValues(new Uint32Array(1))[0] % 1_000_000;
  return value.toString().padStart(6, "0");
}

async function hashCode(phone: string, code: string): Promise<string> {
  const pepper = Deno.env.get("OTP_PEPPER") ?? "";
  const bytes = new TextEncoder().encode(`${pepper}:${phone}:${code}`);
  const digest = await crypto.subtle.digest("SHA-256", bytes);
  return Array.from(new Uint8Array(digest), (b) => b.toString(16).padStart(2, "0")).join("");
}

function requireEnv(name: string): string {
  const value = Deno.env.get(name);
  if (!value) throw new Error(`Missing secret ${name}`);
  return value;
}

function json(status: number, payload: Record<string, unknown>): Response {
  return new Response(JSON.stringify(payload), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

function error(
  status: number,
  code: string,
  message: string,
  extra: Record<string, unknown> = {},
): Response {
  return json(status, { error: code, message, ...extra });
}

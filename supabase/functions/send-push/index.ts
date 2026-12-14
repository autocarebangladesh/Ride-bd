import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2";

const headers = { "Content-Type": "application/json" };

function json(data: unknown, status = 200) {
  return new Response(JSON.stringify(data), { status, headers });
}

function b64url(input: Uint8Array | string) {
  const bytes = typeof input === "string" ? new TextEncoder().encode(input) : input;
  let binary = "";
  for (const b of bytes) binary += String.fromCharCode(b);
  return btoa(binary).replace(/=/g, "").replace(/\+/g, "-").replace(/\//g, "_");
}

function pemToArrayBuffer(pem: string) {
  const body = pem.replace(/-----BEGIN PRIVATE KEY-----/g, "").replace(/-----END PRIVATE KEY-----/g, "").replace(/\s/g, "");
  const raw = atob(body);
  const bytes = new Uint8Array(raw.length);
  for (let i = 0; i < raw.length; i++) bytes[i] = raw.charCodeAt(i);
  return bytes.buffer;
}

async function firebaseAccessToken(sa: any) {
  const now = Math.floor(Date.now() / 1000);
  const header = b64url(JSON.stringify({ alg: "RS256", typ: "JWT" }));
  const claim = b64url(JSON.stringify({
    iss: sa.client_email,
    scope: "https://www.googleapis.com/auth/firebase.messaging",
    aud: "https://oauth2.googleapis.com/token",
    iat: now,
    exp: now + 3600,
  }));
  const unsigned = header + "." + claim;
  const key = await crypto.subtle.importKey(
    "pkcs8", pemToArrayBuffer(sa.private_key),
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" }, false, ["sign"]
  );
  const signature = new Uint8Array(await crypto.subtle.sign(
    "RSASSA-PKCS1-v1_5", key, new TextEncoder().encode(unsigned)
  ));
  const assertion = unsigned + "." + b64url(signature);
  const response = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion,
    }),
  });
  const data = await response.json();
  if (!response.ok || !data.access_token) throw new Error("Firebase OAuth token request failed");
  return data.access_token as string;
}

Deno.serve(async (req: Request) => {
  if (req.method !== "POST") return json({ error: "POST required" }, 405);

  try {
    const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
    const supabaseUrl = Deno.env.get("SUPABASE_URL");
    const suppliedApiKey = req.headers.get("apikey") ?? "";
    // This function is called only by trusted server functions. Opaque sb_secret
    // keys are API keys, not JWTs, so authenticate them in the apikey header.
    if (!serviceKey || suppliedApiKey !== serviceKey) return json({ error: "Unauthorized" }, 401);
    if (!supabaseUrl) throw new Error("Supabase server configuration missing");

    const serviceAccountRaw = Deno.env.get("FIREBASE_SERVICE_ACCOUNT_JSON");
    if (!serviceAccountRaw) return json({ error: "Firebase service account secret is not configured" }, 503);

    const body = await req.json();
    const userIds = Array.isArray(body.user_ids)
      ? [...new Set(body.user_ids.filter((x: unknown) => typeof x === "string" && x.length > 0))]
      : [];
    const title = typeof body.title === "string" ? body.title.trim().slice(0, 100) : "";
    const message = typeof body.message === "string" ? body.message.trim().slice(0, 500) : "";
    if (!userIds.length || userIds.length > 500 || !title || !message) {
      return json({ error: "user_ids (1-500), title and message are required" }, 400);
    }

    let sa: any;
    try {
      sa = JSON.parse(serviceAccountRaw.trim());
    } catch {
      const rawSecret = serviceAccountRaw.trim();
      const isUrl = rawSecret.startsWith("https://") || rawSecret.startsWith("http://");
      console.error("FIREBASE_SERVICE_ACCOUNT_JSON is not valid JSON");
      return json({
        error: isUrl
          ? "FIREBASE_SERVICE_ACCOUNT_JSON contains a URL; paste the Firebase Admin SDK service-account JSON instead"
          : "FIREBASE_SERVICE_ACCOUNT_JSON is not valid JSON",
      }, 503);
    }
    if (
      !sa || typeof sa !== "object" ||
      typeof sa.project_id !== "string" ||
      typeof sa.client_email !== "string" ||
      typeof sa.private_key !== "string" ||
      !sa.private_key.includes("BEGIN PRIVATE KEY")
    ) {
      console.error("Firebase service-account JSON is missing required fields");
      return json({ error: "Firebase service-account JSON must include project_id, client_email and private_key" }, 503);
    }
    const admin = createClient(supabaseUrl, serviceKey, {
      auth: { persistSession: false, autoRefreshToken: false },
    });
    const { data: tokens, error } = await admin.from("rbd_device_tokens")
      .select("device_token,user_id")
      .in("user_id", userIds)
      .eq("is_active", true)
      .limit(2000);
    if (error) throw new Error("Could not load device tokens");
    if (!tokens?.length) return json({ ok: true, sent: 0, failed: 0, reason: "No active device tokens" });

    const accessToken = await firebaseAccessToken(sa);
    let sent = 0;
    let failed = 0;
    for (const item of tokens) {
      const result = await fetch(`https://fcm.googleapis.com/v1/projects/${sa.project_id}/messages:send`, {
        method: "POST",
        headers: { "Authorization": `Bearer ${accessToken}`, "Content-Type": "application/json" },
        body: JSON.stringify({
          message: {
            token: item.device_token,
            notification: { title, body: message },
            android: {
              priority: "HIGH",
              notification: {
                channel_id: "ride_bd_notifications",
                sound: "default",
                visibility: "PUBLIC",
              },
            },
            data: body.data && typeof body.data === "object"
              ? Object.fromEntries(Object.entries(body.data).map(([k, v]) => [k, String(v)]))
              : {},
          },
        }),
      });
      if (result.ok) {
        sent++;
      } else {
        failed++;
        const detail = await result.json().catch(() => ({}));
        console.error("FCM delivery failed", result.status, detail?.error?.status ?? "UNKNOWN");
        if (result.status === 404 || detail?.error?.details?.some((x: any) => x.errorCode === "UNREGISTERED")) {
          await admin.from("rbd_device_tokens")
            .update({ is_active: false, updated_at: new Date().toISOString() })
            .eq("device_token", item.device_token);
        }
      }
    }
    return json({ ok: true, sent, failed });
  } catch (error) {
    console.error("Push service error", error instanceof Error ? error.message : "unknown");
    return json({ error: "Push notification request failed" }, 500);
  }
});

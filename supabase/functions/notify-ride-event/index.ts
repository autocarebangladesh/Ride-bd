import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2";

const headers = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, apikey, x-client-info, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Content-Type": "application/json",
};

function response(data: unknown, status = 200) {
  return new Response(JSON.stringify(data), { status, headers });
}

const messages: Record<string, { title: string; message: string }> = {
  accepted: { title: "Rider পাওয়া গেছে", message: "একজন Rider আপনার রাইড গ্রহণ করেছেন।" },
  driver_arriving: { title: "Rider আসছেন", message: "আপনার Rider পিকআপ লোকেশনের দিকে আসছেন।" },
  in_progress: { title: "রাইড শুরু হয়েছে", message: "আপনার রাইড শুরু হয়েছে।" },
  completed: { title: "রাইড সম্পন্ন", message: "আপনার রাইড সম্পন্ন হয়েছে।" },
  cancelled: { title: "রাইড বাতিল", message: "আপনার রাইডটি বাতিল করা হয়েছে।" },
};

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers });
  if (req.method !== "POST") return response({ error: "POST required" }, 405);

  try {
    const authorization = req.headers.get("Authorization") ?? "";
    if (!authorization.startsWith("Bearer ")) return response({ error: "Login required" }, 401);

    const url = Deno.env.get("SUPABASE_URL");
    const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
    const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
    if (!url || !anonKey || !serviceKey) return response({ error: "Server configuration missing" }, 503);

    const authClient = createClient(url, anonKey, {
      auth: { persistSession: false, autoRefreshToken: false },
    });
    const { data: authData, error: authError } =
      await authClient.auth.getUser(authorization.slice(7));
    if (authError || !authData.user) return response({ error: "Invalid session" }, 401);
    const userId = authData.user.id;

    const body = await req.json();
    const rideId = typeof body.ride_id === "string" ? body.ride_id : "";
    const event = typeof body.event === "string" ? body.event : "";
    const template = messages[event];
    if (!rideId || !template) return response({ error: "Valid ride_id and event required" }, 400);

    const admin = createClient(url, serviceKey, {
      auth: { persistSession: false, autoRefreshToken: false },
    });
    const { data: ride, error } = await admin.from("rbd_rides")
      .select("id,customer_user_id,rider_user_id,status")
      .eq("id", rideId)
      .maybeSingle();
    if (error) throw error;
    if (!ride) return response({ error: "Ride not found" }, 404);

    const isCustomer = ride.customer_user_id === userId;
    const isRider = ride.rider_user_id === userId;
    const { data: profile } = await admin.from("rbd_profiles")
      .select("role")
      .eq("id", userId)
      .maybeSingle();
    if (!isCustomer && !isRider && profile?.role !== "admin") {
      return response({ error: "Not a ride participant" }, 403);
    }

    let recipients: string[] = [];
    if (["accepted", "driver_arriving", "in_progress", "completed"].includes(event)) {
      if (!isRider || profile?.role !== "rider") {
        return response({ error: "Only assigned rider can send this event" }, 403);
      }
      if (ride.status !== event) return response({ error: "Ride status does not match event" }, 409);
      recipients = [ride.customer_user_id];
    } else if (event === "cancelled") {
      if (profile?.role !== "admin" && !isCustomer && !isRider) {
        return response({ error: "Not authorized" }, 403);
      }
      if (ride.status !== "cancelled") return response({ error: "Ride is not cancelled" }, 409);
      recipients = profile?.role === "admin"
        ? [ride.customer_user_id, ...(ride.rider_user_id ? [ride.rider_user_id] : [])]
        : [isCustomer ? ride.rider_user_id : ride.customer_user_id].filter(Boolean) as string[];
    }

    if (!recipients.length) return response({ ok: true, sent: 0, reason: "No recipient" });

    // Persist in-app notifications first. This powers the Realtime inbox even
    // when the recipient is offline; FCM remains a separate best-effort channel.
    const { error: notificationError } = await admin.from("rbd_notifications").insert(
      recipients.map((recipientId) => ({
        user_id: recipientId,
        title: template.title,
        message: template.message,
        is_read: false,
      })),
    );
    if (notificationError) {
      console.error("Ride in-app notification insert failed", notificationError.message);
      return response({ error: "Could not save ride notification" }, 500);
    }

    const pushResponse = await fetch(`${url}/functions/v1/send-push`, {
      method: "POST",
      headers: { "apikey": serviceKey, "Content-Type": "application/json" },
      body: JSON.stringify({
        user_ids: recipients,
        title: template.title,
        message: template.message,
        data: { type: "ride_event", ride_id: rideId, event },
      }),
    });
    const result = await pushResponse.json().catch(() => ({}));
    if (!pushResponse.ok) {
      console.error("Ride event push failed", pushResponse.status);
      return response({ ok: true, in_app_saved: recipients.length, push_error: "Push service unavailable" });
    }
    return response({ ok: true, in_app_saved: recipients.length, recipients: recipients.length, push: result });
  } catch (error) {
    console.error("Ride notification failed", error instanceof Error ? error.message : "unknown");
    return response({ error: "Ride notification failed" }, 500);
  }
});

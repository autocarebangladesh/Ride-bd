import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2";

const headers = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, apikey, x-client-info, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Content-Type": "application/json",
};

function reply(data: unknown, status = 200) {
  return new Response(JSON.stringify(data), { status, headers });
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers });
  if (req.method !== "POST") return reply({ error: "POST required" }, 405);

  try {
    const authorization = req.headers.get("Authorization") ?? "";
    if (!authorization.startsWith("Bearer ")) return reply({ error: "Login required" }, 401);

    const url = Deno.env.get("SUPABASE_URL");
    const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
    const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
    if (!url || !anonKey || !serviceKey) return reply({ error: "Server configuration missing" }, 503);

    const token = authorization.slice(7);
    const authClient = createClient(url, anonKey, {
      auth: { persistSession: false, autoRefreshToken: false },
    });
    const { data: authData, error: authError } = await authClient.auth.getUser(token);
    if (authError || !authData.user) return reply({ error: "Invalid session" }, 401);
    const userId = authData.user.id;

    const body = await req.json();
    const rideId = typeof body.ride_id === "string" ? body.ride_id : "";
    const messageId = typeof body.message_id === "string" ? body.message_id : "";
    if (!rideId || !messageId) return reply({ error: "ride_id and message_id are required" }, 400);

    const admin = createClient(url, serviceKey, {
      auth: { persistSession: false, autoRefreshToken: false },
    });
    const { data: ride, error: rideError } = await admin.from("rbd_rides")
      .select("id,customer_user_id,rider_user_id,status")
      .eq("id", rideId)
      .maybeSingle();
    if (rideError) throw new Error("Could not verify ride");
    if (!ride) return reply({ error: "Ride not found" }, 404);

    const activeStatuses = ["accepted", "driver_arriving", "in_progress"];
    if (!activeStatuses.includes(ride.status)) {
      return reply({ ok: true, sent: 0, reason: "Chat notifications are limited to active rides" });
    }
    const isCustomer = ride.customer_user_id === userId;
    const isRider = ride.rider_user_id === userId;
    if (!isCustomer && !isRider) return reply({ error: "Not a ride participant" }, 403);

    const { data: message, error: messageError } = await admin.from("rbd_ride_messages")
      .select("id,ride_id,sender_user_id")
      .eq("id", messageId)
      .eq("ride_id", rideId)
      .maybeSingle();
    if (messageError) throw new Error("Could not verify chat message");
    if (!message || message.sender_user_id !== userId) {
      return reply({ error: "Message does not belong to the signed-in sender" }, 403);
    }

    const recipient = isCustomer ? ride.rider_user_id : ride.customer_user_id;
    if (!recipient || recipient === userId) return reply({ ok: true, sent: 0, reason: "No other ride participant" });

    const pushResponse = await fetch(`${url}/functions/v1/send-push`, {
      method: "POST",
      headers: { "apikey": serviceKey, "Content-Type": "application/json" },
      body: JSON.stringify({
        user_ids: [recipient],
        title: "Ride BD — নতুন মেসেজ",
        message: "আপনার চলমান রাইডে নতুন মেসেজ এসেছে।",
        data: { type: "ride_chat", ride_id: rideId, message_id: messageId },
      }),
    });
    const pushResult = await pushResponse.json().catch(() => ({}));
    if (!pushResponse.ok) {
      console.error("Chat push delivery failed", pushResponse.status);
      return reply({ ok: false, push_error: "Push service unavailable" }, 502);
    }
    return reply({ ok: true, push: pushResult });
  } catch (error) {
    console.error("Chat notification error", error instanceof Error ? error.message : "unknown");
    return reply({ error: "Chat notification failed" }, 500);
  }
});

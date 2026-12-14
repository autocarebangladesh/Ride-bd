import { createClient } from "npm:@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Content-Type": "application/json",
};

function json(data: unknown, status = 200) {
  return new Response(JSON.stringify(data), { status, headers: corsHeaders });
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return json({ error: "Method not allowed" }, 405);

  try {
    const authHeader = req.headers.get("Authorization") ?? "";
    if (!authHeader.startsWith("Bearer ")) return json({ error: "Login required" }, 401);
    const token = authHeader.slice(7);
    const url = Deno.env.get("SUPABASE_URL");
    const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
    const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
    if (!url || !anonKey || !serviceKey) throw new Error("Server configuration is incomplete");

    const authClient = createClient(url, anonKey, {
      auth: { persistSession: false, autoRefreshToken: false },
    });
    const { data: authData, error: authError } = await authClient.auth.getUser(token);
    if (authError || !authData.user) return json({ error: "Invalid login session" }, 401);
    const userId = authData.user.id;

    const admin = createClient(url, serviceKey, {
      auth: { persistSession: false, autoRefreshToken: false },
    });

    const body = await req.json();
    const vehicleType = String(body.vehicle_type ?? "");
    const pickup = String(body.pickup_address ?? "").trim();
    const destination = String(body.destination_address ?? "").trim();
    const pickupLat = Number(body.pickup_lat);
    const pickupLng = Number(body.pickup_lng);
    const destinationLat = Number(body.destination_lat);
    const destinationLng = Number(body.destination_lng);
    const promoCode = String(body.promo_code ?? "").trim().toUpperCase().slice(0, 32);

    if (!["bike", "car", "cng"].includes(vehicleType)) return json({ error: "Invalid vehicle type" }, 400);
    if (!pickup || !destination || pickup.length > 500 || destination.length > 500) {
      return json({ error: "Pickup and destination are required (maximum 500 characters)" }, 400);
    }
    const coords = [pickupLat, pickupLng, destinationLat, destinationLng];
    if (!coords.every(Number.isFinite) ||
        pickupLat < 20.5 || pickupLat > 26.8 || destinationLat < 20.5 || destinationLat > 26.8 ||
        pickupLng < 88.0 || pickupLng > 92.8 || destinationLng < 88.0 || destinationLng > 92.8) {
      return json({ error: "Pickup and destination must be valid Bangladesh coordinates" }, 400);
    }
    if (Math.abs(pickupLat - destinationLat) < 0.000001 &&
        Math.abs(pickupLng - destinationLng) < 0.000001) {
      return json({ error: "Pickup and destination must be different" }, 400);
    }

    const { data: profile, error: profileError } = await admin
      .from("rbd_profiles").select("role").eq("id", userId).maybeSingle();
    if (profileError) throw profileError;
    if (profile?.role !== "customer") return json({ error: "Customer account required" }, 403);

    // Enforce Admin App Control settings on the trusted server, not only in the UI.
    const { data: appControlRow, error: appControlError } = await admin
      .from("rbd_app_settings")
      .select("setting_value")
      .eq("setting_key", "app_control")
      .maybeSingle();
    if (appControlError) throw appControlError;
    const appControl = (appControlRow?.setting_value ?? {}) as Record<string, unknown>;
    if (appControl.maintenance_mode === true) {
      const message = String(appControl.maintenance_message ?? "").trim();
      return json({ error: message || "Ride BD-তে সাময়িকভাবে নতুন বুকিং বন্ধ আছে। পরে আবার চেষ্টা করুন।" }, 503);
    }
    const vehicleEnabled = (appControl.vehicle_enabled ?? {}) as Record<string, unknown>;
    if (Object.prototype.hasOwnProperty.call(vehicleEnabled, vehicleType) && vehicleEnabled[vehicleType] !== true) {
      return json({ error: "এই মুহূর্তে নির্বাচিত গাড়ির বুকিং বন্ধ আছে। অন্য গাড়ি নির্বাচন করুন।" }, 409);
    }
    const configuredRadius = Number(appControl.matching_radius_km ?? 15);
    const matchingRadiusKm = Number.isFinite(configuredRadius) && configuredRadius >= 1 && configuredRadius <= 100
      ? configuredRadius : 15;

    const routeUrl = new URL(
      `https://router.project-osrm.org/route/v1/driving/${pickupLng},${pickupLat};${destinationLng},${destinationLat}`,
    );
    routeUrl.searchParams.set("overview", "false");
    routeUrl.searchParams.set("steps", "false");
    const routeResponse = await fetch(routeUrl, { signal: AbortSignal.timeout(12000) });
    if (!routeResponse.ok) return json({ error: "Road route service is temporarily unavailable. Please try again." }, 503);
    const routeData = await routeResponse.json();
    const route = routeData?.routes?.[0];
    if (routeData?.code !== "Ok" || !route) {
      return json({ error: "A drivable road route could not be found for these locations." }, 422);
    }

    const distanceKm = Number(route.distance) / 1000;
    const minutes = Math.ceil(Number(route.duration) / 60);
    if (!Number.isFinite(distanceKm) || distanceKm <= 0 || distanceKm > 1000 ||
        !Number.isFinite(minutes) || minutes < 0 || minutes > 1440) {
      return json({ error: "The route estimate is invalid. Please choose the locations again." }, 422);
    }

    const { data: fare, error: fareError } = await admin
      .from("rbd_fare_settings")
      .select("base_fare,per_km,per_minute,minimum_fare")
      .eq("vehicle_type", vehicleType)
      .order("updated_at", { ascending: false })
      .limit(1)
      .maybeSingle();
    if (fareError) throw fareError;
    if (!fare) return json({ error: "Fare settings are not configured" }, 503);

    const base = Number(fare.base_fare);
    const perKm = Number(fare.per_km);
    const perMinute = Number(fare.per_minute);
    const minimum = Number(fare.minimum_fare);
    const estimatedFare = Math.round(Math.max(minimum, base + perKm * distanceKm + perMinute * minutes) * 100) / 100;

    const { data: ride, error: insertError } = await admin
      .from("rbd_rides")
      .insert({
        customer_user_id: userId,
        vehicle_type: vehicleType,
        pickup_address: pickup,
        destination_address: destination,
        pickup_lat: pickupLat,
        pickup_lng: pickupLng,
        destination_lat: destinationLat,
        destination_lng: destinationLng,
        estimated_fare: estimatedFare,
        original_fare: estimatedFare,
        discount_amount: 0,
        payment_method: "cash",
        status: "requested",
      })
      .select("id")
      .single();
    if (insertError) throw insertError;

    let finalFare = estimatedFare;
    let discountAmount = 0;
    if (promoCode) {
      const { data: promoResult, error: promoError } = await admin.rpc("rbd_apply_promo_to_ride", {
        p_ride_id: ride.id,
        p_customer_id: userId,
        p_code: promoCode,
        p_original_fare: estimatedFare,
      });
      if (promoError) {
        await admin.from("rbd_rides").delete().eq("id", ride.id).eq("customer_user_id", userId);
        return json({ error: promoError.message || "Promo code could not be applied" }, 400);
      }
      finalFare = Number(promoResult?.final_fare ?? estimatedFare);
      discountAmount = Number(promoResult?.discount_amount ?? 0);
    }

    let nearbyDriverCount = 0;
    let pushSent = 0;
    let pushFailed = 0;
    let pushError: string | null = null;

    // Notify nearby online riders with an approved vehicle of the requested type.
    // Push failure must never fail a successfully-created booking.
    try {
      const [{ data: online }, { data: approved }] = await Promise.all([
        admin.from("rbd_rider_status")
          .select("rider_user_id,current_lat,current_lng,last_seen")
          .eq("is_online", true)
          .gt("last_seen", new Date(Date.now() - 2 * 60 * 1000).toISOString()),
        admin.from("rbd_vehicles")
          .select("user_id")
          .eq("vehicle_type", vehicleType)
          .eq("approval_status", "approved"),
      ]);
      const approvedIds = new Set((approved ?? []).map((v: any) => v.user_id));
      const nearbyIds = (online ?? []).filter((r: any) => {
        if (!approvedIds.has(r.rider_user_id) || r.current_lat == null || r.current_lng == null) return false;
        const rad = (v: number) => v * Math.PI / 180;
        const dLat = rad(pickupLat - Number(r.current_lat));
        const dLng = rad(pickupLng - Number(r.current_lng));
        const a = Math.sin(dLat / 2) ** 2 +
          Math.cos(rad(Number(r.current_lat))) * Math.cos(rad(pickupLat)) *
          Math.sin(dLng / 2) ** 2;
        const km = 6371 * 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
        return km <= matchingRadiusKm;
      }).map((r: any) => r.rider_user_id);
      nearbyDriverCount = nearbyIds.length;
      if (nearbyIds.length) {
        const pushResponse = await fetch(`${url}/functions/v1/send-push`, {
          method: "POST",
          headers: { "apikey": serviceKey, "Content-Type": "application/json" },
          body: JSON.stringify({
            user_ids: nearbyIds,
            title: "নতুন Ride Request",
            message: `নতুন ${vehicleType === "bike" ? "Bike" : vehicleType === "cng" ? "CNG" : "Car"} রাইড এসেছে। কাছাকাছি থাকলে অ্যাপে দেখুন।`,
            data: { type: "new_ride", ride_id: ride.id },
          }),
        });
        const pushResult = await pushResponse.json().catch(() => ({}));
        pushSent = Number(pushResult.sent ?? 0);
        pushFailed = Number(pushResult.failed ?? 0);
        if (!pushResponse.ok || pushResult.error) {
          pushError = "Push service unavailable";
        } else if (pushSent === 0) {
          pushError = String(pushResult.reason ?? "No active driver device token");
        }
      } else {
        pushError = "No nearby online approved driver";
      }
    } catch (_) {
      pushError = "Push service temporarily unavailable";
      // Keep booking successful even if push service is temporarily unavailable.
    }

    return json({
      ride_id: ride.id,
      distance_km: Math.round(distanceKm * 100) / 100,
      estimated_minutes: minutes,
      estimated_fare: finalFare,
      original_fare: estimatedFare,
      discount_amount: discountAmount,
      promo_code: promoCode || null,
      payment_method: "cash",
      nearby_drivers: nearbyDriverCount,
      push_sent: pushSent,
      push_failed: pushFailed,
      push_error: pushError,
    });
  } catch (error) {
    const message = error instanceof Error ? error.message : "Unexpected server error";
    return json({ error: message }, 500);
  }
});

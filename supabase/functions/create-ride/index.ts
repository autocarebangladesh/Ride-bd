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

    if (!["bike", "car"].includes(vehicleType)) return json({ error: "Invalid vehicle type" }, 400);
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
        payment_method: "cash",
        status: "requested",
      })
      .select("id")
      .single();
    if (insertError) throw insertError;

    return json({
      ride_id: ride.id,
      distance_km: Math.round(distanceKm * 100) / 100,
      estimated_minutes: minutes,
      estimated_fare: estimatedFare,
      payment_method: "cash",
    });
  } catch (error) {
    const message = error instanceof Error ? error.message : "Unexpected server error";
    return json({ error: message }, 500);
  }
});

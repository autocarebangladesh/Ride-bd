-- Return assigned driver contact details only to the customer who owns an active ride.
-- The existing v1 RPC remains unchanged for backward compatibility.
CREATE OR REPLACE FUNCTION public.rbd_customer_track_ride_v2(p_ride_id uuid)
RETURNS TABLE(
  ride_id uuid,
  status text,
  vehicle_type text,
  estimated_fare numeric,
  rider_lat double precision,
  rider_lng double precision,
  rider_last_seen timestamptz,
  rider_name text,
  rider_phone text
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_user uuid := auth.uid();
BEGIN
  IF v_user IS NULL THEN
    RAISE EXCEPTION 'Login required';
  END IF;

  RETURN QUERY
  SELECT
    r.id,
    r.status,
    r.vehicle_type,
    COALESCE(r.final_fare, r.estimated_fare),
    CASE WHEN r.status IN ('accepted', 'driver_arriving', 'in_progress')
      THEN s.current_lat ELSE NULL END,
    CASE WHEN r.status IN ('accepted', 'driver_arriving', 'in_progress')
      THEN s.current_lng ELSE NULL END,
    CASE WHEN r.status IN ('accepted', 'driver_arriving', 'in_progress')
      THEN s.last_seen ELSE NULL END,
    CASE WHEN r.status IN ('accepted', 'driver_arriving', 'in_progress')
      THEN p.full_name ELSE NULL END,
    CASE WHEN r.status IN ('accepted', 'driver_arriving', 'in_progress')
      THEN p.phone ELSE NULL END
  FROM public.rbd_rides AS r
  LEFT JOIN public.rbd_rider_status AS s
    ON s.rider_user_id = r.rider_user_id
  LEFT JOIN public.rbd_profiles AS p
    ON p.id = r.rider_user_id
   AND p.role = 'rider'
  WHERE r.id = p_ride_id
    AND r.customer_user_id = v_user;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Ride not found';
  END IF;
END;
$function$;

REVOKE ALL ON FUNCTION public.rbd_customer_track_ride_v2(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.rbd_customer_track_ride_v2(uuid) TO authenticated;

CREATE OR REPLACE FUNCTION public.rbd_accept_ride(p_ride_id uuid)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_vehicle_type text;
  v_pickup_lat double precision;
  v_pickup_lng double precision;
  v_rider_lat double precision;
  v_rider_lng double precision;
  v_distance_km double precision;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Login required';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.rbd_profiles
    WHERE id = v_user_id AND role = 'rider'
  ) THEN
    RAISE EXCEPTION 'Rider account required';
  END IF;

  SELECT vehicle_type, pickup_lat, pickup_lng
  INTO v_vehicle_type, v_pickup_lat, v_pickup_lng
  FROM public.rbd_rides
  WHERE id = p_ride_id
    AND status = 'requested'
    AND rider_user_id IS NULL
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Ride is no longer available';
  END IF;

  -- Lock this rider's status row so two simultaneous accept requests cannot
  -- assign two separate active rides to the same rider.
  SELECT current_lat, current_lng
  INTO v_rider_lat, v_rider_lng
  FROM public.rbd_rider_status
  WHERE rider_user_id = v_user_id
    AND is_online = true
    AND last_seen > now() - interval '2 minutes'
  FOR UPDATE;

  IF NOT FOUND OR v_rider_lat IS NULL OR v_rider_lng IS NULL THEN
    RAISE EXCEPTION 'Go online and update GPS before accepting a ride';
  END IF;

  IF EXISTS (
    SELECT 1
    FROM public.rbd_rides
    WHERE rider_user_id = v_user_id
      AND status IN ('accepted', 'driver_arriving', 'in_progress')
  ) THEN
    RAISE EXCEPTION 'Complete or cancel your current ride before accepting another ride';
  END IF;

  IF v_pickup_lat IS NULL OR v_pickup_lng IS NULL THEN
    RAISE EXCEPTION 'Ride pickup location is unavailable';
  END IF;

  v_distance_km := 6371 * 2 * asin(sqrt(
    power(sin(radians(v_pickup_lat - v_rider_lat) / 2), 2) +
    cos(radians(v_rider_lat)) * cos(radians(v_pickup_lat)) *
    power(sin(radians(v_pickup_lng - v_rider_lng) / 2), 2)
  ));

  IF v_distance_km > 15 THEN
    RAISE EXCEPTION 'Ride is outside the 15 km matching area';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.rbd_vehicles
    WHERE user_id = v_user_id
      AND vehicle_type = v_vehicle_type
      AND approval_status = 'approved'
  ) THEN
    RAISE EXCEPTION 'Approved matching vehicle required';
  END IF;

  UPDATE public.rbd_rides
  SET rider_user_id = v_user_id,
      status = 'accepted'
  WHERE id = p_ride_id
    AND status = 'requested'
    AND rider_user_id IS NULL;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Ride already accepted';
  END IF;

  RETURN true;
END;
$function$;

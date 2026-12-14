-- Ride BD: align rider matching with Admin-configured radius and harden ad event tracking.
-- Safe defaults preserve current behavior: 15 km, maintenance off, all vehicle types enabled.

INSERT INTO public.rbd_app_settings (setting_key, setting_value, updated_at)
VALUES ('app_control', jsonb_build_object(
  'maintenance_mode', false,
  'maintenance_message', '',
  'vehicle_enabled', jsonb_build_object('bike', true, 'car', true, 'cng', true),
  'matching_radius_km', 15
), now())
ON CONFLICT (setting_key) DO NOTHING;

CREATE OR REPLACE FUNCTION public.rbd_accept_ride(p_ride_id uuid)
RETURNS boolean LANGUAGE plpgsql SECURITY DEFINER SET search_path TO ''
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_vehicle_type text;
  v_pickup_lat double precision;
  v_pickup_lng double precision;
  v_rider_lat double precision;
  v_rider_lng double precision;
  v_distance_km double precision;
  v_radius_km double precision := 15;
  v_setting jsonb;
  v_radius_text text;
BEGIN
  IF v_user_id IS NULL THEN RAISE EXCEPTION 'Login required'; END IF;
  IF NOT EXISTS (SELECT 1 FROM public.rbd_profiles WHERE id=v_user_id AND role='rider') THEN
    RAISE EXCEPTION 'Rider account required';
  END IF;

  SELECT setting_value INTO v_setting FROM public.rbd_app_settings WHERE setting_key='app_control';
  v_radius_text := v_setting ->> 'matching_radius_km';
  IF v_radius_text ~ '^[0-9]+([.][0-9]+)?$' THEN v_radius_km := v_radius_text::double precision; END IF;
  IF v_radius_km < 1 OR v_radius_km > 100 THEN v_radius_km := 15; END IF;

  SELECT vehicle_type,pickup_lat,pickup_lng INTO v_vehicle_type,v_pickup_lat,v_pickup_lng
  FROM public.rbd_rides
  WHERE id=p_ride_id AND status='requested' AND rider_user_id IS NULL
  FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Ride is no longer available'; END IF;

  SELECT current_lat,current_lng INTO v_rider_lat,v_rider_lng
  FROM public.rbd_rider_status
  WHERE rider_user_id=v_user_id AND is_online=true AND last_seen>now()-interval '2 minutes'
  FOR UPDATE;
  IF NOT FOUND OR v_rider_lat IS NULL OR v_rider_lng IS NULL THEN
    RAISE EXCEPTION 'Go online and update GPS before accepting a ride';
  END IF;
  IF EXISTS (SELECT 1 FROM public.rbd_rides WHERE rider_user_id=v_user_id AND status IN ('accepted','driver_arriving','in_progress')) THEN
    RAISE EXCEPTION 'Complete or cancel your current ride before accepting another ride';
  END IF;
  IF v_pickup_lat IS NULL OR v_pickup_lng IS NULL THEN RAISE EXCEPTION 'Ride pickup location is unavailable'; END IF;

  v_distance_km := 6371*2*asin(sqrt(
    power(sin(radians(v_pickup_lat-v_rider_lat)/2),2) +
    cos(radians(v_rider_lat))*cos(radians(v_pickup_lat))*
    power(sin(radians(v_pickup_lng-v_rider_lng)/2),2)
  ));
  IF v_distance_km > v_radius_km THEN
    RAISE EXCEPTION 'Ride is outside the configured matching area (% km)',v_radius_km;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.rbd_vehicles WHERE user_id=v_user_id AND vehicle_type=v_vehicle_type AND approval_status='approved') THEN
    RAISE EXCEPTION 'Approved matching vehicle required';
  END IF;
  UPDATE public.rbd_rides SET rider_user_id=v_user_id,status='accepted'
  WHERE id=p_ride_id AND status='requested' AND rider_user_id IS NULL;
  IF NOT FOUND THEN RAISE EXCEPTION 'Ride already accepted'; END IF;
  RETURN true;
END;
$function$;

CREATE OR REPLACE FUNCTION public.rbd_rider_available_rides()
RETURNS TABLE(ride_id uuid,vehicle_type text,pickup_address text,destination_address text,pickup_lat double precision,pickup_lng double precision,estimated_fare numeric,distance_km numeric,created_at timestamptz)
LANGUAGE plpgsql SECURITY DEFINER SET search_path TO ''
AS $function$
DECLARE
  v_user uuid := auth.uid();
  v_lat double precision;
  v_lng double precision;
  v_radius_km double precision := 15;
  v_setting jsonb;
  v_radius_text text;
BEGIN
  IF v_user IS NULL THEN RAISE EXCEPTION 'Login required'; END IF;
  IF NOT EXISTS (SELECT 1 FROM public.rbd_profiles WHERE id=v_user AND role='rider') THEN
    RAISE EXCEPTION 'Rider account required';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.rbd_rider_status WHERE rider_user_id=v_user AND is_online=true AND last_seen>now()-interval '2 minutes') THEN
    RAISE EXCEPTION 'Go online and enable location first';
  END IF;
  SELECT current_lat,current_lng INTO v_lat,v_lng FROM public.rbd_rider_status WHERE rider_user_id=v_user;
  IF v_lat IS NULL OR v_lng IS NULL THEN RAISE EXCEPTION 'Rider location not available'; END IF;

  SELECT setting_value INTO v_setting FROM public.rbd_app_settings WHERE setting_key='app_control';
  v_radius_text := v_setting ->> 'matching_radius_km';
  IF v_radius_text ~ '^[0-9]+([.][0-9]+)?$' THEN v_radius_km := v_radius_text::double precision; END IF;
  IF v_radius_km < 1 OR v_radius_km > 100 THEN v_radius_km := 15; END IF;

  RETURN QUERY
  SELECT r.id,r.vehicle_type,r.pickup_address,r.destination_address,r.pickup_lat,r.pickup_lng,r.estimated_fare,
    (6371*2*asin(sqrt(
      power(sin(radians(r.pickup_lat-v_lat)/2),2) +
      cos(radians(v_lat))*cos(radians(r.pickup_lat))*
      power(sin(radians(r.pickup_lng-v_lng)/2),2)
    )))::numeric AS distance_km,
    r.created_at
  FROM public.rbd_rides r
  WHERE r.status='requested' AND r.rider_user_id IS NULL
    AND EXISTS (SELECT 1 FROM public.rbd_vehicles v WHERE v.user_id=v_user AND v.vehicle_type=r.vehicle_type AND v.approval_status='approved')
    AND r.pickup_lat IS NOT NULL AND r.pickup_lng IS NOT NULL
    AND (6371*2*asin(sqrt(
      power(sin(radians(r.pickup_lat-v_lat)/2),2) +
      cos(radians(v_lat))*cos(radians(r.pickup_lat))*
      power(sin(radians(r.pickup_lng-v_lng)/2),2)
    ))) <= v_radius_km
  ORDER BY distance_km ASC,r.created_at ASC
  LIMIT 30;
END;
$function$;

CREATE OR REPLACE FUNCTION public.rbd_record_ad_event_v1(p_ad_id uuid,p_event text)
RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path TO ''
AS $function$
BEGIN
  IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Login required'; END IF;
  IF p_event NOT IN ('impression','click') THEN RAISE EXCEPTION 'Invalid ad event'; END IF;
  UPDATE public.rbd_ad_campaigns
  SET impressions=impressions+CASE WHEN p_event='impression' THEN 1 ELSE 0 END,
      clicks=clicks+CASE WHEN p_event='click' THEN 1 ELSE 0 END,
      updated_at=now()
  WHERE id=p_ad_id AND is_active=true AND now()>=starts_at AND now()<ends_at;
END;
$function$;

REVOKE ALL ON FUNCTION public.rbd_record_ad_event_v1(uuid,text) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.rbd_record_ad_event_v1(uuid,text) TO authenticated;

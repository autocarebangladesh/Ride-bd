-- Add CNG Auto-Rickshaw as a supported Ride BD vehicle category.
-- Existing Bike and Car rows and bookings are preserved.

DO $$
DECLARE c record;
BEGIN
  FOR c IN
    SELECT conname, conrelid::regclass AS tbl
    FROM pg_constraint
    WHERE conrelid IN ('public.rbd_vehicles'::regclass,'public.rbd_fare_settings'::regclass,'public.rbd_rides'::regclass)
      AND contype = 'c'
      AND pg_get_constraintdef(oid) ILIKE '%vehicle_type%'
  LOOP
    EXECUTE format('ALTER TABLE %s DROP CONSTRAINT %I', c.tbl, c.conname);
  END LOOP;
END $$;

ALTER TABLE public.rbd_vehicles
  ADD CONSTRAINT rbd_vehicles_vehicle_type_check CHECK (vehicle_type IN ('bike','car','cng'));
ALTER TABLE public.rbd_rides
  ADD CONSTRAINT rbd_rides_vehicle_type_check CHECK (vehicle_type IN ('bike','car','cng'));
ALTER TABLE public.rbd_fare_settings
  ADD CONSTRAINT rbd_fare_settings_vehicle_type_check CHECK (vehicle_type IN ('bike','car','cng'));

-- Provisional CNG fare: Admin can change it from Ride BD Admin.
INSERT INTO public.rbd_fare_settings(vehicle_type,base_fare,per_km,per_minute,minimum_fare)
VALUES ('cng',25,12,0.35,50)
ON CONFLICT (vehicle_type) DO NOTHING;

DO $$
DECLARE r record; d text;
BEGIN
  FOR r IN
    SELECT p.oid
    FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace
    WHERE n.nspname='public' AND p.proname IN ('rbd_submit_rider_application','rbd_request_vehicle_update')
  LOOP
    d := pg_get_functiondef(r.oid);
    d := replace(d, '(''bike'', ''car'')', '(''bike'', ''car'', ''cng'')');
    EXECUTE d;
  END LOOP;
END $$;

-- Include CNG in Admin fare updates and public fare lookup.
DO $$
DECLARE r record; d text;
BEGIN
  FOR r IN
    SELECT p.oid
    FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace
    WHERE n.nspname='public' AND p.proname IN ('rbd_admin_update_fare_v2','rbd_get_public_fares')
  LOOP
    d := pg_get_functiondef(r.oid);
    d := replace(d, $old$p_vehicle_type NOT IN ('bike', 'car')$old$, $new$p_vehicle_type NOT IN ('bike', 'car', 'cng')$new$);
    d := replace(d, $old$'Vehicle type must be bike or car'$old$, $new$'Vehicle type must be bike, car or cng'$new$);
    d := replace(d, $old$f.vehicle_type in ('bike','car')$old$, $new$f.vehicle_type in ('bike','car','cng')$new$);
    EXECUTE d;
  END LOOP;
END $$;

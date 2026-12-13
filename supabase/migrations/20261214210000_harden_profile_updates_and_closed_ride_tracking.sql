-- Security hardening for Ride BD profiles and customer ride tracking.
-- Apply through the reviewed migration process; do not run against production
-- until the migration history has been reconciled and approved.

-- A user may edit only ordinary profile fields, never their role or identity.
revoke update on table public.rbd_profiles from authenticated;
revoke update (id, full_name, phone, role, created_at, avatar_path)
  on table public.rbd_profiles from authenticated;
grant update (full_name, phone, avatar_path)
  on table public.rbd_profiles to authenticated;

-- A customer may see live driver coordinates only while the ride is active.
-- Closed rides retain their history but must not expose a driver's later location.
create or replace function public.rbd_customer_track_ride(p_ride_id uuid)
returns table (
  ride_id uuid,
  status text,
  vehicle_type text,
  estimated_fare numeric,
  rider_lat double precision,
  rider_lng double precision,
  rider_last_seen timestamptz
)
language plpgsql
security definer
set search_path to ''
as $function$
declare
  v_user uuid := auth.uid();
begin
  if v_user is null then
    raise exception 'Login required';
  end if;

  return query
  select
    r.id,
    r.status,
    r.vehicle_type,
    coalesce(r.final_fare, r.estimated_fare),
    case when r.status in ('accepted', 'driver_arriving', 'in_progress')
      then s.current_lat else null end,
    case when r.status in ('accepted', 'driver_arriving', 'in_progress')
      then s.current_lng else null end,
    case when r.status in ('accepted', 'driver_arriving', 'in_progress')
      then s.last_seen else null end
  from public.rbd_rides as r
  left join public.rbd_rider_status as s
    on s.rider_user_id = r.rider_user_id
  where r.id = p_ride_id
    and r.customer_user_id = v_user;

  if not found then
    raise exception 'Ride not found';
  end if;
end;
$function$;

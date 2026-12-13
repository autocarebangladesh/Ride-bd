create or replace function public.rbd_cancel_ride(p_ride_id uuid)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := auth.uid();
  v_customer uuid;
  v_rider uuid;
  v_status text;
  v_role text;
begin
  if v_user is null then raise exception 'Login required'; end if;
  select role into v_role from public.rbd_profiles where id=v_user;
  select customer_user_id,rider_user_id,status
    into v_customer,v_rider,v_status
    from public.rbd_rides where id=p_ride_id for update;
  if not found then raise exception 'Ride not found'; end if;
  if v_status in ('completed','cancelled') then raise exception 'Ride already closed'; end if;
  if v_role='admin' then null;
  elsif v_user=v_customer and v_status='requested' then null;
  elsif v_user=v_rider and v_status in ('accepted','driver_arriving') then null;
  else raise exception 'You cannot cancel this ride';
  end if;
  update public.rbd_rides set status='cancelled' where id=p_ride_id;
  delete from public.rbd_promo_redemptions where ride_id=p_ride_id;
  if v_user=v_customer and v_rider is not null then
    insert into public.rbd_notifications(user_id,title,message)
    values(v_rider,'Ride Cancelled','Customer cancelled the ride.');
  elsif v_customer is not null then
    insert into public.rbd_notifications(user_id,title,message)
    values(v_customer,'Ride Cancelled','Your ride has been cancelled.');
  end if;
  return true;
end;
$$;
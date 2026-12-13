create or replace function public.rbd_ride_chat_counterparty_phone(p_ride_id uuid)
returns text
language plpgsql
security definer
set search_path = public, auth
as $$
declare v_phone text;
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  select p.phone into v_phone
  from public.rbd_rides r
  join public.rbd_profiles p on p.id = case
    when r.customer_user_id = auth.uid() then r.rider_user_id
    when r.rider_user_id = auth.uid() then r.customer_user_id
    else null end
  where r.id = p_ride_id
    and r.status in ('accepted', 'driver_arriving', 'in_progress');
  if not found then raise exception 'Active ride participant not found'; end if;
  return v_phone;
end;
$$;
revoke all on function public.rbd_ride_chat_counterparty_phone(uuid) from public;
grant execute on function public.rbd_ride_chat_counterparty_phone(uuid) to authenticated;

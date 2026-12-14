create or replace function public.rbd_is_active_ride_chat_participant(p_ride_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public, auth
as $$
  select exists (
    select 1 from public.rbd_rides r
    where r.id = p_ride_id
      and auth.uid() in (r.customer_user_id, r.rider_user_id)
      and r.status in ('accepted', 'driver_arriving', 'in_progress')
  );
$$;
revoke all on function public.rbd_is_active_ride_chat_participant(uuid) from public;
grant execute on function public.rbd_is_active_ride_chat_participant(uuid) to authenticated;

drop policy if exists rbd_ride_messages_select_participant on public.rbd_ride_messages;
create policy rbd_ride_messages_select_participant
on public.rbd_ride_messages for select to authenticated
using (public.rbd_is_active_ride_chat_participant(ride_id));

drop policy if exists rbd_ride_messages_insert_participant on public.rbd_ride_messages;
create policy rbd_ride_messages_insert_participant
on public.rbd_ride_messages for insert to authenticated
with check (
  sender_user_id = auth.uid()
  and public.rbd_is_active_ride_chat_participant(ride_id)
);

drop policy if exists rbd_ride_chat_select_participant on storage.objects;
create policy rbd_ride_chat_select_participant on storage.objects
for select to authenticated
using (
  bucket_id = 'rbd-ride-chat'
  and public.rbd_is_active_ride_chat_participant(
    nullif((storage.foldername(name))[1], '')::uuid
  )
);

drop policy if exists rbd_ride_chat_insert_participant on storage.objects;
create policy rbd_ride_chat_insert_participant on storage.objects
for insert to authenticated
with check (
  bucket_id = 'rbd-ride-chat'
  and (storage.foldername(name))[2] = (select auth.uid())::text
  and public.rbd_is_active_ride_chat_participant(
    nullif((storage.foldername(name))[1], '')::uuid
  )
);

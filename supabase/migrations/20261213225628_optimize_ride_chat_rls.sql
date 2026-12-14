-- Keep chat writes participant-scoped while avoiding per-row auth.uid() evaluation.
create index if not exists rbd_ride_messages_sender_user_id_idx
  on public.rbd_ride_messages (sender_user_id);

drop policy if exists rbd_ride_messages_insert_participant
  on public.rbd_ride_messages;
create policy rbd_ride_messages_insert_participant
  on public.rbd_ride_messages
  for insert
  to authenticated
  with check (
    sender_user_id = (select auth.uid())
    and public.rbd_is_active_ride_chat_participant(ride_id)
  );

drop policy if exists rbd_ride_chat_insert_participant
  on storage.objects;
create policy rbd_ride_chat_insert_participant
  on storage.objects
  for insert
  to authenticated
  with check (
    bucket_id = 'rbd-ride-chat'
    and (storage.foldername(name))[2] = (select auth.uid())::text
    and public.rbd_is_active_ride_chat_participant(
      (nullif((storage.foldername(name))[1], ''))::uuid
    )
  );

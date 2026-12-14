-- Keep grants narrow: existing row-level policies restrict each driver to their own rows.
grant select on table public.rbd_vehicles to authenticated;
grant select on table public.rbd_rider_status to authenticated;

create table if not exists public.rbd_ride_messages (
  id uuid primary key default gen_random_uuid(),
  ride_id uuid not null references public.rbd_rides(id) on delete cascade,
  sender_user_id uuid not null references auth.users(id) on delete cascade,
  message_text text,
  attachment_path text,
  created_at timestamptz not null default now(),
  constraint rbd_ride_messages_payload_check check (
    (nullif(trim(message_text), '') is not null and attachment_path is null)
    or (message_text is null and attachment_path is not null)
  )
);
create index if not exists rbd_ride_messages_ride_created_idx
  on public.rbd_ride_messages (ride_id, created_at);
alter table public.rbd_ride_messages enable row level security;
grant select, insert on public.rbd_ride_messages to authenticated;

drop policy if exists rbd_ride_messages_select_participant on public.rbd_ride_messages;
create policy rbd_ride_messages_select_participant
on public.rbd_ride_messages for select to authenticated
using (exists (
  select 1 from public.rbd_rides r
  where r.id = ride_id
    and auth.uid() in (r.customer_user_id, r.rider_user_id)
    and r.status not in ('cancelled', 'completed')
));

drop policy if exists rbd_ride_messages_insert_participant on public.rbd_ride_messages;
create policy rbd_ride_messages_insert_participant
on public.rbd_ride_messages for insert to authenticated
with check (
  sender_user_id = auth.uid()
  and exists (
    select 1 from public.rbd_rides r
    where r.id = ride_id
      and auth.uid() in (r.customer_user_id, r.rider_user_id)
      and r.status not in ('cancelled', 'completed')
  )
);

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('rbd-ride-chat', 'rbd-ride-chat', false, 5242880,
        array['image/jpeg','image/png','image/webp'])
on conflict (id) do update
set public = false, file_size_limit = 5242880,
    allowed_mime_types = array['image/jpeg','image/png','image/webp'];

drop policy if exists rbd_ride_chat_select_participant on storage.objects;
create policy rbd_ride_chat_select_participant on storage.objects
for select to authenticated
using (
  bucket_id = 'rbd-ride-chat'
  and exists (
    select 1 from public.rbd_rides r
    where r.id::text = (storage.foldername(name))[1]
      and auth.uid() in (r.customer_user_id, r.rider_user_id)
      and r.status not in ('cancelled', 'completed')
  )
);
drop policy if exists rbd_ride_chat_insert_participant on storage.objects;
create policy rbd_ride_chat_insert_participant on storage.objects
for insert to authenticated
with check (
  bucket_id = 'rbd-ride-chat'
  and (storage.foldername(name))[2] = (select auth.uid())::text
  and exists (
    select 1 from public.rbd_rides r
    where r.id::text = (storage.foldername(name))[1]
      and auth.uid() in (r.customer_user_id, r.rider_user_id)
      and r.status not in ('cancelled', 'completed')
  )
);

do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'rbd_ride_messages'
  ) then
    alter publication supabase_realtime add table public.rbd_ride_messages;
  end if;
end $$;

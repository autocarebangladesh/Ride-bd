-- Ensure ride chat messages are published to Supabase Realtime.
-- Idempotent: leave the publication unchanged if the table is already included.
do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime')
     and not exists (
       select 1
       from pg_publication_tables
       where pubname = 'supabase_realtime'
         and schemaname = 'public'
         and tablename = 'rbd_ride_messages'
     ) then
    alter publication supabase_realtime add table public.rbd_ride_messages;
  end if;
end
$$;

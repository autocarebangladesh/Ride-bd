-- Enable foreground in-app notification updates for signed-in Ride BD users.
-- Applied to Ride BD production after confirming the table and publication.
do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime')
     and not exists (
       select 1
       from pg_publication_tables
       where pubname = 'supabase_realtime'
         and schemaname = 'public'
         and tablename = 'rbd_notifications'
     ) then
    alter publication supabase_realtime add table public.rbd_notifications;
  end if;
end
$$;

-- Enable foreground in-app notification updates for signed-in Ride BD users.
-- This migration is committed to the feature branch only; it has NOT been
-- applied to the production database.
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

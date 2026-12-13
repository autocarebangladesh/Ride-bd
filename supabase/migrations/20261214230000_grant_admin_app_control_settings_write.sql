-- Allow signed-in clients to issue writes against app settings.
-- The existing rbd_settings_admin_all RLS policy remains the authorization
-- boundary: only rbd_is_admin() users can INSERT/UPDATE rows.
-- Non-admin authenticated users still cannot write any setting.
grant insert, update on table public.rbd_app_settings to authenticated;

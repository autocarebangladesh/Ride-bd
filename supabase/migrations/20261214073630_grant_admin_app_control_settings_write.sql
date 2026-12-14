-- Keep app-control writes restricted to authenticated Admins.
-- Applied to Ride BD production; RLS policy rbd_settings_admin_all remains the Admin-only gate.
-- The existing rbd_settings_admin_all policy checks rbd_is_admin() in both
-- USING and WITH CHECK, so authenticated non-admin users cannot write rows.
-- SELECT is already granted and remains governed by existing SELECT policies.
revoke insert, update on table public.rbd_app_settings from anon, public;
grant insert, update on table public.rbd_app_settings to authenticated;

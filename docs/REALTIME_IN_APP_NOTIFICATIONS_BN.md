# Ride BD in-app realtime notifications

The customer and driver apps now subscribe to INSERT events on `public.rbd_notifications` while signed in. The subscription filters each event by the current user's ID before refreshing the notification list and showing an in-app banner.

## What this provides
- New notifications appear while the app is open and connected.
- Existing row-level security continues to limit notification reads to the signed-in user.
- No Firebase service-account private key is required for this foreground in-app path.

## Limitation
This is not an operating-system push notification. If the app is closed, suspended, or disconnected, the user will not receive a banner from this Realtime listener. Background delivery still requires a push provider such as Firebase Cloud Messaging with valid server credentials.

## Database migration
The feature branch includes `20261214220000_enable_realtime_notifications.sql` to add `rbd_notifications` to the `supabase_realtime` publication when needed. It has not been applied to production. Reconcile the existing migration history and review before applying.

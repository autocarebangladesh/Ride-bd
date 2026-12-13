# Ride BD

Ride BD is a Bangladesh-focused bike and car ride-booking application.

## Project status

This repository is the separate Ride BD project. It does not contain or modify AutoCare Bangladesh.

The Supabase backend is maintained in the separate Ride BD Supabase project. Flutter customer, rider, and admin interfaces are being added here.

## Launch scope

- Customer and rider authentication
- Bike and car ride requests
- Cash-only customer payments
- Rider online/offline and ride status
- Rider earnings and commission remittance
- Admin review and operational dashboard

## Important

This is a development project, not a production-ready ride-hailing service. Before launch, complete map routing, live/background GPS, push notifications, security review, device testing, and applicable Bangladesh regulatory requirements.

Never commit Supabase service-role keys, passwords, SMS secrets, or other private credentials. Use only the public anon/publishable key in a properly configured client app, with server-side authorization enforced by Supabase.

## Backend

Supabase project: Ride BD (separate project). Database objects use the `rbd_` prefix.

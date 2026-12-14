# Ride BD Android Firebase Setup

Ride BD-এর তিনটি Android app-এর জন্য Firebase Android registration/configuration repository-তে রাখা আছে:

- Firebase project: `ride-bd-6e7e8`
- Customer package: `com.ridebd.ride_bd` — `firebase/google-services.json`
- Driver package: `com.ridebd.driver` — `firebase/google-services-driver.json`
- Admin package: `com.ridebd.admin` — `firebase/google-services-admin.json`

## Configuration checks

GitHub Actions Android build workflow checks the three Firebase JSON files and selects the matching file before each app flavor build. The Firebase JSON files contain Android client configuration; they are not Firebase Admin service-account credentials.

To verify a package registration, inspect `client[].client_info.android_client_info.package_name` in the matching JSON file. Do not replace the Customer config with Driver or Admin config.

## Background push notifications

Android client configuration alone does not authorize server-side Firebase Cloud Messaging sends. For background/closed-app push, configure the Supabase Edge Function secret `FIREBASE_SERVICE_ACCOUNT_JSON` with the Firebase Admin SDK service-account JSON in the Supabase dashboard. Never commit that private credential or paste it into chat. Foreground Supabase Realtime notifications do not require this service-account secret.

## Package IDs

- Customer: `com.ridebd.ride_bd`
- Driver: `com.ridebd.driver`
- Admin: `com.ridebd.admin`

App display names:
- Customer: `Ride BD – সম্মানিত যাত্রী`
- Driver: `Ride BD সম্মানিত ড্রাইভার`
- Admin: `Ride BD Admin`

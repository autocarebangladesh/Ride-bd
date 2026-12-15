# Ride BD V2 — নতুন অ্যাপ কোড

এই branch-এ নতুন অ্যাপগুলো পুরোনো Flutter UI থেকে আলাদা করে লেখা হচ্ছে।

## অ্যাপ
- `apps/customer` — Ride BD – সম্মানিত যাত্রী
- `apps/driver` — Ride BD সম্মানিত ড্রাইভার
- `apps/admin` — Ride BD Admin (Flutter Web dashboard)
- `packages/ridebd_core` — shared theme এবং Supabase initialization

## Backend
বর্তমান Ride BD Supabase project ও schema অপরিবর্তিত রাখা হয়েছে। কোনো production SQL migration বা data change এই rewrite commit-এ করা হয়নি। Service-role key কখনো client app-এ রাখা যাবে না।

## Build
প্রতিটি app directory থেকে:
```sh
flutter pub get
flutter analyze
flutter test
```
Build করার সময় Supabase public URL ও anon/publishable key dart-define দিয়ে দিতে হবে:
```sh
flutter build apk --release --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
```

## Release gate
UI scaffold এবং source compilation সফল হওয়া production readiness নয়। Role authorization, RLS, driver accept race conditions, real-time chat/photo storage, FCM, GPS background tracking, SOS, payment/earnings/commission এবং physical-device tests আলাদাভাবে সম্পন্ন ও যাচাই করতে হবে।

# Ride BD — বাংলা সেটআপ

Repository: https://github.com/autocarebangladesh/Ride-bd

## বর্তমান Starter
- Supabase email/password sign-up ও login
- Customer Bike/Car cash booking RPC
- Pickup GPS: ফোনের foreground location permission নিয়ে বর্তমান latitude/longitude বসায়
- Rider online/offline RPC, ride accept/status update
- Rider commission summary এবং commission জমার অনুরোধ
- Admin dashboard summary RPC
- GitHub Actions দিয়ে Android debug APK build workflow

## Supabase configuration
GitHub Repository → Settings → Secrets and variables → Actions-এ এই দুইটি Repository Secret যোগ করুন:
- `SUPABASE_URL` = Ride BD Supabase project URL
- `SUPABASE_ANON_KEY` = Ride BD public anon/publishable key

কখনোই service_role/secret key, database password বা SMS secret GitHub-এ দেবেন না।

## APK build
GitHub → Actions → Build Ride BD Android APK → Run workflow।
সফল হলে workflow artifact থেকে `ride-bd-debug-apk` ডাউনলোড করুন।

## Android GPS permission
`android/SETUP_ANDROID_PERMISSIONS.md` অনুসারে generated Flutter Android project-এর `AndroidManifest.xml`-এ foreground location permissions যোগ করতে হবে।

## এখনও অসম্পূর্ণ
এটি এখনও পূর্ণাঙ্গ ride-hailing app নয়। Destination-এর GPS manually দিতে হয়; Google Maps route/directions, road-distance fare, nearby available ride auto-list, background rider GPS, push notifications, full admin review/fare/user management UI, SOS escalation, production signing, legal/compliance review ও end-to-end testing বাকি। Backend ride fare বর্তমানে pickup/destination GPS-এর straight-line distance ব্যবহার করে।

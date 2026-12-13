# Ride BD — বাংলা সেটআপ

## এই Repository
GitHub: https://github.com/autocarebangladesh/Ride-bd

এটি Ride BD-এর আলাদা Flutter প্রজেক্ট। AutoCare Bangladesh-এর কোড বা Supabase প্রজেক্ট এখানে ব্যবহার করবেন না।

## বর্তমান কোডে কী আছে
- Flutter project configuration
- Supabase initialization
- Email/password sign up ও login
- Login session screen
- Logout

## Android ফোন থেকে কোড দেখা
GitHub Repository খুলে ফাইলের নাম চাপুন। কোড কপি করা যাবে। তবে Flutter APK build করতে Flutter SDK-সহ computer অথবা cloud build environment প্রয়োজন।

## Supabase configuration
Supabase Dashboard → Ride BD project → Settings → API থেকে Project URL এবং publishable/anon key নিন।

কখনোই service_role/secret key, database password বা SMS secret Flutter app বা GitHub-এ দেবেন না।

Build করার উদাহরণ:
flutter pub get
flutter run --dart-define=SUPABASE_URL=YOUR_PROJECT_URL --dart-define=SUPABASE_ANON_KEY=YOUR_PUBLIC_ANON_KEY

## গুরুত্বপূর্ণ সীমাবদ্ধতা
এই Starter এখনো সম্পূর্ণ Ride BD app নয়। Customer/Rider role resolver, booking UI, fare display, map routing, live/background GPS, push notification, admin dashboard, rider approval, support/SOS workflow, cash reconciliation এবং production security/device testing বাকি। এগুলো backend function-এর প্রকৃত schema ও permission যাচাই করে যুক্ত করতে হবে।

কাস্টমার payment launch scope Cash-only। Rider platform commission remittance আলাদা হিসাব।

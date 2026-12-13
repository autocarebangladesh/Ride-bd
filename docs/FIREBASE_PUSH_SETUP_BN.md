# Ride BD — Firebase Push Notification Setup (বাংলা)

## বর্তমান প্রস্তুতি
- Supabase-এ `public.rbd_device_tokens` টেবিল তৈরি হয়েছে।
- RLS চালু; ৪টি policy-তে ব্যবহারকারী কেবল নিজের device token দেখতে/যোগ/আপডেট/মুছতে পারবে।
- `anon`-এর table access নেই; `authenticated`-এর প্রয়োজনীয় access আছে।
- Firebase/FCM এখনো চালু নয়; কোনো push পাঠানো হচ্ছে না।

## মালিকের কাছ থেকে যা প্রয়োজন
1. Firebase Console-এ Ride BD-এর জন্য আলাদা Firebase project তৈরি করুন।
2. Android app package ID-র সঙ্গে মিলে এমন Android app register করে `google-services.json` ডাউনলোড করুন।
3. ওই `google-services.json` ফাইলটি ChatGPT-তে attachment হিসেবে দিন। এটি GitHub-এ commit করার আগে ফাইলের package ID যাচাই করতে হবে।
4. Firebase Project Settings → Service accounts থেকে Firebase Admin SDK service-account credential তৈরি/ডাউনলোড করুন। **এই JSON ফাইল ChatGPT chat বা GitHub-এ পাঠাবেন/commit করবেন না।** এটি Supabase Dashboard → Edge Functions → Secrets-এ secure secret হিসেবে যোগ করতে হবে। Function-এর code ও প্রয়োজনীয় secret name আমি প্রস্তুত করে দেব।

## Android configuration ছাড়া কেন শেষ করা যাচ্ছে না
FlutterFire Messaging চালু করতে Firebase Android app-এর generated config এবং Gradle integration প্রয়োজন। এগুলো ছাড়া token registration ও FCM initialization বাস্তব ডিভাইসে কাজ করবে না। অনুমান করে package ID বা Firebase credentials তৈরি করা যাবে না।

## নিরাপত্তা
- Supabase `service_role`, database password, Firebase private key বা service-account JSON কোনো public repository-তে রাখবেন না।
- FCM server credential কেবল Supabase Edge Function secret-এ থাকবে।
- Device token ব্যক্তিগত ডেটা হিসেবে বিবেচনা করুন; RLS policy ছাড়া কখনো public করবেন না।
- Push notification-এ সংবেদনশীল ride/customer তথ্য পাঠাবেন না; শুধু প্রয়োজনীয় সংক্ষিপ্ত alert পাঠাবেন।

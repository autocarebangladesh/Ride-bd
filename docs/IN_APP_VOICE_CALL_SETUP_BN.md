# Ride BD — In-app Voice Call Setup (Agora RTC)

## কলের পরিকল্পনা
- Customer ও assigned Driver একই active ride-এর chat screen থেকে voice call শুরু করতে পারবেন।
- কল হবে অ্যাপের ভেতরে Agora RTC দিয়ে; শুধু ফোনের dialer খোলা হবে না।
- Microphone permission, call invite/accept/decline, mute, speaker, end-call এবং disconnect handling প্রয়োজন।
- App Certificate কখনো Android app, GitHub বা ChatGPT chat-এ রাখা যাবে না। Token শুধু trusted Supabase Edge Function থেকে তৈরি হবে।

## মালিকের কাছ থেকে প্রয়োজন
1. https://console.agora.io/ এ account খুলে একটি Project তৈরি করুন।
2. Project-এর App ID সংগ্রহ করুন। এটি গোপন key নয়; GitHub Actions Secret AGORA_APP_ID হিসেবে সংরক্ষণ করা যাবে।
3. Project-এর Primary App Certificate সংগ্রহ করুন। এটি গোপন credential; Supabase Dashboard → Edge Functions → Secrets-এ AGORA_APP_CERTIFICATE নামে নিজে সেট করুন। Chat বা GitHub-এ পাঠাবেন না।
4. Agora project-এ token authentication চালু রাখুন। Production-এ server-generated RTC token ব্যবহার করতে হবে; client app-এ App Certificate রাখা যাবে না।

## এখনকার অবস্থা
- Ride BD chat-এর বর্তমান Call button ফোনের dialer খোলে; এটি in-app VoIP নয়।
- Agora credentials না থাকায় real voice session/token generation এবং দুই ফোনে call test সম্পন্ন করা সম্ভব নয়।
- Agora App ID ও server-side App Certificate প্রস্তুত হলে Agora RTC integration, secure token function, active-ride call signaling এবং two-device test সম্পন্ন করতে হবে।

## নিরাপত্তা
- AGORA_APP_CERTIFICATE শুধু Supabase Edge Function Secret-এ থাকবে।
- Channel name হবে ride-specific; token endpoint-এ caller-কে ride participant হিসেবে যাচাই করতে হবে।
- Call signaling কেবল সংশ্লিষ্ট active ride-এর দুই participant-এর মধ্যে সীমাবদ্ধ থাকবে।

# Ride BD — বাংলা সেটআপ ও বর্তমান অবস্থা

Repository: https://github.com/autocarebangladesh/Ride-bd  
Web app: https://autocarebangladesh.github.io/Ride-bd/

## অ্যাপের নির্ধারিত নিয়ম
- Bike ও Car বুকিং
- Customer payment: Cash only
- Admin commission: ১০% (Admin Dashboard থেকে পরিবর্তনযোগ্য)
- Rider commission জমা দেবে; Admin তা যাচাই করবে
- Ride BD-এর Supabase project আলাদা। AutoCare Bangladesh-এর project/database/repository পরিবর্তন করা হবে না।

## বর্তমানে কোডে থাকা সুবিধা
- Supabase email/password signup ও login এবং role অনুযায়ী Customer/Rider/Admin workspace
- Bike/Car booking; server-side Bangladesh coordinate validation, OSRM road-route distance/ETA ও server-side fare calculation
- Pickup/destination map ও বাংলা/ইংরেজি জায়গার suggestion
- Customer ride history, ride tracking refresh, cancellation, SOS ও in-app notification inbox
- Customer এবং Driver registration—দুই জায়গায় private profile photo upload
- Rider online/offline, approved vehicle অনুযায়ী available ride list, ride accept/status update, history, foreground GPS service, SOS ও in-app notification inbox
- Rider earning/commission summary ও commission remittance request
- Admin dashboard summary, rider/user list, vehicle approval, fare control, ১০% commission control, cash payment verification, commission remittance review, SOS ও notification tools
- Supabase create-ride Edge Function সক্রিয় এবং JWT verification চালু
- Notification table-এ user-scoped RLS policy

## Build অবস্থা (১৩-১২-২০২৬-এ সর্বশেষ যাচাই)
- Admin Web Build ও GitHub Pages deploy: সফল (workflow run 49143660462; ১৩-১২-২০২৬)
- Driver profile photo পরিবর্তনসহ নতুন Android Build run 49143660473 এখনো চলমান; Build সফল ও artifact তৈরি না হওয়া পর্যন্ত নতুন APK প্রস্তুত বলা যাবে না।
- আগের সফল Android debug APK পুরোনো commit-এর; নতুন কোড যাচাইয়ের জন্য সেটি ব্যবহার করবেন না।
- Android debug APK হলো testing APK, signed Play Store release নয়।

## নিরাপত্তা ও ডেটাবেস যাচাই
- Default commission ১০% setting ডেটাবেসে বসানো ও যাচাই করা হয়েছে।
- SOS/Admin support read functions-এর search_path harden করা হয়েছে।
- Rider rides, ratings ও document-upload policy-তে auth UID evaluation optimize করা হয়েছে।
- Duplicate rider-earnings index বাদ দেওয়া হয়েছে।
- সর্বশেষ security check-এ critical issue পাওয়া যায়নি।
- কিছু warning এখনও আছে: authenticated-only SECURITY DEFINER RPC-গুলোর role check আলাদা করে পর্যালোচনা করতে হবে; public fare RPC শুধু fare fields প্রকাশ করে; কয়েকটি SELECT policy-তে multiple permissive policy warning আছে।
- Leaked-password protection এখনও বন্ধ; Supabase Dashboard Auth settings থেকে enable করতে হবে, project plan/configuration-এ সমর্থিত হলে।
- Database-এ বাস্তব ride/payment/earning/remittance record এখনো নেই; তাই real transaction test সম্পন্ন হয়নি।

## Launch-এর আগে বাকি
- সর্বশেষ Driver profile photo code-সহ Android debug APK build সফল হওয়া এবং artifact যাচাই
- Customer → Rider accept → arriving → in progress → completed → cash payment → commission পুরো flow test
- Customer/Rider/Admin test account দিয়ে cancellation, SOS, payment ও permission abuse test
- বাস্তব Android ফোনে background/foreground GPS, “Allow all the time”, battery restriction ও force-stop আচরণ পরীক্ষা
- Firebase project/configuration ও real-device token setup করে push notification delivery যাচাই করা
- Public OSRM route service-এর rate-limit/traffic limitation বিবেচনায় production routing provider নির্ধারণ
- Signed release APK/AAB: মালিকের নিয়ন্ত্রণে থাকা signing key প্রয়োজন
- Privacy policy, Terms, support contact, Play Store এবং Bangladesh regulatory/compliance review

## জরুরি নিরাপত্তা
কখনো Supabase service_role/secret key, database password, SMS secret বা Android signing key GitHub source-এ commit করবেন না। Client app-এ কেবল public anon/publishable key ব্যবহার করতে হবে; sensitive action backend authorization দিয়ে সুরক্ষিত থাকবে।

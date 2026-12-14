# Ride BD — Pre-release Verification Plan (বাংলা)

এই checklist বাস্তব Android ফোন, Customer ও Driver account এবং Supabase test data দিয়ে সম্পন্ন করতে হবে। CI Build success একা production readiness প্রমাণ করে না।

## 1. নিরাপদ পরীক্ষার প্রস্তুতি
- [ ] Production customer/driver-কে বিরক্ত না করে আলাদা test account তৈরি।
- [ ] Customer app ও Driver app আলাদা Android ফোনে install।
- [ ] দুই ফোনে একই release candidate version/package যাচাই।
- [ ] Location, notification, camera/photo permission প্রয়োজন অনুযায়ী Allow।
- [ ] Firebase Android configuration ও Supabase project URL/key সঠিক কিনা যাচাই; কোনো service-role key app-এ রাখা যাবে না।
- [ ] Test চলাকালে ব্যবহৃত ride ID, সময়, app version ও screenshot নথিভুক্ত।

## 2. Account ও role access
- [ ] Customer signup/login, app বন্ধ করে reopen, ফোন restart-এর পর session থাকে।
- [ ] Driver signup/login এবং vehicle registration।
- [ ] Pending/unapproved driver নতুন ride accept করতে পারে না।
- [ ] Approved driver কেবল অনুমোদিত vehicle type-এর ride নিতে পারে।
- [ ] Customer account দিয়ে Rider/Admin privileged RPC বা screen access করা যায় না।
- [ ] Admin account ছাড়া Admin RPC প্রত্যাখ্যাত হয়।

## 3. Booking ও matching
- [ ] Bike, Car এবং CNG-র প্রতিটির জন্য আলাদা booking।
- [ ] Pickup/destination Bangladesh-এর valid coordinate; একই coordinate, out-of-range coordinate ও ফাঁকা address প্রত্যাখ্যাত।
- [ ] Fare server-side settings থেকে হিসাব হয়; app-এর পাঠানো fare বিশ্বাস করা হয় না।
- [ ] Maintenance Mode চালু থাকলে নতুন booking বন্ধ; বন্ধ করলে আবার booking চলে।
- [ ] Vehicle disabled থাকলে শুধু সেই vehicle booking বন্ধ থাকে।
- [ ] Matching radius 1–100 km এবং default 15 km কার্যকর।
- [ ] Nearby online + approved driver notification/available rides পায়।
- [ ] দূরের, offline, stale-location বা unapproved driver ride পায় না।
- [ ] একাধিক driver একই ride accept করার race test: একজনই সফল হয়।

## 4. Ride lifecycle ও location
- [ ] Requested → Accepted → Arrived → Started → Completed state transition সঠিক।
- [ ] অনুমোদিত নয় এমন status transition backend প্রত্যাখ্যান করে।
- [ ] Driver location update এবং customer live tracking বাস্তব ফোনে দেখা যায়।
- [ ] App background, screen lock, network loss/reconnect অবস্থায় GPS behaviour পরীক্ষা।
- [ ] Location permission Denied / While-in-use / Always (যেখানে প্রযোজ্য) অবস্থায় স্পষ্ট বার্তা।
- [ ] Cancel করলে customer/driver উভয়ের status update হয় এবং promo usage সঠিকভাবে release হয়।
- [ ] SOS alert admin-এ পৌঁছে; location ও ride reference সঠিক; test শেষে alert resolve করা হয়।

## 5. Chat, photo, call ও notification
- [ ] Active ride-এর customer ও assigned driver দুই দিকেই text chat করতে পারে।
- [ ] Chat/photo কেবল সংশ্লিষ্ট ride-এর অনুমোদিত participant দেখতে পারে।
- [ ] Non-participant অন্যের chat/photo পড়তে পারে না।
- [ ] Image upload size/type validation, failed upload retry ও network interruption পরীক্ষা।
- [ ] In-app call option সঠিক phone dialer-এ যায়; app নিজে গোপনে call শুরু করে না।
- [ ] Foreground, background ও terminated অবস্থায় FCM notification পরীক্ষা।
- [ ] Logout-এর পর আগের account-এর private notification আর আসে না।
- [ ] Firebase service account কেবল Supabase Edge Function secret-এ; repository/app bundle-এ নয়।

## 6. Cash, commission ও reports
- [ ] Payment method সর্বত্র Cash Only; কোনো অপ্রত্যাশিত online payment option নেই।
- [ ] Completed ride-এ final fare, driver earning ও admin commission একই ride record থেকে মেলে।
- [ ] Commission rate 10% default এবং Admin change করলে পরবর্তী ride-এ প্রযোজ্য হয়।
- [ ] Cancelled ride commission/earning-এ ভুলভাবে গণনা হয় না।
- [ ] Driver remittance submit, Admin approve/reject এবং balance reconciliation পরীক্ষা।
- [ ] Promo code: valid, expired, inactive, usage limit, per-user limit, minimum fare, max discount এবং cancellation flow পরীক্ষা।
- [ ] Admin dashboard totals database-এর underlying records-এর সঙ্গে reconcile হয়।

## 7. Security ও operational readiness
- [ ] Supabase RLS: customer নিজের profile/ride/chat/token ছাড়া অন্যের private data পড়তে পারে না।
- [ ] Driver কেবল assigned ride এবং নিজের earnings দেখতে পারে।
- [ ] Admin RPC প্রতিটি sensitive operation-এ server-side role check করে।
- [ ] Device tokens user-scoped; anon/public role-এ token table access নেই।
- [ ] Edge Function secrets, database password, service_role key, Firebase private key GitHub বা app bundle-এ নেই।
- [ ] Supabase Security Advisor issues review; SECURITY DEFINER function-এর owner, search_path ও execute grants যাচাই।
- [ ] Backup/restore ও incident contact প্রস্তুত।

## 8. Release build ও store
- [ ] GitHub Actions build/test সব pass।
- [ ] Debug build নয়, owner-controlled keystore দিয়ে signed release APK/AAB তৈরি।
- [ ] Keystore ও passwords GitHub Actions Secrets-এ; নিরাপদ offline backup রাখা।
- [ ] Clean install, upgrade install, uninstall/reinstall পরীক্ষা।
- [ ] Android supported versions, permission prompts, app links ও crash logs পরীক্ষা।
- [ ] Privacy Policy/Terms প্রকৃত data handling ও Bangladesh legal requirements অনুযায়ী operator/legal review শেষে final।
- [ ] Play Store Data Safety, content rating, screenshots, support contact ও privacy URL পূরণ।

## 9. Release decision
Release কেবল তখনই অনুমোদনযোগ্য যখন:
- [ ] Critical/High severity defect নেই।
- [ ] Booking → accept → tracking → chat → complete → cash/commission flow দুই ফোনে pass।
- [ ] Security/RLS tests pass।
- [ ] Signed release artifact install ও smoke test pass।
- [ ] Support/SOS operational owner এবং incident response process প্রস্তুত।

**গুরুত্বপূর্ণ:** কোনো checkbox শুধু code inspection বা CI pass দেখে tick করা যাবে না। পরীক্ষার প্রমাণ (test date, build SHA, ride ID, screenshot/log) সংরক্ষণ করতে হবে।

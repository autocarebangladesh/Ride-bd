# Ride BD — বর্তমান বাস্তবায়ন ও Launch Checklist

শেষ যাচাই: ১৩-১২-২০২৬। এই নথিতে build status ও live Supabase inspection অনুযায়ী অবস্থা লেখা হয়েছে। Code থাকা মানেই real device-এ verified নয়।

## স্থির সিদ্ধান্ত
- Product: Ride BD (স্বতন্ত্র Supabase project)
- Vehicle: Bike এবং Car
- Customer payment: Cash only
- Platform commission: ১০%, Admin Dashboard থেকে পরিবর্তনযোগ্য
- Rider weekly commission remittance workflow
- AutoCare Bangladesh-এর project/database/repository স্পর্শ করা যাবে না

## কোডে বাস্তবায়িত
- [x] Supabase email/password authentication
- [x] Role-aware Customer/Rider/Admin workspace
- [x] Bike/Car booking via JWT-protected create-ride Edge Function
- [x] Bangladesh coordinate validation; server-side OSRM road route distance/ETA and fare calculation
- [x] Fare settings: Bike ৳30 base + ৳18/km + ৳0.50/min, minimum ৳60; Car ৳60 base + ৳25/km + ৳1.50/min, minimum ৳150
- [x] Pickup/destination map and area suggestions
- [x] Customer ride history, tracking refresh, cancellation, SOS and in-app notifications
- [x] Rider online/offline, approved-vehicle matching, accept ride, status transitions, history, SOS and in-app notifications
- [x] Android Rider foreground GPS service code; physical-device verification still pending
- [x] Rider earnings, ১০% commission calculation trigger, commission summary and remittance request
- [x] Admin summary, user/rider listing, vehicle review, fare and commission controls, cash payment verification, remittance review, SOS and notification tools
- [x] User-scoped notification RLS
- [x] Firebase device-token table created with owner-only RLS (FCM initialization and sending still pending Firebase owner config)
- [x] Default commission_percent=10 inserted and verified
- [x] Hardened search_path on SOS/support admin list functions
- [x] Rider accept RPC now requires rider online, fresh GPS, approved matching vehicle and pickup within 15 km
- [x] Removed direct rider SELECT policy that exposed all requested rides; rider matching uses the filtered RPC
- [x] Public fare RPC is now authenticated-only (anon/PUBLIC execute revoked)
- [x] Optimized auth.uid() RLS expressions and removed one duplicate rider-earnings index
- [x] Web Build and GitHub Pages deployment succeeded

## Build status
- [x] Web Build succeeded for commit 7976423bc83cdbbfa2c7f97cd11b1a946ecea776
- [x] GitHub Pages deployment succeeded
- [x] Android debug APK build succeeded for commit 7976423bc83cdbbfa2c7f97cd11b1a946ecea776; testing artifact available until 20-12-2026
- [ ] Signed production APK/AAB not built

## Database / security observations
- [x] Notification SELECT and UPDATE policies are scoped to auth.uid()
- [x] rbd_admin_sos_list_v1 and rbd_admin_support_list_v1 now use an empty search_path
- [x] Rider-earnings duplicate index removed after confirming the remaining equivalent index is used
- [x] Latest critical-severity security issue query returned no critical findings
- [ ] 49 authenticated SECURITY DEFINER RPCs still produce generic advisor warnings. Anon execute is revoked; each callable function must retain role/ownership checks. Do not blanket-revoke them because app workflows use these RPCs.
- [ ] Multiple permissive SELECT-policy performance warnings remain on six tables; do not merge policies without preserving the exact access rules.
- [ ] Leaked-password protection remains disabled; enable from Supabase Auth settings if the project plan supports it.
- [ ] Database currently has zero rides, payments, earnings and commission remittances, so transaction flow has not been verified with real test users.

## External dependencies / cannot be completed without owner setup
- Firebase project and Android google-services.json for FCM push notifications; see docs/FIREBASE_PUSH_SETUP_BN.md
- Owner-controlled Android signing key for release build
- Real Android phone and test Rider account for GPS/background/battery tests
- Test Customer, approved Rider/vehicle and Admin accounts for end-to-end transaction verification
- Production routing provider/API plan; current public OSRM route is not traffic-aware and may be rate-limited
- Privacy policy, terms, support contacts, Play Store and Bangladesh regulatory/compliance review

## End-to-end release test still required
1. Customer signup/login and pickup/destination selection.
2. Bike and Car fare estimate; create cash ride.
3. Approved Rider goes online, receives matching ride and accepts it.
4. Rider transitions accepted → driver_arriving → in_progress → completed.
5. Confirm one payment record is created and customer cash receipt is verified by Admin.
6. Confirm one rider earning row is created at the configured commission percentage.
7. Rider submits commission remittance; Admin approves/rejects; balances reconcile.
8. Test cancellation, SOS, notifications, unauthorized role access and RLS isolation.
9. Repeat on real Android devices with location permissions and unstable network.

Debug APK is for testing only. Do not describe Ride BD as production-ready until the checks above and signed release are complete.

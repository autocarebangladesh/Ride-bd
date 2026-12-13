# Ride BD — বর্তমান বাস্তবায়ন ও Launch Checklist

শেষ যাচাই: ১৩-১২-২০২৬। Build status GitHub Actions থেকে এবং feature status source code inspection থেকে যাচাই করা হয়েছে। Code থাকা মানেই real device-এ verified নয়।

## স্থির সিদ্ধান্ত
- Product: Ride BD (স্বতন্ত্র Supabase project)
- Customer app: Ride BD – সম্মানিত যাত্রী
- Driver app: Ride BD সম্মানিত ড্রাইভার
- Admin panel: Ride BD Admin
- Vehicle: Bike এবং Car
- Customer payment: Cash only
- Platform commission: ১০%, Admin Dashboard থেকে পরিবর্তনযোগ্য
- AutoCare Bangladesh-এর project/database/repository স্পর্শ করা যাবে না

## কোডে বাস্তবায়িত
- [x] Supabase email/password authentication; phone OTP এখনো configured নয়
- [x] Role-aware Customer/Rider/Admin workspace
- [x] Bike/Car booking via JWT-protected create-ride Edge Function
- [x] Bangladesh coordinate validation; server-side OSRM road route distance/ETA and fare calculation
- [x] Fare settings: Bike ৳30 base + ৳18/km + ৳0.50/min, minimum ৳60; Car ৳60 base + ৳25/km + ৳1.50/min, minimum ৳150
- [x] Pickup/destination map and area suggestions
- [x] Customer ride history, tracking refresh, cancellation, SOS and in-app notifications
- [x] Customer booking form থেকে Promo Code পাঠানো এবং server-side discount validation/application
- [x] Customer booking result-এ original fare, discount এবং cash payable fare দেখানো
- [x] Rider online/offline, approved-vehicle matching, accept ride, status transitions, history, SOS and in-app notifications
- [x] Android Rider foreground GPS service code; physical-device verification still pending
- [x] Rider earnings, commission calculation trigger, commission summary and remittance request
- [x] Admin summary, user/rider listing, vehicle review, fare and commission controls, cash payment verification, remittance review, SOS, notification and promo-code tools
- [x] User-scoped notification RLS
- [x] Firebase initialization, device-token registration and token-refresh handling in app code; live FCM delivery still needs real-device verification
- [x] Default commission_percent=10 inserted and verified
- [x] Hardened search_path on SOS/support admin list functions
- [x] Rider accept RPC requires rider online, fresh GPS, approved matching vehicle and pickup within 15 km
- [x] Removed direct rider SELECT policy that exposed all requested rides; rider matching uses the filtered RPC
- [x] Public fare RPC is authenticated-only (anon/PUBLIC execute revoked)
- [x] Optimized auth.uid() RLS expressions and removed one duplicate rider-earnings index
- [x] Custom bottom navigation replaces Material NavigationBar constructors in both shells

## Build ও deploy status
- [x] Android Customer ও Driver debug APK build succeeded for commit 272e9a9fdc6c9d54877c578a49aa6f2da5d39a62
- [x] Flutter smoke tests succeeded in Android build workflow
- [x] APK artifact: ride-bd-android-builds (GitHub Actions run 49137271722; expires 12-01-2027)
- [x] Web build and GitHub Pages deployment succeeded for commit 272e9a9fdc6c9d54877c578a49aa6f2da5d39a62
- [x] Admin web path configured: https://autocarebangladesh.github.io/Ride-bd/admin/
- [ ] Signed production APK/AAB not built

## Database / security observations
- [x] Notification SELECT and UPDATE policies are scoped to auth.uid()
- [x] rbd_admin_sos_list_v1 and rbd_admin_support_list_v1 use an empty search_path
- [x] Rider-earnings duplicate index removed after confirming the remaining equivalent index is used
- [x] Latest critical-severity security issue query returned no critical findings (previous inspection)
- [ ] 49 authenticated SECURITY DEFINER RPCs previously produced generic advisor warnings. Anon execute was revoked; each callable function must retain role/ownership checks. Do not blanket-revoke them.
- [ ] Multiple permissive SELECT-policy performance warnings previously remained on six tables; do not merge policies without preserving exact access rules.
- [ ] Leaked-password protection previously remained disabled; recheck and enable from Supabase Auth settings if supported.
- [ ] No real transaction flow has yet been confirmed with test Customer, approved Rider and Admin accounts.

## External dependencies / owner setup
- Supabase Phone Auth + SMS provider credentials for OTP login
- Customer profile photo storage/bucket and upload flow
- Firebase Android app configuration for each installed app and real-device push verification
- Owner-controlled Android signing key for release build
- Real Android phone and approved test Rider account for GPS/background/battery tests
- Test Customer, approved Rider/vehicle and Admin accounts for end-to-end transaction verification
- Production routing provider/API plan; current public OSRM route is not traffic-aware and may be rate-limited
- Privacy policy, terms, support contacts, Play Store and Bangladesh regulatory/compliance review

## End-to-end release test still required
1. Customer signup/login and profile setup.
2. Customer pickup/destination selection and Bike/Car fare estimate.
3. Promo Code valid/invalid/limit tests and cash fare reconciliation.
4. Create cash ride; approved Rider goes online, receives matching ride and accepts it.
5. Rider transitions accepted → driver_arriving → in_progress → completed.
6. Confirm one payment record is created and customer cash receipt is verified by Admin.
7. Confirm one rider earning row is created at configured commission percentage.
8. Rider submits commission remittance; Admin approves/rejects; balances reconcile.
9. Test cancellation, SOS, notifications, unauthorized role access and RLS isolation.
10. Repeat on real Android devices with location permissions and unstable network.

Debug APK is for testing only. Do not describe Ride BD as production-ready until the checks above and signed release are complete.

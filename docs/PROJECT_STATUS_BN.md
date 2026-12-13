# Ride BD — সম্পূর্ণ অ্যাপ বাস্তবায়ন পরিকল্পনা

এই নথি হলো বর্তমান starter APK থেকে production-ready Ride BD-তে যাওয়ার কাজের তালিকা। কোনো item পরীক্ষা/বাস্তবায়ন না হলে তাকে সম্পন্ন বলা যাবে না।

## স্থির সিদ্ধান্ত
- Product: Ride BD (স্বতন্ত্র Supabase project)
- Vehicle: Bike এবং Car
- Customer payment: Cash only (প্রাথমিক launch)
- Platform commission: 10%, Admin Dashboard থেকে পরিবর্তনযোগ্য
- Customer fare এবং Rider-এর platform commission remittance আলাদা ledger-এ থাকবে
- AutoCare Bangladesh-এর project/database/repository স্পর্শ করা যাবে না

## বর্তমান starter-এ থাকা কাজ
- [x] Supabase email/password authentication
- [x] Bike/Car booking RPC integration
- [x] Pickup-এর foreground GPS permission ও location capture
- [x] Rider online/offline RPC call
- [x] Ride accept/status RPC call
- [x] Rider commission summary/remittance RPC call
- [x] Admin summary RPC call
- [x] GitHub Actions debug APK build workflow
- [ ] Device-এ end-to-end verified নয়

## Customer App — বাকি
- [ ] Role-aware customer-only navigation
- [ ] Map view এবং place search/autocomplete
- [ ] Road-route distance ও ETA (straight-line distance নয়)
- [ ] Fare estimate UI এবং fare breakdown
- [ ] Nearby/available rider matching state
- [ ] Ride lifecycle screen: searching, accepted, arriving, in progress, completed, cancelled
- [ ] Live rider location map এবং trip refresh/realtime
- [ ] Cash payment confirmation, receipt, ride history
- [ ] Rating/review, SOS ও support entry points

## Rider App — বাকি
- [ ] Role-aware rider-only navigation
- [ ] Rider profile, vehicle details ও document upload/status
- [ ] Admin approval state এবং approval rejection reason
- [ ] Online/offline state persisted from backend
- [ ] Available ride request list (poll/realtime), accept/decline
- [ ] Navigation/deep link to pickup and destination
- [ ] Foreground service/background location with Android notification and battery handling
- [ ] Active ride lifecycle controls and customer contact safeguards
- [ ] Earnings ledger, commission due, remittance history/status
- [ ] Weekly commission reminder/notification

## Admin Dashboard — বাকি
- [ ] Secure admin-only routing and session authorization
- [ ] Customer/rider search and profile view
- [ ] Rider and vehicle approval/rejection
- [ ] Document review (private storage, signed access)
- [ ] Live/active ride monitoring
- [ ] Fare settings management with validation/audit trail
- [ ] Commission rate management (initial 10%)
- [ ] Commission remittance review/approve/reject
- [ ] Reports: rides, cash fares, platform commission, rider dues
- [ ] Support tickets and SOS queue
- [ ] Admin action audit log

## Cross-platform / release work
- [ ] Push notification provider and device-token registration
- [ ] Secure secrets/configuration and RLS/RPC authorization audit
- [ ] Fix and test pending commission reservation logic to prevent multiple pending submissions exceeding due
- [ ] Tighten cash-only payment constraints consistently across database
- [ ] Unit, integration, permission, abuse and end-to-end tests
- [ ] Signed Android release build and secure signing-key handling
- [ ] Privacy policy, terms, support contact, Play Console compliance
- [ ] Pilot launch and monitoring

## গুরুত্বপূর্ণ বাধা / external setup
- Map search, road routing and ETA need a chosen maps/routing provider and its API key/billing configuration.
- Push notifications need a provider project and credentials.
- Background GPS needs Android platform configuration and real-device testing.
- Signed Play Store release requires a signing key controlled by the owner. Never commit signing keys or service-role keys.
- Debug APK is for testing only; it is not a Play Store release.

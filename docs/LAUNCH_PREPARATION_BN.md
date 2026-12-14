# Ride BD — Launch প্রস্তুতির কাজ

সর্বশেষ কোড-পর্যালোচনা: ১৪ ডিসেম্বর ২০২৬  
Repository: `autocarebangladesh/Ride-bd`  
এই নথি কেবল Ride BD-এর জন্য; AutoCare BD-এর কোনো project বা database এতে অন্তর্ভুক্ত নয়।

## এই পরিবর্তনে যোগ করা হয়েছে
- [x] Privacy Policy-এর বাংলা ওয়েব পেজ: `/legal/privacy.html`
- [x] Terms of Service-এর বাংলা ওয়েব পেজ: `/legal/terms.html`
- [x] Customer, Driver ও Admin-এর login/signup screen-এ Privacy ও Terms লিংক।
- [x] GitHub Pages deployment workflow-তে legal page publish ধাপ।
- [x] Pickup/destination map-এর প্রাথমিক zoom 12 থেকে 14; zoom 19 পর্যন্ত করা যায়, যাতে neighbourhood/গলির রাস্তা কাছ থেকে দেখা সহজ হয়।

## এখনো কোড/অপারেশনাল প্রস্তুতি প্রয়োজন
1. **Official support contact:** Ride BD-এর জন্য আলাদা অফিসিয়াল ফোন নম্বর, ইমেইল ও অভিযোগ গ্রহণের সময় নির্ধারণ করে অ্যাপ/ওয়েবসাইটে প্রকাশ করতে হবে। কোনো ব্যক্তিগত বা অন্য ব্যবসার নম্বর অনুমতি ছাড়া ব্যবহার করা যাবে না।
2. **Legal review:** Privacy Policy ও Terms প্রাথমিক খসড়া। প্রকৃত data retention, deletion request process, cancellation/fare dispute rules এবং বাংলাদেশের প্রযোজ্য আইন অনুযায়ী review করে final করতে হবে।
3. **Release signing:** Owner-controlled Android keystore তৈরি করে GitHub Actions Secrets-এ `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD` যোগ করতে হবে। Secret বা keystore chat বা repository-তে দেওয়া যাবে না।
4. **Firebase release readiness:** Customer, Driver ও Admin package-এর Firebase configuration ঠিক আছে কিনা Firebase Console-এ যাচাই করতে হবে; push notification-এর বাস্তব delivery পরীক্ষা বাকি।
5. **Maps production readiness:** বর্তমান app OpenStreetMap tiles, Nominatim place search এবং public OSRM routing ব্যবহার করে। Public endpoints production traffic-এর জন্য guaranteed নয়; usage policy, capacity, caching এবং commercial provider/hosted service পরিকল্পনা করতে হবে। OSRM ETA live traffic-aware নয়।
6. **Store readiness:** App icon, screenshots, app description, privacy URL, content rating, data safety declaration, developer contact এবং release AAB প্রস্তুত করতে হবে।
7. **Support operations:** রাইড বাতিল, cash fare dispute, safety complaint, SOS escalation এবং driver/customer account suspension-এর জন্য লিখিত SOP ও দায়িত্বপ্রাপ্ত ব্যক্তি নির্ধারণ করতে হবে।

## যে বিষয়গুলো পরীক্ষা ছাড়া নিশ্চিত বলা যাবে না
- সরু গলি/প্রতিটি রাস্তার map coverage ও route correctness।
- Customer থেকে Driver পর্যন্ত live GPS, background location ও battery behaviour।
- Chat/photo/call ও foreground/background push delivery।
- Cash collection, commission, rider earning, remittance এবং Admin reports-এর সম্পূর্ণ transaction reconciliation।
- Signed APK/AAB install, Android version compatibility এবং Play Store review outcome।

## Release build
Android workflow-তে signed APK/AAB তৈরির ধাপ আছে। প্রয়োজনীয় signing secrets না থাকলে workflow Debug APK তৈরি করতে পারে, কিন্তু signed production artifact তৈরি হবে না। Keystore owner-এর নিয়ন্ত্রণে ও নিরাপদ offline backup-এ রাখতে হবে।

## গুরুত্বপূর্ণ নিরাপত্তা সীমা
- Supabase Production migration বা Edge Function deployment আলাদা অনুমোদন ছাড়া করা যাবে না।
- Production database-এর destructive change করা যাবে না।
- AutoCare BD project, repository বা database স্পর্শ করা যাবে না।
- Debug build-কে production-ready বলে প্রচার করা যাবে না।

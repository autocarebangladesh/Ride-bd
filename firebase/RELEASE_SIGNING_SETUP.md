# Ride BD Android Release Signing Setup

এই সেটআপ একবার করলেই পরবর্তী Release AAB একই signing key দিয়ে তৈরি হবে। Keystore হারালে ভবিষ্যতে Play Store-এ একই অ্যাপ আপডেট করা কঠিন বা অসম্ভব হতে পারে—তাই নিরাপদ ব্যাকআপ রাখুন।

## 1. নিজের কম্পিউটারে Keystore তৈরি করুন

Java JDK-এর `keytool` ব্যবহার করে:

```bash
keytool -genkeypair -v -keystore ride-bd-release.jks -alias ridebd -keyalg RSA -keysize 2048 -validity 10000
```

- Keystore password ও key password আলাদা হলে দুটোই সংরক্ষণ করুন।
- Alias হিসেবে `ridebd` ব্যবহার করতে পারেন।
- Keystore ফাইলের অন্তত দুটি নিরাপদ অফলাইন ব্যাকআপ রাখুন।
- Keystore কখনো GitHub repository-তে commit করবেন না।

## 2. Keystore Base64 তৈরি করুন

Linux/macOS:
```bash
base64 -w 0 ride-bd-release.jks
```

macOS-এ `base64 ride-bd-release.jks | tr -d '\n'` ব্যবহার করা যায়।

Windows PowerShell:
```powershell
[Convert]::ToBase64String([IO.File]::ReadAllBytes("ride-bd-release.jks"))
```

## 3. GitHub Secrets যোগ করুন

Repository: `autocarebangladesh/Ride-bd`

GitHub → Settings → Secrets and variables → Actions → New repository secret

এই নামগুলো ঠিক একইভাবে যোগ করুন:

- `ANDROID_KEYSTORE_BASE64` — Base64 output
- `ANDROID_KEYSTORE_PASSWORD` — Keystore password
- `ANDROID_KEY_ALIAS` — `ridebd`
- `ANDROID_KEY_PASSWORD` — Key password
- `SUPABASE_ANON_KEY` — Ride BD-এর existing public anon key

কোনো password বা Base64 key ChatGPT chat-এ পাঠাবেন না।

## 4. Signed AAB তৈরি করুন

GitHub → Actions → **Build Ride BD Android APK** → Run workflow (অথবা main branch-এ নতুন commit হলে স্বয়ংক্রিয়ভাবে)

- Customer AAB তৈরি হবে।
- Driver AAB তৈরি হবে শুধু `firebase/google-services-driver.json` repository-তে থাকলে।
- Signed APK ও AAB artifact একই workflow run-এ ৩০ দিন সংরক্ষিত থাকবে। Keystore secrets না থাকলে শুধু Debug APK build হবে।

## 5. Driver Firebase config

Firebase Console-এ Android app package `com.ridebd.driver` তৈরি করুন। Google Services JSON ডাউনলোড করে repository-তে `firebase/google-services-driver.json` নামে যোগ করুন। Customer app-এর package `com.ridebd.ride_bd`; দুই app-এর Firebase config আলাদা রাখতে হবে।

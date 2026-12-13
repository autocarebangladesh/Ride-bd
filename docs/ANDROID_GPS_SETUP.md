# Android GPS Permission Setup

Flutter-generated Android project must include these permissions in
`android/app/src/main/AndroidManifest.xml`, above the `<application>` tag:

```xml
<uses-permission android:name="android.permission.INTERNET" />
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
```

Current app requests foreground location only when the customer taps Pickup GPS.
Background location is NOT implemented.

# Build APK using GitHub Actions

1. Open GitHub Repository Settings → Secrets and variables → Actions.
2. Add repository secrets `SUPABASE_URL` and `SUPABASE_ANON_KEY`.
3. Use only the Ride BD project URL and public anon/publishable key.
4. Never add service_role/secret key, database password, or SMS provider secret.
5. Open Actions → Build Ride BD Android APK → Run workflow.
6. When successful, download `ride-bd-debug-apk` from the workflow artifact.

The artifact is a debug APK for testing, not a signed Play Store release.

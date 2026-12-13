# Ride BD Driver Android Firebase Setup

The current Firebase Android registration is for the Customer package only:

- Firebase project: `ride-bd-6e7e8`
- Customer Android package: `com.ridebd.ride_bd`

To publish Customer and Driver apps as two independently installable Android apps, register a second Android app in the same Firebase project.

## Driver registration

1. Open Firebase Console: https://console.firebase.google.com/project/ride-bd-6e7e8/settings/general
2. In **Your apps**, choose **Add app** and select **Android**.
3. Enter Android package name exactly: `com.ridebd.driver`.
4. App nickname: `Ride BD সম্মানিত ড্রাইভার`.
5. Register the app and download its `google-services.json`.
6. Keep the existing Customer file unchanged at `firebase/google-services.json`.
7. Add the new file to this repository as `firebase/google-services-driver.json`.

After the Driver Firebase file is added, the Android workflow can assign:
- Customer package: `com.ridebd.ride_bd`
- Driver package: `com.ridebd.driver`

Do not rename or replace the existing Customer Firebase file. The Driver JSON is a public client configuration file, but never upload Firebase service-account private keys or Supabase service-role keys to the repository.

# BATTLE MANIA - Flutter app (user side)

## 1. Create the Android project (once)
Install Flutter (3.24 or newer) and Android Studio, then:

    flutter create --org com.battlemania --project-name battle_mania battle_mania_app
    cd battle_mania_app

Delete the generated `lib/` folder and `pubspec.yaml`, then copy this package's `lib/`, `pubspec.yaml`
and `analysis_options.yaml` into the project folder.

## 2. Edit your backend address
Open `lib/core/constants.dart` and set:

    const String kBackendBase = 'https://yourdomain.com/backend/';   // keep the trailing slash, use https

## 3. Android settings
a) `android/app/src/main/AndroidManifest.xml` - add INTERNET permission just above `<application`:

    <uses-permission android:name="android.permission.INTERNET"/>

   and change `android:label="battle_mania"` to `android:label="Battle Mania"`.

b) `android/app/build.gradle` (or build.gradle.kts): set `minSdk = 23` (flutter_secure_storage needs 23+).

## 4. Run
    flutter pub get
    flutter run                       # on a phone / emulator
    flutter build apk --release       # APK: build/app/outputs/flutter-apk/app-release.apk

## Notes
- The app talks only to your PHP backend (api/...). Nothing is hard-coded: tournaments, wallet, banners,
  categories, leaderboard and notifications all come from the server.
- Logo, splash image, app name and support contacts come from Admin > Settings.
- Language (English / Hindi) is chosen on first launch and saved on the phone.
- Push notifications (Firebase) are NOT in this package yet. Notifications still appear inside the app
  (bell icon). The backend endpoint to register a device token already exists.
- For a Play Store release, set your own app icon and signing key (flutter docs: "Build and release an Android app").

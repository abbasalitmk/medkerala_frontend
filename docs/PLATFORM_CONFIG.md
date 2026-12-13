# Platform Configuration Snippets (MOB-0.9 & Firebase Mobile Setup)

Apply these snippets on the **build machine** after running:
```bash
flutter create --org com.medkerala --project-name medkerala --platforms android,ios .
```

> **Security Rule — NEVER commit Firebase JSON files to Git.**
> Both mobile and Hostinger backend load Firebase configuration from environment variables.
> `firebase.json`, `.firebaserc`, `google-services.json`, `GoogleService-Info.plist`, `lib/firebase_options*.dart`, and `*-firebase-adminsdk-*.json` are all git-ignored.

---

## 0. Firebase Env-Based Build (Mobile — No JSON in Git)

1. Copy `env/example.json` → `env/prod.json` (git-ignored) and fill in the `FIREBASE_*` values for Firebase project **`medkerala-d7b4d`**:
   - `FIREBASE_PROJECT_ID`
   - `FIREBASE_MESSAGING_SENDER_ID`
   - `FIREBASE_STORAGE_BUCKET`
   - `FIREBASE_ANDROID_API_KEY`, `FIREBASE_ANDROID_APP_ID`
   - `FIREBASE_IOS_API_KEY`, `FIREBASE_IOS_APP_ID`, `FIREBASE_IOS_BUNDLE_ID`
   - `FIREBASE_GOOGLE_SERVER_CLIENT_ID` (Web OAuth 2.0 Client ID for Android Google Sign-In)
   - `FIREBASE_IOS_CLIENT_ID` (iOS OAuth 2.0 Client ID for iOS Google Sign-In)
2. Build / run with:
   ```bash
   flutter run -t lib/main_prod.dart --dart-define-from-file=env/prod.json
   ```
   `lib/core/config/firebase_env_options.dart` initializes `Firebase.initializeApp(options: ...)` directly from those defines on Android & iOS without requiring `google-services.json` or `GoogleService-Info.plist` in Git.
3. For Android release builds that also use the `google-services` Gradle plugin (for native FCM background notification icons), inject `google-services.json` only in your CI/CD secret store (never commit it).

### App Launcher Icon (Official Med Kerala Stitch Logo)
The high-resolution official app icon is committed at:
- `assets/icons/app_icon.png` (1024×1024 PNG)
- `assets/images/medkerala_logo.png` (512×512 PNG for Splash, AppBar, Login, Profile, About)

On the build machine, generate Android adaptive launcher icons (`mipmap-*`) and iOS `AppIcon.appiconset` from `assets/icons/app_icon.png` using `flutter_launcher_icons` or Android Studio / Xcode Asset Catalog.

---

## 1. Android

### 1.1 `android/app/src/main/AndroidManifest.xml`
Add permissions above `<application>`:
```xml
<uses-permission android:name="android.permission.INTERNET" />
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
<uses-permission android:name="android.permission.ACCESS_BACKGROUND_LOCATION" />
<uses-permission android:name="android.permission.FOREGROUND_SERVICE" />
<uses-permission android:name="android.permission.FOREGROUND_SERVICE_LOCATION" />
<uses-permission android:name="android.permission.POST_NOTIFICATIONS" />
<uses-permission android:name="android.permission.VIBRATE" />
<uses-permission android:name="android.permission.WAKE_LOCK" />
<uses-permission android:name="android.permission.USE_FULL_SCREEN_INTENT" />

<queries>
    <intent>
        <action android:name="android.intent.action.DIAL" />
        <data android:scheme="tel" />
    </intent>
    <intent>
        <action android:name="android.intent.action.VIEW" />
        <data android:scheme="https" />
    </intent>
    <intent>
        <action android:name="android.intent.action.VIEW" />
        <data android:scheme="geo" />
    </intent>
</queries>
```

Inside `<application ...>`:
```xml
<meta-data
    android:name="com.google.android.geo.API_KEY"
    android:value="${MAPS_API_KEY}" />

<meta-data
    android:name="com.google.firebase.messaging.default_notification_channel_id"
    android:value="medkerala_urgent" />
```

### 1.2 `android/app/build.gradle.kts`
Ensure package ID matches the registered Firebase Android app (`com.medkerala.medkerala`), SDK versions, and `manifestPlaceholders`:
```kotlin
plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.medkerala.medkerala"
    compileSdk = 35

    defaultConfig {
        applicationId = "com.medkerala.medkerala"
        minSdk = 26
        targetSdk = 35
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        manifestPlaceholders["MAPS_API_KEY"] =
            project.findProperty("MAPS_API_KEY") as String? ?: ""
    }
}
```
> Register your debug & release keystore **SHA-1 / SHA-256** fingerprints in Firebase Console → Project Settings → Android App (`com.medkerala.medkerala`) for Google Sign-In on Android.

### 1.3 Raw notification sound
Place the custom alert sound exported in `DES-10` at:
```
android/app/src/main/res/raw/siren.mp3
```

---

## 2. iOS

### 2.1 Minimum deployment target
In `ios/Podfile` and Xcode project settings:
```ruby
platform :ios, '14.0'
```

### 2.2 `ios/Runner/Info.plist`
```xml
<key>NSLocationWhenInUseUsageDescription</key>
<string>Med Kerala uses your location to find nearby hospitals, blood donors, and ambulances.</string>
<key>NSLocationAlwaysAndWhenInUseUsageDescription</key>
<string>Background location is used for ambulance drivers to share live trip tracking.</string>
<key>UIBackgroundModes</key>
<array>
    <string>location</string>
    <string>remote-notification</string>
</array>
<key>LSApplicationQueriesSchemes</key>
<array>
    <string>tel</string>
    <string>comgooglemaps</string>
</array>
<!-- Required for Google Sign-In on iOS (set REVERSED_CLIENT_ID from your env/CI) -->
<key>CFBundleURLTypes</key>
<array>
    <dict>
        <key>CFBundleTypeRole</key>
        <string>Editor</string>
        <key>CFBundleURLSchemes</key>
        <array>
            <string>$(GOOGLE_REVERSED_CLIENT_ID)</string>
        </array>
    </dict>
</array>
```

### 2.3 `ios/Runner/AppDelegate.swift`
```swift
import Flutter
import GoogleMaps
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    if let mapsKey = Bundle.main.object(forInfoDictionaryKey: "GMSApiKey") as? String,
       !mapsKey.isEmpty {
      GMSServices.provideAPIKey(mapsKey)
    }
    GeneratedPluginRegistrant.register(with: self)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
```
Also enable **Push Notifications** and **Background Modes (Location updates, Remote notifications)** under Xcode → Signing & Capabilities.

---

## 3. Production Backend (Hostinger — Env Vars Only)

On Hostinger, set **either** Option A (recommended) **or** Option B in your server `.env` / environment panel — never upload or commit the Firebase service-account JSON to Git:
- **Option A**: `FIREBASE_CREDENTIALS_JSON` = single-line JSON or base64-encoded service account JSON (`base64 -i service-account.json | tr -d '\n'`)
- **Option B**: `FIREBASE_PROJECT_ID=medkerala-d7b4d`, `FIREBASE_CLIENT_EMAIL=...`, `FIREBASE_PRIVATE_KEY="-----BEGIN PRIVATE KEY-----\n...\n-----END PRIVATE KEY-----\n"`

# Platform Configuration Snippets (MOB-0.9)

Apply these snippets on the **build machine** after running:
```bash
flutter create --org com.medkerala --project-name medkerala --platforms android,ios .
```

Place Firebase native config files (git-ignored):
- `android/app/google-services.json`
- `ios/Runner/GoogleService-Info.plist`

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
    android:value="critical_alerts" />
```

### 1.2 `android/app/build.gradle.kts`
Ensure plugins, SDK versions, `manifestPlaceholders`, and product flavors:
```kotlin
plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
    id("com.google.gms.google-services")
}

android {
    namespace = "com.medkerala.medkerala"
    compileSdk = 35

    defaultConfig {
        applicationId = "com.medkerala.app"
        minSdk = 26
        targetSdk = 35
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        manifestPlaceholders["MAPS_API_KEY"] =
            project.findProperty("MAPS_API_KEY") as String? ?: ""
    }

    flavorDimensions += "env"
    productFlavors {
        create("dev") {
            dimension = "env"
            applicationIdSuffix = ".dev"
            resValue("string", "app_name", "Med Kerala Dev")
        }
        create("staging") {
            dimension = "env"
            applicationIdSuffix = ".staging"
            resValue("string", "app_name", "Med Kerala Staging")
        }
        create("prod") {
            dimension = "env"
            resValue("string", "app_name", "Med Kerala")
        }
    }
}
```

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

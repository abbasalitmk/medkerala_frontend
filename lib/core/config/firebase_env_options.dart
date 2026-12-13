import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;

/// Loads Flutter mobile (Android / iOS) Firebase options strictly from
/// `--dart-define` / `--dart-define-from-file=env/<env>.json` so that no
/// Firebase JSON files or API keys are ever committed to Git.
class FirebaseEnvOptions {
  FirebaseEnvOptions._();

  static const String projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
  static const String messagingSenderId =
      String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID');
  static const String storageBucket =
      String.fromEnvironment('FIREBASE_STORAGE_BUCKET');

  static const String androidApiKey =
      String.fromEnvironment('FIREBASE_ANDROID_API_KEY');
  static const String androidAppId =
      String.fromEnvironment('FIREBASE_ANDROID_APP_ID');

  static const String iosApiKey =
      String.fromEnvironment('FIREBASE_IOS_API_KEY');
  static const String iosAppId = String.fromEnvironment('FIREBASE_IOS_APP_ID');
  static const String iosBundleId = String.fromEnvironment(
    'FIREBASE_IOS_BUNDLE_ID',
    defaultValue: 'com.medkerala.medkerala',
  );

  /// OAuth 2.0 Web/Server Client ID used by `google_sign_in` on Android to
  /// mint a Firebase-verifiable ID token.
  static const String googleServerClientId =
      String.fromEnvironment('FIREBASE_GOOGLE_SERVER_CLIENT_ID');

  /// OAuth 2.0 iOS Client ID used by `google_sign_in` on iOS.
  static const String iosClientId =
      String.fromEnvironment('FIREBASE_IOS_CLIENT_ID');

  /// Returns `FirebaseOptions` for the current mobile platform when configured
  /// via environment defines, or `null` to fall back to native config files
  /// (`google-services.json` / `GoogleService-Info.plist`) if present.
  static FirebaseOptions? get currentPlatform {
    if (kIsWeb) {
      return null;
    }
    if (projectId.isEmpty || messagingSenderId.isEmpty) {
      return null;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        if (androidApiKey.isEmpty || androidAppId.isEmpty) return null;
        return FirebaseOptions(
          apiKey: androidApiKey,
          appId: androidAppId,
          messagingSenderId: messagingSenderId,
          projectId: projectId,
          storageBucket: storageBucket.isEmpty ? null : storageBucket,
        );
      case TargetPlatform.iOS:
        if (iosApiKey.isEmpty || iosAppId.isEmpty) return null;
        return FirebaseOptions(
          apiKey: iosApiKey,
          appId: iosAppId,
          messagingSenderId: messagingSenderId,
          projectId: projectId,
          storageBucket: storageBucket.isEmpty ? null : storageBucket,
          iosClientId: iosClientId.isEmpty ? null : iosClientId,
          iosBundleId: iosBundleId,
        );
      default:
        return null;
    }
  }

  static bool get hasEnvConfig => currentPlatform != null;
}

import 'dart:async';
import 'dart:ui';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:medkerala/app.dart';
import 'package:medkerala/core/config/app_config.dart';
import 'package:medkerala/core/config/firebase_env_options.dart';
import 'package:medkerala/core/storage/storage_keys.dart';
import 'package:medkerala/core/utils/app_logger.dart';

final appConfigProvider = Provider<AppConfig>((ref) {
  throw UnimplementedError('appConfigProvider must be overridden in bootstrap');
});

/// Top-level FCM background message handler required by `firebase_messaging`
/// on Android & iOS. Must be a top-level entry point.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      final envOptions = FirebaseEnvOptions.currentPlatform;
      if (envOptions != null) {
        await Firebase.initializeApp(options: envOptions);
      } else {
        await Firebase.initializeApp();
      }
    }
  } catch (_) {
    // Background isolate best-effort init.
  }
}

Future<void> bootstrap(AppConfig config) async {
  WidgetsFlutterBinding.ensureInitialized();

  await Hive.initFlutter();
  await Hive.openBox<String>(StorageBox.settings.boxName);
  await Hive.openBox<String>(StorageBox.cache.boxName);

  var firebaseReady = false;
  if (!kIsWeb) {
    try {
      final envOptions = FirebaseEnvOptions.currentPlatform;
      if (envOptions != null) {
        await Firebase.initializeApp(options: envOptions);
      } else {
        await Firebase.initializeApp();
      }
      firebaseReady = true;
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    } catch (error, stackTrace) {
      AppLogger.w(
        'Firebase initialization skipped (supply FIREBASE_* via --dart-define-from-file or native config)',
        error,
        stackTrace,
      );
    }
  }

  if (firebaseReady) {
    await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(
      !config.isDev,
    );
    FlutterError.onError = (FlutterErrorDetails details) {
      FlutterError.presentError(details);
      unawaited(FirebaseCrashlytics.instance.recordFlutterFatalError(details));
    };
    PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
      unawaited(
        FirebaseCrashlytics.instance.recordError(error, stack, fatal: true),
      );
      return true;
    };
  } else {
    FlutterError.onError = (FlutterErrorDetails details) {
      FlutterError.presentError(details);
      AppLogger.e(
        'Unhandled Flutter error',
        details.exception,
        details.stack,
      );
    };
  }

  runApp(
    ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(config),
      ],
      child: const MedKeralaApp(),
    ),
  );
}

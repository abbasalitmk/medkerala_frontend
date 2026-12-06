import 'dart:async';
import 'dart:ui';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:medkerala/app.dart';
import 'package:medkerala/core/config/app_config.dart';
import 'package:medkerala/core/storage/storage_keys.dart';
import 'package:medkerala/core/utils/app_logger.dart';

final appConfigProvider = Provider<AppConfig>((ref) {
  throw UnimplementedError('appConfigProvider must be overridden in bootstrap');
});

Future<void> bootstrap(AppConfig config) async {
  WidgetsFlutterBinding.ensureInitialized();

  await Hive.initFlutter();
  await Hive.openBox<String>(StorageBox.settings.boxName);
  await Hive.openBox<String>(StorageBox.cache.boxName);

  var firebaseReady = false;
  try {
    await Firebase.initializeApp();
    firebaseReady = true;
  } catch (error, stackTrace) {
    AppLogger.w(
      'Firebase initialization skipped (missing native config files)',
      error,
      stackTrace,
    );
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

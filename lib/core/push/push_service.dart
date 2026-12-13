import 'dart:async';
import 'dart:io' show Platform;

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medkerala/core/firebase/firebase_auth_service.dart';
import 'package:medkerala/core/firebase/firestore_service.dart';
import 'package:medkerala/core/network/api_client.dart';
import 'package:medkerala/core/network/endpoints.dart';
import 'package:medkerala/core/push/deep_link_handler.dart';
import 'package:medkerala/core/utils/app_logger.dart';
import 'package:medkerala/core/utils/device_id_service.dart';

class PushService {
  PushService({
    required ApiClient apiClient,
    required DeviceIdService deviceIdService,
    required FirebaseAuthService firebaseAuthService,
    required FirestoreService firestoreService,
  })  : _apiClient = apiClient,
        _deviceIdService = deviceIdService,
        _firebaseAuth = firebaseAuthService,
        _firestore = firestoreService;

  final ApiClient _apiClient;
  final DeviceIdService _deviceIdService;
  final FirebaseAuthService _firebaseAuth;
  final FirestoreService _firestore;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  final StreamController<RemoteMessage> _foregroundController =
      StreamController<RemoteMessage>.broadcast();
  bool _initialized = false;

  /// Broadcast stream of foreground FCM messages for live UI updates.
  Stream<RemoteMessage> get onForegroundMessage => _foregroundController.stream;

  bool get _firebaseAvailable => !kIsWeb && Firebase.apps.isNotEmpty;

  Future<String?> getFcmToken() async {
    if (!_firebaseAvailable) return null;
    try {
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        criticalAlert: true,
      );
      return await messaging.getToken();
    } catch (err) {
      AppLogger.w('Unable to read FCM token', err);
      return null;
    }
  }

  Future<void> initialize({
    required void Function(String route) onNavigate,
  }) async {
    if (_initialized || !_firebaseAvailable) {
      return;
    }
    try {
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinInit = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );
      await _localNotifications.initialize(
        const InitializationSettings(
          android: androidInit,
          iOS: darwinInit,
        ),
        onDidReceiveNotificationResponse: (response) {
          final payload = response.payload;
          if (payload != null && payload.isNotEmpty) {
            onNavigate(payload);
          }
        },
      );

      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        criticalAlert: true,
      );
      await messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      // Subscribe to statewide Med Kerala broadcast topics.
      unawaited(messaging.subscribeToTopic('medkerala_all').catchError((_) {}));
      unawaited(
        messaging.subscribeToTopic('medkerala_alerts').catchError((_) {}),
      );

      final token = await messaging.getToken();
      if (token != null && token.isNotEmpty) {
        await registerDeviceToken(token);
      }

      messaging.onTokenRefresh.listen((newToken) {
        unawaited(registerDeviceToken(newToken));
      });

      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        if (!_foregroundController.isClosed) {
          _foregroundController.add(message);
        }
        final route = DeepLinkHandler.routeFromPushData(message.data);
        final title = message.notification?.title ??
            message.data['title']?.toString() ??
            'Med Kerala';
        final body = message.notification?.body ??
            message.data['body']?.toString() ??
            '';
        if (body.isNotEmpty) {
          unawaited(
            _showLocalNotification(title: title, body: body, payload: route),
          );
        }
      });

      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        final route = DeepLinkHandler.routeFromPushData(message.data);
        if (route != null) {
          onNavigate(route);
        }
      });

      final initial = await messaging.getInitialMessage();
      if (initial != null) {
        final route = DeepLinkHandler.routeFromPushData(initial.data);
        if (route != null) {
          onNavigate(route);
        }
      }
      _initialized = true;
    } catch (err) {
      AppLogger.w('PushService initialization skipped', err);
    }
  }

  /// Registers the FCM token with BOTH the Med Kerala Django backend AND
  /// Cloud Firestore (`users/{uid}.fcmTokens` + `devices/{deviceId}`).
  Future<void> registerDeviceToken(String token) async {
    if (token.trim().isEmpty) return;
    final identity = await _deviceIdService.getIdentity();
    final platform = (!kIsWeb && Platform.isIOS) ? 'ios' : 'android';

    // 1. Persist to Django backend API.
    try {
      await _apiClient.post<Map<String, dynamic>>(
        Endpoints.meDevices,
        data: <String, dynamic>{
          'fcm_token': token,
          'device_id': identity.deviceId,
          'device_model': identity.deviceModel,
          'platform': platform,
        },
      );
    } catch (err) {
      AppLogger.w('Failed to register FCM token on backend', err);
    }

    // 2. Persist to Cloud Firestore for the current Firebase UID (guest or real).
    if (_firebaseAuth.isReady && _firestore.isReady) {
      try {
        final fbUser =
            _firebaseAuth.currentUser ?? await _firebaseAuth.ensureAnonymousGuest();
        if (fbUser != null) {
          await _firestore.saveFcmToken(
            uid: fbUser.uid,
            deviceId: identity.deviceId,
            fcmToken: token,
            platform: platform,
            deviceModel: identity.deviceModel,
          );
        }
      } catch (err) {
        AppLogger.w('Failed to register FCM token in Firestore', err);
      }
    }
  }

  Future<void> _showLocalNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'medkerala_urgent',
        'Med Kerala Urgent Alerts',
        importance: Importance.max,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );
    await _localNotifications.show(
      DateTime.now().millisecondsSinceEpoch.remainder(100000),
      title,
      body,
      details,
      payload: payload,
    );
  }
}

final pushServiceProvider = Provider<PushService>((ref) {
  return PushService(
    apiClient: ref.watch(apiClientProvider),
    deviceIdService: ref.watch(deviceIdServiceProvider),
    firebaseAuthService: ref.watch(firebaseAuthServiceProvider),
    firestoreService: ref.watch(firestoreServiceProvider),
  );
});

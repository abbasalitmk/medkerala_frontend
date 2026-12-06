import 'dart:io' show Platform;

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medkerala/core/network/api_client.dart';
import 'package:medkerala/core/network/endpoints.dart';
import 'package:medkerala/core/push/deep_link_handler.dart';
import 'package:medkerala/core/utils/app_logger.dart';

class PushService {
  PushService({required ApiClient apiClient}) : _apiClient = apiClient;

  final ApiClient _apiClient;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> initialize({
    required void Function(String route) onNavigate,
  }) async {
    if (_initialized || kIsWeb) {
      return;
    }
    try {
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinInit = DarwinInitializationSettings();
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
      await messaging.requestPermission();

      final token = await messaging.getToken();
      if (token != null && token.isNotEmpty) {
        await registerDeviceToken(token);
      }

      messaging.onTokenRefresh.listen(registerDeviceToken);

      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        final route = DeepLinkHandler.routeFromPushData(message.data);
        final title = message.notification?.title ?? 'Med Kerala';
        final body = message.notification?.body ?? '';
        if (body.isNotEmpty) {
          _showLocalNotification(title: title, body: body, payload: route);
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

  Future<void> registerDeviceToken(String token) async {
    try {
      final platform = Platform.isIOS ? 'ios' : 'android';
      await _apiClient.post<Map<String, dynamic>>(
        Endpoints.meDevices,
        data: <String, dynamic>{
          'fcm_token': token,
          'platform': platform,
        },
      );
    } catch (err) {
      AppLogger.w('Failed to register FCM token', err);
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
      iOS: DarwinNotificationDetails(),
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
  return PushService(apiClient: ref.watch(apiClientProvider));
});

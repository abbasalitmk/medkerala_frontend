import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medkerala/core/network/api_client.dart';
import 'package:medkerala/core/network/endpoints.dart';

class AppNotificationModel {
  const AppNotificationModel({
    required this.id,
    required this.title,
    required this.body,
    required this.notificationType,
    required this.isRead,
    required this.data,
    this.priority = 'normal',
    this.createdAt,
  });

  final String id;
  final String title;
  final String body;
  final String notificationType;
  final String priority;
  final bool isRead;
  final Map<String, dynamic> data;
  final DateTime? createdAt;

  factory AppNotificationModel.fromJson(Map<String, dynamic> json) {
    final rawData = json['data'];
    return AppNotificationModel(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      body: (json['body'] ?? '').toString(),
      notificationType:
          (json['type'] ?? json['notification_type'] ?? 'system').toString(),
      priority: (json['priority'] ?? 'normal').toString(),
      isRead: json['is_read'] == true,
      data: rawData is Map<String, dynamic> ? rawData : const {},
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }
}

class NotificationRepository {
  NotificationRepository({required ApiClient apiClient}) : _api = apiClient;

  final ApiClient _api;

  Future<List<AppNotificationModel>> fetchNotifications() async {
    final response = await _api.get<dynamic>(Endpoints.notifications);
    final data = response.data;
    final list = data is Map<String, dynamic>
        ? (data['results'] as List<dynamic>? ?? const [])
        : (data as List<dynamic>? ?? const []);
    return list
        .whereType<Map<String, dynamic>>()
        .map(AppNotificationModel.fromJson)
        .toList();
  }

  Future<int> fetchUnreadCount() async {
    final response = await _api.get<Map<String, dynamic>>(
      Endpoints.notificationsUnreadCount,
    );
    final raw = response.data;
    return ((raw?['count'] ?? raw?['unread_count']) as num?)?.toInt() ?? 0;
  }

  Future<void> markRead(String id) async {
    await _api.post<void>(Endpoints.notificationRead(id));
  }

  Future<void> markAllRead() async {
    await _api.post<void>(Endpoints.notificationsReadAll);
  }
}

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  return NotificationRepository(apiClient: ref.watch(apiClientProvider));
});

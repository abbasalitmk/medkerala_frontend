import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:medkerala/core/firebase/firebase_auth_service.dart';
import 'package:medkerala/core/firebase/firestore_service.dart';
import 'package:medkerala/core/push/deep_link_handler.dart';
import 'package:medkerala/core/push/push_service.dart';
import 'package:medkerala/core/theme/app_colors.dart';
import 'package:medkerala/core/theme/app_spacing.dart';
import 'package:medkerala/core/widgets/widgets.dart';
import 'package:medkerala/features/notifications/data/notification_repository.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  List<AppNotificationModel> _backendItems = const [];
  bool _loading = true;
  String? _error;
  StreamSubscription<dynamic>? _fcmSub;

  @override
  void initState() {
    super.initState();
    _load();
    _fcmSub = ref.read(pushServiceProvider).onForegroundMessage.listen((_) {
      if (mounted) unawaited(_load());
    });
  }

  @override
  void dispose() {
    unawaited(_fcmSub?.cancel());
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list =
          await ref.read(notificationRepositoryProvider).fetchNotifications();
      if (mounted) setState(() => _backendItems = list);
    } catch (err) {
      if (mounted) setState(() => _error = err.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<_UnifiedNotification> _mergeNotifications(
    List<FirestoreNotificationItem> firestoreItems,
  ) {
    final map = <String, _UnifiedNotification>{};
    for (final item in _backendItems) {
      map[item.id] = _UnifiedNotification(
        id: item.id,
        title: item.title,
        body: item.body,
        notificationType: item.notificationType,
        priority: item.priority,
        isRead: item.isRead,
        data: item.data,
        createdAt: item.createdAt,
        fromFirestore: false,
      );
    }
    for (final item in firestoreItems) {
      map[item.id] = _UnifiedNotification(
        id: item.id,
        title: item.title,
        body: item.body,
        notificationType: item.type,
        priority: item.priority,
        isRead: item.isRead,
        data: item.data,
        createdAt: item.createdAt,
        fromFirestore: true,
      );
    }
    final merged = map.values.toList(growable: false);
    merged.sort((a, b) {
      final at = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bt = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bt.compareTo(at);
    });
    return merged;
  }

  IconData _iconFor(String type) {
    switch (type) {
      case 'blood_request_match':
      case 'blood_request_response':
      case 'blood_request_closed':
        return Icons.bloodtype_rounded;
      case 'trip_offer':
      case 'trip_status':
        return Icons.airport_shuttle_rounded;
      case 'emergency_status':
      case 'emergency_hospital_response':
      case 'emergency_contact_alert':
        return Icons.emergency_rounded;
      case 'broadcast':
        return Icons.campaign_rounded;
      default:
        return Icons.notifications_active_outlined;
    }
  }

  Color _colorFor(_UnifiedNotification item) {
    if (item.priority == 'critical') return AppColors.primary;
    if (item.priority == 'high') return AppColors.warning;
    if (!item.isRead) return AppColors.secondary;
    return AppColors.textSecondary;
  }

  String _relativeTime(DateTime? dt) {
    if (dt == null) return '';
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  @override
  Widget build(BuildContext context) {
    final firestoreAsync = ref.watch(firestoreNotificationsProvider);
    final firestoreItems = firestoreAsync.valueOrNull ?? const [];
    final items = _mergeNotifications(firestoreItems);
    final fbUid = ref.watch(firebaseAuthServiceProvider).currentUid;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          if (items.any((e) => !e.isRead))
            TextButton(
              onPressed: () async {
                if (fbUid != null) {
                  await ref
                      .read(firestoreServiceProvider)
                      .markAllNotificationsRead(fbUid);
                }
                try {
                  await ref.read(notificationRepositoryProvider).markAllRead();
                } catch (_) {}
                await _load();
              },
              child: const Text('Mark all read'),
            ),
        ],
      ),
      body: _loading && items.isEmpty
          ? const StateView.loading()
          : _error != null && items.isEmpty
              ? StateView.error(message: _error, onRetry: _load)
              : items.isEmpty
                  ? StateView.empty(
                      title: 'All caught up',
                      message:
                          'Blood alerts, ambulance updates, and emergency broadcasts will appear here in real time.',
                      onRetry: _load,
                    )
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.screenPadding,
                          AppSpacing.screenPadding,
                          AppSpacing.screenPadding,
                          AppSpacing.xl,
                        ),
                        itemCount: items.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: AppSpacing.xs),
                        itemBuilder: (context, index) {
                          final item = items[index];
                          final accent = _colorFor(item);
                          return Card(
                            color: item.isRead
                                ? null
                                : AppColors.primaryContainer
                                    .withValues(alpha: 0.25),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: accent.withValues(alpha: 0.14),
                                child: Icon(
                                  _iconFor(item.notificationType),
                                  color: accent,
                                  size: 20,
                                ),
                              ),
                              title: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      item.title,
                                      style: TextStyle(
                                        fontWeight: item.isRead
                                            ? FontWeight.w500
                                            : FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  if (item.priority == 'critical' ||
                                      item.priority == 'high')
                                    StatusBadge(
                                      label: item.priority.toUpperCase(),
                                      color: accent,
                                    ),
                                ],
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(item.body),
                                  if (item.createdAt != null) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      _relativeTime(item.createdAt),
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            color: AppColors.textSecondary,
                                          ),
                                    ),
                                  ],
                                ],
                              ),
                              onTap: () async {
                                if (!item.isRead) {
                                  if (item.fromFirestore && fbUid != null) {
                                    await ref
                                        .read(firestoreServiceProvider)
                                        .markNotificationRead(fbUid, item.id);
                                  } else {
                                    try {
                                      await ref
                                          .read(notificationRepositoryProvider)
                                          .markRead(item.id);
                                    } catch (_) {}
                                    await _load();
                                  }
                                }
                                final payload = <String, dynamic>{
                                  'type': item.notificationType,
                                  ...item.data,
                                };
                                final route =
                                    DeepLinkHandler.routeFromPushData(payload);
                                if (context.mounted &&
                                    route != null &&
                                    route != '/notifications') {
                                  context.push(route);
                                }
                              },
                            ),
                          );
                        },
                      ),
                    ),
    );
  }
}

class _UnifiedNotification {
  const _UnifiedNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.notificationType,
    required this.priority,
    required this.isRead,
    required this.data,
    required this.fromFirestore,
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
  final bool fromFirestore;
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:medkerala/core/push/deep_link_handler.dart';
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
  List<AppNotificationModel> _items = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list =
          await ref.read(notificationRepositoryProvider).fetchNotifications();
      if (mounted) setState(() => _items = list);
    } catch (err) {
      if (mounted) setState(() => _error = err.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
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

  Color _colorFor(AppNotificationModel item) {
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          if (_items.any((e) => !e.isRead))
            TextButton(
              onPressed: () async {
                await ref.read(notificationRepositoryProvider).markAllRead();
                await _load();
              },
              child: const Text('Mark all read'),
            ),
        ],
      ),
      body: _loading
          ? const StateView.loading()
          : _error != null
              ? StateView.error(message: _error, onRetry: _load)
              : _items.isEmpty
                  ? StateView.empty(
                      title: 'All caught up',
                      message:
                          'Blood alerts, ambulance updates, and emergency broadcasts will appear here.',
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
                        itemCount: _items.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: AppSpacing.xs),
                        itemBuilder: (context, index) {
                          final item = _items[index];
                          final accent = _colorFor(item);
                          return Card(
                            color: item.isRead
                                ? null
                                : AppColors.primaryContainer
                                    .withValues(alpha: 0.2),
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
                                  await ref
                                      .read(notificationRepositoryProvider)
                                      .markRead(item.id);
                                  await _load();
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

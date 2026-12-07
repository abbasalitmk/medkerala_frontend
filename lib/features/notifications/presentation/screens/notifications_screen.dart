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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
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
                  ? StateView.empty(onRetry: _load)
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
                          return Card(
                            color: item.isRead
                                ? null
                                : AppColors.primaryContainer
                                    .withValues(alpha: 0.2),
                            child: ListTile(
                              leading: Icon(
                                item.isRead
                                    ? Icons.notifications_none
                                    : Icons.notifications_active,
                                color: item.isRead
                                    ? AppColors.textSecondary
                                    : AppColors.primary,
                              ),
                              title: Text(
                                item.title,
                                style: TextStyle(
                                  fontWeight: item.isRead
                                      ? FontWeight.w500
                                      : FontWeight.w700,
                                ),
                              ),
                              subtitle: Text(item.body),
                              onTap: () async {
                                if (!item.isRead) {
                                  await ref
                                      .read(notificationRepositoryProvider)
                                      .markRead(item.id);
                                }
                                final route = DeepLinkHandler.routeFromPushData(
                                  item.data,
                                );
                                if (context.mounted && route != null) {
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

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../services/notifications_service.dart';
import '../../common/app_theme.dart';
import '../../components/bitsave_components.dart';

/// SCR-014 Notifications Centre: date-grouped list, unread indicators, empty state.
class NotificationsView extends StatelessWidget {
  const NotificationsView({super.key});

  @override
  Widget build(BuildContext context) {
    final service = NotificationsService.instance;

    return ValueListenableBuilder<List<AppNotificationItem>>(
      valueListenable: service.notifications,
      builder: (context, items, _) {
        final hasUnread = items.any((n) => !n.isRead);
        final grouped = _groupByDate(items);

        final bs = context.bsTheme;
        final accent = bs.isDark ? AppColors.primaryLight : AppColors.primary;
        return Scaffold(
          backgroundColor: bs.background,
          appBar: BitSaveAppBar(
            title: 'Notifications',
            actions: [
              if (hasUnread)
                TextButton(
                  onPressed: service.markAllRead,
                  child: Text(
                    'Mark all read',
                    style: AppTextStyles.caption(color: accent)
                        .copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
            ],
          ),
          body: items.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(AppSpacing.lg),
                    child: BitSaveStatePlaceholder(
                      icon: Icons.notifications_none_rounded,
                      iconColor: AppColors.primaryLight,
                      title: 'No notifications yet',
                      subtitle:
                          'Updates on your Bitcoin deposits, goal milestones, and account security will appear here.',
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(AppSpacing.base),
                  itemCount: grouped.length,
                  itemBuilder: (context, index) {
                    final section = grouped[index];
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(
                            top: AppSpacing.sm,
                            bottom: AppSpacing.sm,
                            left: 4,
                          ),
                          child: Text(
                            section.label,
                            style: AppTextStyles.caption(
                              color: bs.textSecondary,
                            ).copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        ...section.items.map(
                          (item) => Padding(
                            padding:
                                const EdgeInsets.only(bottom: AppSpacing.sm),
                            child: _NotificationTile(
                              item: item,
                              onTap: () => service.markAsRead(item.id),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                      ],
                    );
                  },
                ),
        );
      },
    );
  }

  List<_NotificationSection> _groupByDate(List<AppNotificationItem> items) {
    final sorted = [...items]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));

    final todayItems = <AppNotificationItem>[];
    final yesterdayItems = <AppNotificationItem>[];
    final earlierItems = <AppNotificationItem>[];

    for (final item in sorted) {
      final d = DateTime(
        item.createdAt.year,
        item.createdAt.month,
        item.createdAt.day,
      );
      if (d == today) {
        todayItems.add(item);
      } else if (d == yesterday) {
        yesterdayItems.add(item);
      } else {
        earlierItems.add(item);
      }
    }

    return [
      if (todayItems.isNotEmpty)
        _NotificationSection(label: 'Today', items: todayItems),
      if (yesterdayItems.isNotEmpty)
        _NotificationSection(label: 'Yesterday', items: yesterdayItems),
      if (earlierItems.isNotEmpty)
        _NotificationSection(label: 'Earlier', items: earlierItems),
    ];
  }
}

class _NotificationSection {
  final String label;
  final List<AppNotificationItem> items;

  const _NotificationSection({required this.label, required this.items});
}

class _NotificationTile extends StatelessWidget {
  final AppNotificationItem item;
  final VoidCallback onTap;

  const _NotificationTile({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    final color = _categoryColor(item.category);
    final icon = _categoryIcon(item.category);
    final accent = bs.isDark ? AppColors.primaryLight : AppColors.primary;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: item.isRead
              ? bs.surface
              : accent.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: item.isRead
                ? bs.border
                : accent.withValues(alpha: 0.35),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.title,
                          style: AppTextStyles.body(
                            color: bs.textPrimary,
                          ).copyWith(
                            fontWeight:
                                item.isRead ? FontWeight.w500 : FontWeight.w700,
                          ),
                        ),
                      ),
                      if (!item.isRead)
                        Container(
                          width: 8,
                          height: 8,
                          margin: const EdgeInsets.only(left: 8),
                          decoration: BoxDecoration(
                            color: accent,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.message,
                    style: AppTextStyles.caption(
                      color: bs.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    DateFormat('HH:mm • MMM d').format(item.createdAt),
                    style: AppTextStyles.caption(
                      color: bs.textMuted,
                    ).copyWith(fontSize: 11),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _categoryColor(NotificationCategory category) {
    switch (category) {
      case NotificationCategory.deposit:
        return AppColors.success;
      case NotificationCategory.goal:
        return AppColors.primaryLight;
      case NotificationCategory.security:
        return AppColors.warning;
      case NotificationCategory.system:
        return AppColors.info;
    }
  }

  IconData _categoryIcon(NotificationCategory category) {
    switch (category) {
      case NotificationCategory.deposit:
        return Icons.arrow_downward_rounded;
      case NotificationCategory.goal:
        return Icons.flag_rounded;
      case NotificationCategory.security:
        return Icons.shield_outlined;
      case NotificationCategory.system:
        return Icons.notifications_active_outlined;
    }
  }
}

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../services/notifications_service.dart';
import '../../common/app_theme.dart';
import '../../components/bitsave_components.dart';

/// SCR-014 Notifications Centre: date-grouped list, unread indicators, empty state.
class NotificationsView extends StatefulWidget {
  const NotificationsView({super.key});

  @override
  State<NotificationsView> createState() => _NotificationsViewState();
}

class _NotificationsViewState extends State<NotificationsView> {
  final NotificationsService service = NotificationsService.instance;

  @override
  void initState() {
    super.initState();
    service.load();
  }

  @override
  Widget build(BuildContext context) {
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
                  style: TextButton.styleFrom(
                    foregroundColor: accent,
                    minimumSize: const Size(64, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    textStyle: AppTextStyles.caption(color: accent)
                        .copyWith(fontWeight: FontWeight.w600),
                  ),
                  child: const Text('Mark all read'),
                ),
            ],
          ),
          // Cap width so the layout stays balanced on large screens.
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: items.isEmpty
                  ? Center(
                      child: Padding(
                        padding: EdgeInsets.all(AppSpacing.lg),
                        child: BitSaveStatePlaceholder(
                          icon: Icons.notifications_none_rounded,
                          iconColor: bs.textMuted,
                          title: 'No notifications yet',
                          subtitle:
                              'Deposits, goal milestones and security updates will appear here.',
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
                                ).copyWith(
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.4),
                              ),
                            ),
                            ...section.items.map(
                              (item) => _NotificationTile(
                                item: item,
                                onTap: () => service.markAsRead(item.id),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                          ],
                        );
                      },
                    ),
            ),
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
    final accent = bs.isDark ? AppColors.primaryLight : AppColors.primary;

    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: bs.border.withValues(alpha: 0.6)),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child:
                  Icon(_categoryIcon(item.category), color: accent, size: 19),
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
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.body(
                            color:
                                item.isRead ? bs.textSecondary : bs.textPrimary,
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
                    style: AppTextStyles.caption(color: bs.textSecondary),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    DateFormat('HH:mm • MMM d').format(item.createdAt),
                    style: AppTextStyles.caption(color: bs.textMuted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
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

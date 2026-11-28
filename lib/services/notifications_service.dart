import 'package:flutter/foundation.dart';

enum NotificationCategory { deposit, goal, security, system }

class AppNotificationItem {
  final String id;
  final String title;
  final String message;
  final NotificationCategory category;
  final DateTime createdAt;
  final bool isRead;

  const AppNotificationItem({
    required this.id,
    required this.title,
    required this.message,
    required this.category,
    required this.createdAt,
    this.isRead = false,
  });

  AppNotificationItem copyWith({bool? isRead}) {
    return AppNotificationItem(
      id: id,
      title: title,
      message: message,
      category: category,
      createdAt: createdAt,
      isRead: isRead ?? this.isRead,
    );
  }
}

/// Manages in-app notifications for SCR-014 Notifications Centre.
class NotificationsService {
  NotificationsService._();

  static final NotificationsService instance = NotificationsService._();

  final ValueNotifier<List<AppNotificationItem>> notifications =
      ValueNotifier<List<AppNotificationItem>>([]);

  int get unreadCount =>
      notifications.value.where((item) => !item.isRead).length;

  void addNotification({
    required String title,
    required String message,
    NotificationCategory category = NotificationCategory.system,
    DateTime? createdAt,
  }) {
    final item = AppNotificationItem(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: title,
      message: message,
      category: category,
      createdAt: createdAt ?? DateTime.now(),
      isRead: false,
    );
    notifications.value = [item, ...notifications.value];
  }

  void markAsRead(String id) {
    notifications.value = notifications.value
        .map((item) => item.id == id ? item.copyWith(isRead: true) : item)
        .toList();
  }

  void markAllRead() {
    notifications.value = notifications.value
        .map((item) => item.isRead ? item : item.copyWith(isRead: true))
        .toList();
  }

  void clearAll() {
    notifications.value = [];
  }
}

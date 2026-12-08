import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

import '../app/app.locator.dart';
import '../core/data/models/api_models.dart';
import '../core/utils/local_store_dir.dart';
import '../core/utils/local_stotage.dart';

enum NotificationCategory { deposit, goal, security, system }

class AppNotificationItem {
  final String id;
  final String title;
  final String message;
  final NotificationCategory category;
  final DateTime createdAt;
  final bool isRead;
  final String? transactionId;

  const AppNotificationItem({
    required this.id,
    required this.title,
    required this.message,
    required this.category,
    required this.createdAt,
    this.isRead = false,
    this.transactionId,
  });

  AppNotificationItem copyWith({bool? isRead}) {
    return AppNotificationItem(
      id: id,
      title: title,
      message: message,
      category: category,
      createdAt: createdAt,
      isRead: isRead ?? this.isRead,
      transactionId: transactionId,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'message': message,
        'category': category.name,
        'createdAt': createdAt.toIso8601String(),
        'isRead': isRead,
        if (transactionId != null) 'transactionId': transactionId,
      };

  factory AppNotificationItem.fromJson(Map<String, dynamic> json) {
    final categoryName = json['category']?.toString();
    return AppNotificationItem(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      message: json['message']?.toString() ?? '',
      category: NotificationCategory.values.firstWhere(
        (category) => category.name == categoryName,
        orElse: () => NotificationCategory.system,
      ),
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
      isRead: json['isRead'] == true,
      transactionId: json['transactionId']?.toString(),
    );
  }
}

/// User-controlled notification switches. Persisted on the device so the
/// Preferences screen and the notification generator stay in sync.
class NotificationPreferences {
  final bool transactionUpdates;
  final bool savingsReminders;
  final bool educationUpdates;

  const NotificationPreferences({
    this.transactionUpdates = true,
    this.savingsReminders = true,
    this.educationUpdates = false,
  });

  NotificationPreferences copyWith({
    bool? transactionUpdates,
    bool? savingsReminders,
    bool? educationUpdates,
  }) {
    return NotificationPreferences(
      transactionUpdates: transactionUpdates ?? this.transactionUpdates,
      savingsReminders: savingsReminders ?? this.savingsReminders,
      educationUpdates: educationUpdates ?? this.educationUpdates,
    );
  }

  Map<String, dynamic> toJson() => {
        'transactionUpdates': transactionUpdates,
        'savingsReminders': savingsReminders,
        'educationUpdates': educationUpdates,
      };

  factory NotificationPreferences.fromJson(Map<String, dynamic> json) {
    return NotificationPreferences(
      transactionUpdates: json['transactionUpdates'] != false,
      savingsReminders: json['savingsReminders'] != false,
      educationUpdates: json['educationUpdates'] == true,
    );
  }
}

/// Manages in-app notifications for SCR-014 Notifications Centre.
///
/// Notifications and the transaction event cursor are persisted locally, so the
/// list survives relaunches and each transaction produces at most one entry per
/// status change.
class NotificationsService {
  NotificationsService._();

  static final NotificationsService instance = NotificationsService._();

  static const int _maxNotifications = 100;
  static const int _maxTrackedTransactions = 500;

  final ValueNotifier<List<AppNotificationItem>> notifications =
      ValueNotifier<List<AppNotificationItem>>([]);

  NotificationPreferences _preferences = const NotificationPreferences();
  NotificationPreferences get preferences => _preferences;

  /// Last observed status per transaction id, used to emit update events and
  /// to avoid repeating an event on every poll.
  Map<String, String> _transactionStatuses = {};
  bool _hasSeededTransactions = false;
  bool _loaded = false;
  Future<void>? _loading;
  int _nextId = 0;

  LocalStorage get _storage => locator<LocalStorage>();

  int get unreadCount =>
      notifications.value.where((item) => !item.isRead).length;

  /// Loads persisted notifications, preferences and the transaction cursor.
  /// Safe to call repeatedly and from multiple screens.
  Future<void> load() {
    if (_loaded) return Future.value();
    final pending = _loading;
    if (pending != null) return pending;
    final future = _load();
    _loading = future;
    return future.whenComplete(() => _loading = null);
  }

  Future<void> _load() async {
    try {
      final storage = _storage;

      final rawNotifications =
          await storage.fetch(LocalStorageDir.notifications);
      final decodedNotifications = _decode(rawNotifications);
      if (decodedNotifications is List) {
        final items = <AppNotificationItem>[];
        for (final entry in decodedNotifications) {
          if (entry is Map) {
            final item = AppNotificationItem.fromJson(
              Map<String, dynamic>.from(entry),
            );
            if (item.id.isNotEmpty) items.add(item);
          }
        }
        items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        notifications.value = items.take(_maxNotifications).toList();
      }

      final rawPreferences =
          await storage.fetch(LocalStorageDir.notificationPrefs);
      final decodedPreferences = _decode(rawPreferences);
      if (decodedPreferences is Map) {
        _preferences = NotificationPreferences.fromJson(
          Map<String, dynamic>.from(decodedPreferences),
        );
      }

      final rawStatuses =
          await storage.fetch(LocalStorageDir.notifiedTransactions);
      if (rawStatuses != null) {
        _hasSeededTransactions = true;
        final decodedStatuses = _decode(rawStatuses);
        if (decodedStatuses is Map) {
          _transactionStatuses = decodedStatuses.map(
            (key, value) => MapEntry(key.toString(), value.toString()),
          );
        }
      }
    } catch (e) {
      debugPrint('NotificationsService.load error: $e');
    } finally {
      _loaded = true;
    }
  }

  dynamic _decode(dynamic value) {
    if (value is! String || value.isEmpty) return value;
    try {
      return jsonDecode(value);
    } catch (_) {
      return null;
    }
  }

  Future<void> _persistNotifications() async {
    try {
      await _storage.save(
        LocalStorageDir.notifications,
        jsonEncode(notifications.value.map((item) => item.toJson()).toList()),
      );
    } catch (e) {
      debugPrint('NotificationsService.persist error: $e');
    }
  }

  Future<void> _persistTransactionStatuses() async {
    try {
      await _storage.save(
        LocalStorageDir.notifiedTransactions,
        jsonEncode(_transactionStatuses),
      );
    } catch (e) {
      debugPrint('NotificationsService.persist statuses error: $e');
    }
  }

  bool _allows(NotificationCategory category) {
    switch (category) {
      case NotificationCategory.deposit:
        return _preferences.transactionUpdates;
      case NotificationCategory.goal:
        return _preferences.savingsReminders;
      case NotificationCategory.system:
        return _preferences.educationUpdates;
      case NotificationCategory.security:
        return true;
    }
  }

  void addNotification({
    required String title,
    required String message,
    NotificationCategory category = NotificationCategory.system,
    DateTime? createdAt,
    String? transactionId,
  }) {
    if (!_allows(category)) return;

    final item = AppNotificationItem(
      id: '${DateTime.now().microsecondsSinceEpoch}_${_nextId++}',
      title: title,
      message: message,
      category: category,
      createdAt: createdAt ?? DateTime.now(),
      isRead: false,
      transactionId: transactionId,
    );
    notifications.value =
        [item, ...notifications.value].take(_maxNotifications).toList();
    unawaited(_persistNotifications());
  }

  Future<void> updatePreferences({
    bool? transactionUpdates,
    bool? savingsReminders,
    bool? educationUpdates,
  }) async {
    _preferences = _preferences.copyWith(
      transactionUpdates: transactionUpdates,
      savingsReminders: savingsReminders,
      educationUpdates: educationUpdates,
    );
    try {
      await _storage.save(
        LocalStorageDir.notificationPrefs,
        jsonEncode(_preferences.toJson()),
      );
    } catch (e) {
      debugPrint('NotificationsService.preferences error: $e');
    }
  }

  /// Turns fetched transactions into notifications, ignoring events that were
  /// already seen. The first sync seeds the cursor without notifying so a new
  /// install does not replay the user's entire history.
  Future<void> syncFromTransactions(
    List<BitSaveTransaction> transactions,
  ) async {
    await load();

    if (!_hasSeededTransactions) {
      for (final transaction in transactions) {
        if (transaction.id.isNotEmpty) {
          _transactionStatuses[transaction.id] =
              transaction.status.toUpperCase();
        }
      }
      _hasSeededTransactions = true;
      _trimTrackedTransactions();
      await _persistTransactionStatuses();
      return;
    }

    final ordered = [...transactions]..sort((a, b) =>
        (a.createdAt ?? DateTime(0)).compareTo(b.createdAt ?? DateTime(0)));

    var created = false;
    for (final transaction in ordered) {
      if (transaction.id.isEmpty) continue;
      final status = transaction.status.toUpperCase();
      final previousStatus = _transactionStatuses[transaction.id];
      if (previousStatus == status) continue;

      _transactionStatuses[transaction.id] = status;
      created = _emitTransactionNotification(
            transaction,
            isUpdate: previousStatus != null,
          ) ||
          created;
    }

    _trimTrackedTransactions();
    await _persistTransactionStatuses();
    if (created) await _persistNotifications();
  }

  bool _emitTransactionNotification(
    BitSaveTransaction transaction, {
    required bool isUpdate,
  }) {
    final type = transaction.type.toUpperCase();
    final status = transaction.status.toUpperCase();
    final isFailure = status == 'FAILED' || status == 'CANCELLED';
    final label = _transactionLabel(type);
    final statusWord = _statusWord(status);
    final amount = _formatAmount(transaction);
    final category = type == 'GOAL_ALLOCATION'
        ? NotificationCategory.goal
        : NotificationCategory.deposit;

    if (!_allows(category)) return false;

    final title = isFailure ? '$label failed' : '$label $statusWord';
    final detail = isFailure
        ? 'Your $label could not be completed.'
        : isUpdate
            ? 'Your $label is now $statusWord.'
            : 'Your $label is $statusWord.';

    addNotification(
      title: title,
      message: amount.isEmpty ? detail : '$amount • $detail',
      category: category,
      createdAt:
          isUpdate ? DateTime.now() : transaction.createdAt ?? DateTime.now(),
      transactionId: transaction.id,
    );
    return true;
  }

  String _transactionLabel(String type) {
    switch (type) {
      case 'DEPOSIT':
      case 'NGN_DEPOSIT':
        return 'Naira deposit';
      case 'BUY':
      case 'PURCHASE':
      case 'SAVINGS':
      case 'CONVERSION':
        return 'Bitcoin purchase';
      case 'RECEIVE':
      case 'INCOMING':
        return 'Bitcoin received';
      case 'SEND':
      case 'TRANSFER':
      case 'NOSTR_TRANSFER':
        return 'Bitcoin send';
      case 'SELL':
        return 'Bitcoin sale';
      case 'WITHDRAWAL':
        return 'Naira withdrawal';
      case 'GOAL_ALLOCATION':
        return 'Goal contribution';
      default:
        return 'Transaction';
    }
  }

  String _statusWord(String status) {
    switch (status) {
      case 'COMPLETED':
      case 'SUCCESS':
      case 'SUCCESSFUL':
      case 'CONFIRMED':
        return 'completed';
      case 'PENDING':
      case 'PROCESSING':
        return 'pending';
      case 'FAILED':
        return 'failed';
      case 'CANCELLED':
      case 'CANCELED':
        return 'cancelled';
      default:
        return status.isEmpty ? 'updated' : status.toLowerCase();
    }
  }

  String _formatAmount(BitSaveTransaction transaction) {
    if (transaction.btcAmountSats > 0) {
      return '${NumberFormat('#,##0').format(transaction.btcAmountSats)} sats';
    }
    final ngn = double.tryParse(transaction.fiatAmount) ?? 0;
    if (ngn > 0) {
      return '₦${NumberFormat('#,##0.00').format(ngn)}';
    }
    return '';
  }

  void _trimTrackedTransactions() {
    if (_transactionStatuses.length <= _maxTrackedTransactions) return;
    final excess = _transactionStatuses.length - _maxTrackedTransactions;
    final keys = _transactionStatuses.keys.take(excess).toList();
    for (final key in keys) {
      _transactionStatuses.remove(key);
    }
  }

  void markAsRead(String id) {
    final updated = notifications.value
        .map((item) => item.id == id ? item.copyWith(isRead: true) : item)
        .toList();
    notifications.value = updated;
    unawaited(_persistNotifications());
  }

  void markAllRead() {
    final updated = notifications.value
        .map((item) => item.isRead ? item : item.copyWith(isRead: true))
        .toList();
    notifications.value = updated;
    unawaited(_persistNotifications());
  }

  void clearAll() {
    notifications.value = [];
    unawaited(_persistNotifications());
  }

  /// Clears notification history and the transaction cursor. Used on logout so
  /// the next account does not inherit the previous user's activity.
  Future<void> reset() async {
    notifications.value = [];
    _transactionStatuses = {};
    _hasSeededTransactions = false;
    try {
      await _storage.delete(LocalStorageDir.notifications);
      await _storage.delete(LocalStorageDir.notifiedTransactions);
    } catch (e) {
      debugPrint('NotificationsService.reset error: $e');
    }
  }
}

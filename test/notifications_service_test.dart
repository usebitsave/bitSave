import 'package:flutter_test/flutter_test.dart';

import 'package:bitSave/app/app.locator.dart';
import 'package:bitSave/core/data/models/api_models.dart';
import 'package:bitSave/core/utils/local_store_dir.dart';
import 'package:bitSave/core/utils/local_stotage.dart';
import 'package:bitSave/services/notifications_service.dart';

class _MemoryStorage extends LocalStorage {
  final Map<String, dynamic> data = {};

  @override
  Future save(String key, dynamic value) async {
    data[key] = value;
  }

  @override
  Future<dynamic> fetch(String key) async => data[key];

  @override
  Future delete(String key) async {
    data.remove(key);
  }
}

BitSaveTransaction _tx({
  required String id,
  String type = 'DEPOSIT',
  String status = 'COMPLETED',
  String fiatAmount = '5000.00',
  int sats = 0,
  DateTime? createdAt,
}) {
  return BitSaveTransaction(
    id: id,
    userId: 'user-1',
    type: type,
    status: status,
    fiatAmount: fiatAmount,
    fiatCurrency: 'NGN',
    btcAmountSats: sats,
    provider: 'test',
    providerTransactionId: 'provider-$id',
    createdAt: createdAt ?? DateTime(2026, 1, 1),
  );
}

void main() {
  late _MemoryStorage storage;
  final service = NotificationsService.instance;

  setUp(() async {
    storage = _MemoryStorage();
    locator.registerSingleton<LocalStorage>(storage);
    await service.reset();
    await service.updatePreferences(
      transactionUpdates: true,
      savingsReminders: true,
      educationUpdates: false,
    );
  });

  tearDown(() async {
    await locator.reset();
  });

  group('transaction sync', () {
    test('first sync seeds history without notifying', () async {
      await service.syncFromTransactions([_tx(id: 'tx-1')]);
      expect(service.notifications.value, isEmpty);
    });

    test('creates one notification for a new transaction', () async {
      await service.syncFromTransactions([_tx(id: 'tx-1')]);
      await service.syncFromTransactions([
        _tx(id: 'tx-1'),
        _tx(
          id: 'tx-2',
          fiatAmount: '12500.00',
          createdAt: DateTime(2026, 1, 2),
        ),
      ]);

      expect(service.notifications.value, hasLength(1));
      final item = service.notifications.value.single;
      expect(item.title, 'Naira deposit completed');
      expect(item.message, contains('₦12,500.00'));
      expect(item.category, NotificationCategory.deposit);
      expect(item.transactionId, 'tx-2');
    });

    test('does not repeat the same status on later polls', () async {
      await service.syncFromTransactions([_tx(id: 'tx-1')]);
      await service.syncFromTransactions([
        _tx(id: 'tx-1'),
        _tx(id: 'tx-2', status: 'PENDING', createdAt: DateTime(2026, 1, 2)),
      ]);
      await service.syncFromTransactions([
        _tx(id: 'tx-1'),
        _tx(id: 'tx-2', status: 'PENDING', createdAt: DateTime(2026, 1, 2)),
      ]);

      expect(service.notifications.value, hasLength(1));
    });

    test('emits an update when the status changes', () async {
      await service.syncFromTransactions([
        _tx(id: 'tx-1', status: 'PENDING'),
      ]);
      // Same status: no event.
      await service.syncFromTransactions([
        _tx(id: 'tx-1', status: 'PENDING'),
      ]);
      expect(service.notifications.value, isEmpty);

      await service.syncFromTransactions([
        _tx(id: 'tx-1', status: 'COMPLETED'),
      ]);
      expect(service.notifications.value, hasLength(1));
      expect(service.notifications.value.single.title, contains('completed'));

      await service.syncFromTransactions([
        _tx(id: 'tx-1', status: 'FAILED'),
      ]);
      expect(service.notifications.value, hasLength(2));
      expect(service.notifications.value.first.title, 'Naira deposit failed');
    });

    test('maps goal allocations to the savings category', () async {
      await service.syncFromTransactions([_tx(id: 'tx-1')]);
      await service.syncFromTransactions([
        _tx(id: 'tx-1'),
        _tx(
          id: 'tx-2',
          type: 'GOAL_ALLOCATION',
          sats: 25000,
          createdAt: DateTime(2026, 1, 2),
        ),
      ]);

      final item = service.notifications.value.single;
      expect(item.category, NotificationCategory.goal);
      expect(item.message, contains('25,000 sats'));
    });
  });

  group('preferences gating', () {
    test('transaction updates off suppresses deposit events', () async {
      await service.updatePreferences(transactionUpdates: false);
      await service.syncFromTransactions([_tx(id: 'tx-1')]);
      await service.syncFromTransactions([
        _tx(id: 'tx-1'),
        _tx(id: 'tx-2', createdAt: DateTime(2026, 1, 2)),
      ]);

      expect(service.notifications.value, isEmpty);
    });

    test('savings reminders off suppresses goal events', () async {
      await service.updatePreferences(savingsReminders: false);
      await service.syncFromTransactions([_tx(id: 'tx-1')]);
      await service.syncFromTransactions([
        _tx(id: 'tx-1'),
        _tx(
          id: 'tx-2',
          type: 'GOAL_ALLOCATION',
          createdAt: DateTime(2026, 1, 2),
        ),
      ]);

      expect(service.notifications.value, isEmpty);
    });

    test('preferences are persisted', () async {
      await service.updatePreferences(
        transactionUpdates: false,
        savingsReminders: false,
        educationUpdates: true,
      );

      final raw = storage.data[LocalStorageDir.notificationPrefs] as String;
      expect(raw, contains('"transactionUpdates":false'));
      expect(raw, contains('"savingsReminders":false'));
      expect(raw, contains('"educationUpdates":true'));
    });
  });

  group('persistence', () {
    test('notifications are written to storage', () async {
      await service.syncFromTransactions([_tx(id: 'tx-1')]);
      await service.syncFromTransactions([
        _tx(id: 'tx-1'),
        _tx(id: 'tx-2', createdAt: DateTime(2026, 1, 2)),
      ]);

      final raw = storage.data[LocalStorageDir.notifications] as String;
      expect(raw, contains('Naira deposit completed'));
      expect(storage.data[LocalStorageDir.notifiedTransactions], isNotNull);
    });

    test('reset clears stored history and cursor', () async {
      await service.syncFromTransactions([_tx(id: 'tx-1')]);
      await service.syncFromTransactions([
        _tx(id: 'tx-1'),
        _tx(id: 'tx-2', createdAt: DateTime(2026, 1, 2)),
      ]);
      expect(service.notifications.value, isNotEmpty);

      await service.reset();

      expect(service.notifications.value, isEmpty);
      expect(storage.data[LocalStorageDir.notifications], isNull);
      expect(storage.data[LocalStorageDir.notifiedTransactions], isNull);
    });
  });

  group('serialization', () {
    test('notification item round-trips', () {
      final item = AppNotificationItem(
        id: 'n-1',
        title: 'Naira deposit completed',
        message: '₦5,000.00 • Your Naira deposit is completed.',
        category: NotificationCategory.deposit,
        createdAt: DateTime.utc(2026, 1, 2, 3, 4),
        isRead: true,
        transactionId: 'tx-1',
      );

      final copy = AppNotificationItem.fromJson(item.toJson());
      expect(copy.id, item.id);
      expect(copy.title, item.title);
      expect(copy.message, item.message);
      expect(copy.category, item.category);
      expect(copy.createdAt, item.createdAt);
      expect(copy.isRead, isTrue);
      expect(copy.transactionId, 'tx-1');
    });

    test('preferences round-trip with safe defaults', () {
      const prefs = NotificationPreferences(
        transactionUpdates: false,
        savingsReminders: true,
        educationUpdates: true,
      );

      final copy = NotificationPreferences.fromJson(prefs.toJson());
      expect(copy.transactionUpdates, isFalse);
      expect(copy.savingsReminders, isTrue);
      expect(copy.educationUpdates, isTrue);

      final defaults = NotificationPreferences.fromJson({});
      expect(defaults.transactionUpdates, isTrue);
      expect(defaults.savingsReminders, isTrue);
      expect(defaults.educationUpdates, isFalse);
    });
  });
}

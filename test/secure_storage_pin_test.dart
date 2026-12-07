import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bitSave/core/services/secure_storage_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channels = [
    MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
    MethodChannel('plugins.it_nomads.com/flutter_secure_storage_linux'),
  ];

  final store = <String, String>{};

  Future<dynamic> handler(MethodCall call) async {
    switch (call.method) {
      case 'write':
        final args = call.arguments as Map;
        store[args['key'] as String] = args['value'] as String;
        return null;
      case 'read':
        final args = call.arguments as Map;
        return store[args['key'] as String];
      case 'delete':
        final args = call.arguments as Map;
        store.remove(args['key'] as String);
        return null;
      default:
        return null;
    }
  }

  setUp(() {
    store.clear();
    for (final channel in channels) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, handler);
    }
  });

  tearDown(() {
    for (final channel in channels) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    }
  });

  test('transaction PIN is stored only as its SHA-256 hash', () async {
    final service = SecureStorageService();

    await service.saveTransactionPin('1234');

    final expected = sha256.convert(utf8.encode('1234')).toString();
    expect(store.values, contains(expected));
    expect(store.values, isNot(contains('1234')));
    expect(await service.getTransactionPinHash(), expected);
    expect(await service.hasTransactionPin(), isTrue);
  });
}

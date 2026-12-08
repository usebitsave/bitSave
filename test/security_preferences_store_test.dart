import 'package:flutter_test/flutter_test.dart';

import 'package:bitSave/app/app.locator.dart';
import 'package:bitSave/core/utils/local_store_dir.dart';
import 'package:bitSave/core/utils/local_stotage.dart';
import 'package:bitSave/services/security_preferences_store.dart';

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

class _ThrowingStorage extends LocalStorage {
  @override
  Future save(String key, dynamic value) async {
    throw StateError('storage unavailable');
  }

  @override
  Future<dynamic> fetch(String key) async {
    throw StateError('storage unavailable');
  }

  @override
  Future delete(String key) async {}
}

void main() {
  late _MemoryStorage storage;
  final store = SecurityPreferencesStore();

  setUp(() {
    storage = _MemoryStorage();
    locator.registerSingleton<LocalStorage>(storage);
  });

  tearDown(() async {
    await locator.reset();
  });

  test('defaults to false when nothing was saved', () async {
    expect(await store.loadBiometricUnlock(), isFalse);
  });

  test('save then load round-trips true and false', () async {
    await store.saveBiometricUnlock(true);
    expect(
      storage.data[LocalStorageDir.biometricUnlock],
      isTrue,
    );
    expect(await store.loadBiometricUnlock(), isTrue);

    await store.saveBiometricUnlock(false);
    expect(await store.loadBiometricUnlock(), isFalse);
  });

  test('accepts the legacy string form', () async {
    storage.data[LocalStorageDir.biometricUnlock] = 'true';
    expect(await store.loadBiometricUnlock(), isTrue);

    storage.data[LocalStorageDir.biometricUnlock] = 'false';
    expect(await store.loadBiometricUnlock(), isFalse);
  });

  test('ignores unexpected stored values', () async {
    storage.data[LocalStorageDir.biometricUnlock] = 42;
    expect(await store.loadBiometricUnlock(), isFalse);
  });

  test('load failures fall back to false instead of throwing', () async {
    await locator.reset();
    locator.registerSingleton<LocalStorage>(_ThrowingStorage());

    expect(await store.loadBiometricUnlock(), isFalse);
  });

  test('save failures propagate so the caller can revert', () async {
    await locator.reset();
    locator.registerSingleton<LocalStorage>(_ThrowingStorage());

    await expectLater(store.saveBiometricUnlock(true), throwsStateError);
  });
}

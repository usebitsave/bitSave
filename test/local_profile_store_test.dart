import 'package:flutter_test/flutter_test.dart';

import 'package:bitSave/app/app.locator.dart';
import 'package:bitSave/core/utils/local_store_dir.dart';
import 'package:bitSave/core/utils/local_stotage.dart';
import 'package:bitSave/services/local_profile_store.dart';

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

void main() {
  late _MemoryStorage storage;
  final store = LocalProfileStore();

  setUp(() {
    storage = _MemoryStorage();
    locator.registerSingleton<LocalStorage>(storage);
  });

  tearDown(() async {
    await locator.reset();
  });

  test('load returns null when nothing was saved', () async {
    expect(await store.load(), isNull);
  });

  test('save then load round-trips trimmed values', () async {
    final saved = await store.save(
      fullName: '  Ada Lovelace  ',
      phone: '  +2348012345678 ',
    );

    expect(saved.fullName, 'Ada Lovelace');
    expect(saved.phone, '+2348012345678');
    expect(
        storage.data[LocalStorageDir.localProfile], contains('Ada Lovelace'));

    final loaded = await store.load();
    expect(loaded, isNotNull);
    expect(loaded!.fullName, 'Ada Lovelace');
    expect(loaded.phone, '+2348012345678');
    expect(loaded.savedAt.isUtc, isTrue);
  });

  test('a second save overwrites the first', () async {
    await store.save(fullName: 'First Name', phone: '111');
    await store.save(fullName: 'Second Name', phone: '222');

    final loaded = await store.load();
    expect(loaded!.fullName, 'Second Name');
    expect(loaded.phone, '222');
  });

  test('clear removes the override', () async {
    await store.save(fullName: 'Ada Lovelace', phone: '123');
    await store.clear();

    expect(await store.load(), isNull);
    expect(storage.data[LocalStorageDir.localProfile], isNull);
  });

  test('malformed stored value loads as null instead of throwing', () async {
    storage.data[LocalStorageDir.localProfile] = 'not-json{{{';

    expect(await store.load(), isNull);
  });

  test('empty override loads as null', () async {
    storage.data[LocalStorageDir.localProfile] =
        '{"fullName":"  ","phone":"","savedAt":"2026-01-01T00:00:00Z"}';

    expect(await store.load(), isNull);
  });

  test('fromJson tolerates missing fields', () {
    final override = LocalProfileOverride.fromJson({});
    expect(override.fullName, '');
    expect(override.phone, '');
  });
}

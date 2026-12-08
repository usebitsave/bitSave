import 'package:flutter_test/flutter_test.dart';

import 'package:bitSave/core/utils/idempotency.dart';

void main() {
  group('generateIdempotencyKey', () {
    test('uses the requested prefix and a 128-bit hex suffix', () {
      final key = generateIdempotencyKey(prefix: 'bitsave_deposit');
      expect(key, startsWith('bitsave_deposit_'));
      final suffix = key.substring('bitsave_deposit_'.length);
      expect(suffix, hasLength(32));
      expect(RegExp(r'^[0-9a-f]{32}$').hasMatch(suffix), isTrue);
    });

    test('produces unique keys', () {
      final keys = List.generate(500, (_) => generateIdempotencyKey());
      expect(keys.toSet().length, keys.length);
    });
  });

  group('IdempotencyAttempt', () {
    test('reuses the key for the same fingerprint', () {
      final attempt = IdempotencyAttempt();
      final first = attempt.keyFor('100.00||');
      final second = attempt.keyFor('100.00||');
      expect(second, first);
      expect(attempt.currentKey, first);
    });

    test('mints a new key when the payload changes', () {
      final attempt = IdempotencyAttempt();
      final first = attempt.keyFor('100.00|quote-a|');
      final second = attempt.keyFor('250.00|quote-b|goal-1');
      expect(second, isNot(first));
      expect(attempt.currentKey, second);
    });

    test('complete clears the key for the next attempt', () {
      final attempt = IdempotencyAttempt();
      final first = attempt.keyFor('100.00|quote-a|');
      attempt.complete();
      expect(attempt.currentKey, isNull);
      expect(attempt.keyFor('100.00|quote-a|'), isNot(first));
    });
  });
}

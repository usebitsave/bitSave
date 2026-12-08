import 'dart:math';

final Random _secureRandom = Random.secure();

/// Generates a 128-bit, hex-encoded Idempotency-Key.
///
/// The key identifies one payment intent, not one HTTP call: retrying the same
/// intent must reuse it so the server can deduplicate instead of creating a
/// second transaction.
String generateIdempotencyKey({String prefix = 'bitsave'}) {
  final bytes = List<int>.generate(16, (_) => _secureRandom.nextInt(256));
  final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return '${prefix}_$hex';
}

/// Keeps the idempotency key stable across retries of the same attempt.
///
/// Call [keyFor] with a fingerprint of the request payload. The first call
/// mints a key; later calls with the same fingerprint return the same key.
/// [complete] clears it after the server accepts the attempt so a genuinely
/// new, identical payment gets a fresh key.
class IdempotencyAttempt {
  String? _fingerprint;
  String? _key;

  String keyFor(String fingerprint, {String prefix = 'bitsave'}) {
    final existing = _key;
    if (existing != null && _fingerprint == fingerprint) {
      return existing;
    }
    _fingerprint = fingerprint;
    return _key = generateIdempotencyKey(prefix: prefix);
  }

  /// The key currently held for an unfinished attempt, if any.
  String? get currentKey => _key;

  void complete() {
    _fingerprint = null;
    _key = null;
  }
}

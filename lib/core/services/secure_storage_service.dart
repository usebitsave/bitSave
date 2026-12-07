import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorageService {
  final FlutterSecureStorage _storage;

  SecureStorageService()
      : _storage = const FlutterSecureStorage(
          aOptions: AndroidOptions(
            encryptedSharedPreferences: true,
          ),
          iOptions: IOSOptions(
            accessibility: KeychainAccessibility.first_unlock,
          ),
        );

  static const String _keyJwtToken = 'jwt_token';
  static const String _keyUserId = 'user_id';
  static const String _keyUserEmail = 'user_email';
  static const String _keyTransactionPinHash = 'transaction_pin_hash';

  /// Save JWT auth token securely
  Future<void> saveToken(String token) async {
    await _storage.write(key: _keyJwtToken, value: token);
  }

  /// Retrieve stored JWT auth token
  Future<String?> getToken() async {
    return await _storage.read(key: _keyJwtToken);
  }

  /// Delete stored JWT auth token
  Future<void> deleteToken() async {
    await _storage.delete(key: _keyJwtToken);
  }

  /// Save user id
  Future<void> saveUserId(String id) async {
    await _storage.write(key: _keyUserId, value: id);
  }

  /// Retrieve user id
  Future<String?> getUserId() async {
    return await _storage.read(key: _keyUserId);
  }

  /// Save user email
  Future<void> saveUserEmail(String email) async {
    await _storage.write(key: _keyUserEmail, value: email);
  }

  /// Retrieve user email
  Future<String?> getUserEmail() async {
    return await _storage.read(key: _keyUserEmail);
  }

  /// Check if user has an active token
  Future<bool> hasToken() async {
    final token = await getToken();
    return token != null && token.isNotEmpty;
  }

  /// Save the transaction PIN — only its SHA-256 hash is stored, never the
  /// raw PIN.
  Future<void> saveTransactionPin(String pin) async {
    final hash = sha256.convert(utf8.encode(pin)).toString();
    await _storage.write(key: _keyTransactionPinHash, value: hash);
  }

  /// Retrieve the stored transaction PIN hash, if a PIN was created.
  Future<String?> getTransactionPinHash() async {
    return await _storage.read(key: _keyTransactionPinHash);
  }

  /// Whether a transaction PIN has been created on this device.
  Future<bool> hasTransactionPin() async {
    final hash = await getTransactionPinHash();
    return hash != null && hash.isNotEmpty;
  }

  /// Clear all credentials and tokens
  Future<void> clearAuth() async {
    await _storage.delete(key: _keyJwtToken);
    await _storage.delete(key: _keyUserId);
    await _storage.delete(key: _keyUserEmail);
  }
}

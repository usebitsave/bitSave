import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../app/app.locator.dart';
import '../core/utils/local_store_dir.dart';
import '../core/utils/local_stotage.dart';

/// A profile edit saved on this device while the server profile-update
/// endpoint (`PUT /users/me`) is not yet integrated.
class LocalProfileOverride {
  final String fullName;
  final String phone;
  final DateTime savedAt;

  const LocalProfileOverride({
    required this.fullName,
    required this.phone,
    required this.savedAt,
  });

  Map<String, dynamic> toJson() => {
        'fullName': fullName,
        'phone': phone,
        'savedAt': savedAt.toIso8601String(),
      };

  factory LocalProfileOverride.fromJson(Map<String, dynamic> json) {
    return LocalProfileOverride(
      fullName: json['fullName']?.toString().trim() ?? '',
      phone: json['phone']?.toString().trim() ?? '',
      savedAt: DateTime.tryParse(json['savedAt']?.toString() ?? '') ??
          DateTime.now().toUtc(),
    );
  }
}

/// Persists locally edited profile fields on the device.
///
/// Until `PUT /users/me` is available, Personal Information edits are saved
/// here and applied to the signed-in user's in-memory profile. The UI labels
/// this state as on-device only — it never claims the server was updated.
class LocalProfileStore {
  LocalStorage get _storage => locator<LocalStorage>();

  /// Returns the saved override, or null when nothing was ever saved (or the
  /// stored value is unreadable).
  Future<LocalProfileOverride?> load() async {
    try {
      final raw = await _storage.fetch(LocalStorageDir.localProfile);
      final decoded = raw is String && raw.isNotEmpty ? jsonDecode(raw) : raw;
      if (decoded is Map) {
        final override = LocalProfileOverride.fromJson(
          Map<String, dynamic>.from(decoded),
        );
        if (override.fullName.isEmpty && override.phone.isEmpty) {
          return null;
        }
        return override;
      }
    } catch (e) {
      debugPrint('LocalProfileStore.load error: $e');
    }
    return null;
  }

  /// Saves [fullName] and [phone] (trimmed). Throws on storage failure so the
  /// caller can keep the editor open and tell the user.
  Future<LocalProfileOverride> save({
    required String fullName,
    required String phone,
  }) async {
    final override = LocalProfileOverride(
      fullName: fullName.trim(),
      phone: phone.trim(),
      savedAt: DateTime.now().toUtc(),
    );
    await _storage.save(
      LocalStorageDir.localProfile,
      jsonEncode(override.toJson()),
    );
    return override;
  }

  /// Removes the saved override. Used on logout so the next account does not
  /// inherit the previous user's details. Never throws.
  Future<void> clear() async {
    try {
      await _storage.delete(LocalStorageDir.localProfile);
    } catch (e) {
      debugPrint('LocalProfileStore.clear error: $e');
    }
  }
}

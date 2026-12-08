import '../app/app.locator.dart';
import '../core/utils/local_store_dir.dart';
import '../core/utils/local_stotage.dart';

/// Persists device-level security preferences.
///
/// The biometric-unlock value is a stored preference only: no biometric
/// prompt or app-lock flow consumes it yet. The settings UI labels it as
/// inactive so the switch never implies the app is currently locked.
class SecurityPreferencesStore {
  LocalStorage get _storage => locator<LocalStorage>();

  /// Returns the saved biometric-unlock preference (false when unset or
  /// unreadable).
  Future<bool> loadBiometricUnlock() async {
    try {
      final value = await _storage.fetch(LocalStorageDir.biometricUnlock);
      return value == true || value == 'true';
    } catch (_) {
      return false;
    }
  }

  /// Persists the preference. Throws on storage failure so the caller can
  /// revert the switch and tell the user.
  Future<void> saveBiometricUnlock(bool enabled) async {
    await _storage.save(LocalStorageDir.biometricUnlock, enabled);
  }
}

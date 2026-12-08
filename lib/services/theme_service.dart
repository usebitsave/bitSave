import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../app/app.locator.dart';
import '../core/utils/local_store_dir.dart';
import '../core/utils/local_stotage.dart';
import '../state.dart';

enum AppThemePreference { light, dark, system }

/// Central theme manager supporting Light, Dark, and System Default modes
/// with persistence in [LocalStorage].
class ThemeService with WidgetsBindingObserver {
  ThemeService._();

  static final ThemeService instance = ThemeService._();

  final ValueNotifier<AppThemePreference> preference =
      ValueNotifier<AppThemePreference>(AppThemePreference.system);

  final ValueNotifier<ThemeMode> themeMode =
      ValueNotifier<ThemeMode>(ThemeMode.system);

  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    try {
      WidgetsBinding.instance.addObserver(this);
    } catch (_) {}

    try {
      final saved =
          await locator<LocalStorage>().fetch(LocalStorageDir.uiMode);
      final pref = _parsePreference(saved);
      _applyPreference(pref);
    } catch (_) {
      _applyPreference(AppThemePreference.system);
    }
  }

  @override
  void didChangePlatformBrightness() {
    if (preference.value == AppThemePreference.system) {
      _applyPreference(AppThemePreference.system);
    }
  }

  Future<void> setPreference(AppThemePreference pref) async {
    _applyPreference(pref);
    try {
      await locator<LocalStorage>().save(
        LocalStorageDir.uiMode,
        _serializePreference(pref),
      );
    } catch (_) {}
  }

  AppThemePreference _parsePreference(String? raw) {
    switch (raw) {
      case 'light':
        return AppThemePreference.light;
      case 'dark':
        return AppThemePreference.dark;
      case 'system':
      default:
        return AppThemePreference.system;
    }
  }

  String _serializePreference(AppThemePreference pref) {
    switch (pref) {
      case AppThemePreference.light:
        return 'light';
      case AppThemePreference.dark:
        return 'dark';
      case AppThemePreference.system:
        return 'system';
    }
  }

  void _applyPreference(AppThemePreference pref) {
    preference.value = pref;
    switch (pref) {
      case AppThemePreference.light:
        themeMode.value = ThemeMode.light;
        uiMode.value = AppUiModes.light;
        SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.dark);
        break;
      case AppThemePreference.dark:
        themeMode.value = ThemeMode.dark;
        uiMode.value = AppUiModes.dark;
        SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);
        break;
      case AppThemePreference.system:
        themeMode.value = ThemeMode.system;
        final brightness =
            WidgetsBinding.instance.platformDispatcher.platformBrightness;
        uiMode.value = brightness == Brightness.dark
            ? AppUiModes.dark
            : AppUiModes.light;
        SystemChrome.setSystemUIOverlayStyle(
          brightness == Brightness.dark
              ? SystemUiOverlayStyle.light
              : SystemUiOverlayStyle.dark,
        );
        break;
    }
  }

  String get preferenceLabel {
    switch (preference.value) {
      case AppThemePreference.light:
        return 'Light Mode';
      case AppThemePreference.dark:
        return 'Dark Mode';
      case AppThemePreference.system:
        return 'System Default';
    }
  }
}

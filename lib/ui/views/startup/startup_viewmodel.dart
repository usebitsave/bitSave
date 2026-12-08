import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:stacked/stacked.dart';
import 'package:stacked_services/stacked_services.dart';

import '../../../app/app.locator.dart';
import '../../../app/app.router.dart';
import '../../../core/config/app_config.dart';
import '../../../core/data/models/user_model.dart';
import '../../../core/services/secure_storage_service.dart';
import '../../../core/utils/local_store_dir.dart';
import '../../../core/utils/local_stotage.dart';
import '../../../core/utils/version_utils.dart';
import '../../../services/authentication_service.dart';
import '../../../services/breez_wallet_service.dart';
import '../../../services/notifications_service.dart';
import '../../../services/profile_picture_service.dart';
import '../../../state.dart';
import '../auth/auth_view.dart';
import '../wallet/wallet_setup_view.dart';

class StartupViewModel extends BaseViewModel {
  final _navigationService = locator<NavigationService>();
  final _secureStorage = locator<SecureStorageService>();
  final _authService = locator<AuthenticationService>();
  final _localStorage = locator<LocalStorage>();

  bool _maintenance = false;
  bool _updateRequired = false;
  String? _currentVersion;

  bool get isMaintenance => _maintenance;
  bool get requiresUpdate => _updateRequired;
  String? get currentVersion => _currentVersion;
  String get minimumVersion => AppConfig.minimumSupportedVersion;
  String get maintenanceMessage => AppConfig.maintenanceMessage;

  Future<void> runStartupLogic() async {
    setBusy(true);
    _maintenance = false;
    _updateRequired = false;
    notifyListeners();

    try {
      await Future.delayed(const Duration(milliseconds: 800));

      // Restore persisted notifications and preferences before any screen
      // reads the unread badge.
      await NotificationsService.instance.load();

      // Restore a locally saved profile picture, if any.
      await ProfilePictureService().loadSavedProfilePicture();

      // 1. Blocking maintenance gate (remote config placeholder).
      if (AppConfig.maintenanceMode) {
        _maintenance = true;
        notifyListeners();
        return;
      }

      // 2. Minimum supported version gate.
      if (await _isBelowMinimumVersion()) {
        _updateRequired = true;
        notifyListeners();
        return;
      }

      // 3. Resolve the secure session.
      final token = await _secureStorage.getToken();

      if (token != null && token.isNotEmpty) {
        // Attempt to fetch profile from the API with the Bearer token.
        try {
          await _authService.fetchUserProfile();
        } catch (e) {
          debugPrint('Could not refresh profile online: $e');
        }

        // Check if cached user data is available.
        final userJson = await _localStorage.fetch(LocalStorageDir.authUser);
        if (userJson != null) {
          try {
            profile.value =
                User.fromJson(Map<String, dynamic>.from(jsonDecode(userJson)));
          } catch (_) {}
        }

        userLoggedIn.value = true;
        await _openHomeForReturningUser();
        return;
      }

      // 4. No session: returning users skip onboarding entirely.
      final onboarded = await _localStorage.fetch(LocalStorageDir.onboarded);
      final hasOnboarded = onboarded == true || onboarded == 'true';

      if (hasOnboarded) {
        _navigationService.clearStackAndShow(
          Routes.authView,
          arguments: const AuthViewArguments(authType: AuthType.login),
        );
      } else {
        _navigationService.clearStackAndShow(Routes.onboardingView);
      }
    } catch (e, st) {
      debugPrint('Startup init error: $e\n$st');
      _navigationService.clearStackAndShow(Routes.onboardingView);
    } finally {
      setBusy(false);
    }
  }

  /// Reads the installed version and compares it with the supported minimum.
  /// Platform metadata failures never block startup.
  Future<bool> _isBelowMinimumVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      _currentVersion = info.version;
      return isVersionBelow(info.version, AppConfig.minimumSupportedVersion);
    } catch (e) {
      debugPrint('Could not read app version: $e');
      return false;
    }
  }

  /// Routes a signed-in user, opening wallet setup first when the SDK is
  /// linked but the required backup step is still incomplete (BS-ONB-02).
  Future<void> _openHomeForReturningUser() async {
    final breez = locator<BreezWalletService>();

    // Only enforce while the native SDK can actually complete setup,
    // otherwise the user would be stranded on a non-functional screen.
    if (breez.isSdkLinked && !breez.isBackedUp) {
      final navigator = StackedService.navigatorKey?.currentState;
      if (navigator != null) {
        navigator.pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const WalletSetupView()),
          (route) => false,
        );
        return;
      }
    }

    _navigationService.clearStackAndShow(Routes.homeView);
  }
}

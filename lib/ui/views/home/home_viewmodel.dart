import 'package:flutter/material.dart';
import 'package:stacked/stacked.dart';
import '../../../app/app.locator.dart';
import '../../../app/app.logger.dart';
import '../../../services/authentication_service.dart';
import '../goals/goals_view.dart';
import '../dashboard/dashboard_view.dart';
import '../Profile/profile_view.dart';
import '../activity/activity_view.dart';
import '../wallet/wallet_overview_view.dart';

class HomeViewModel extends BaseViewModel {
  final log = getLogger("HomeViewModel");

  final AuthenticationService _authenticationService =
      locator<AuthenticationService>();

  double get walletBalance =>
      _authenticationService.currentUser?.walletBalanceNGN ?? 0.0;

  String get userName =>
      _authenticationService.currentUser?.fullName ?? 'User';

  int selectedIndex = 0;
  final PageController pageController = PageController();

  // 5-tab layout per Spec v1.0: Home / Save / Activity / Wallet / Profile
  late final List<Widget> pages = [
    DashboardView(
      onViewGoals: () => changeSelectedPage(1),
      onOpenProfile: () => changeSelectedPage(4),
    ),                              // 0 – Home
    const GoalsView(),              // 1 – Save
    const ActivityView(),           // 2 – Activity
    const WalletOverviewView(),     // 3 – Wallet
    const ProfileView(),            // 4 – Profile
  ];

  void changeSelectedPage(int index) {
    selectedIndex = index;
    rebuildUi();
  }

  @override
  void dispose() {
    pageController.dispose();
    super.dispose();
  }

}

import 'package:flutter/material.dart';
import 'package:stacked_services/stacked_services.dart';
import '../../../app/app.locator.dart';
import '../../../app/app.router.dart';
import '../../common/app_theme.dart';
import '../../components/bitsave_components.dart';
import 'auth_view.dart';

class SessionExpiredView extends StatelessWidget {
  const SessionExpiredView({super.key});

  @override
  Widget build(BuildContext context) {
    final nav = locator<NavigationService>();
    return Scaffold(
      backgroundColor: context.bsTheme.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              BitSaveStatePlaceholder(
                icon: Icons.lock_clock_rounded,
                iconColor: AppColors.warning,
                title: 'Session Expired',
                subtitle:
                    'For your security, your BitSave session has expired. Please log in again to continue.',
                actionLabel: 'Log In Again',
                onAction: () => nav.clearStackAndShow(
                  Routes.authView,
                  arguments: const AuthViewArguments(authType: AuthType.login),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

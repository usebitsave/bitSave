import 'package:flutter/material.dart';
import 'package:stacked_services/stacked_services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../app/app.locator.dart';
import '../../../app/app.router.dart';
import '../../common/app_theme.dart';
import '../../components/bitsave_components.dart';
import 'auth_view.dart';

class WelcomeView extends StatelessWidget {
  const WelcomeView({super.key});

  Future<void> _openUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final nav = locator<NavigationService>();
    return Scaffold(
      backgroundColor: context.bsTheme.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            children: [
              const Spacer(),
              Image.asset(
                'assets/images/bitsaveicon.png',
                width: 88,
                height: 88,
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Welcome to BitSave',
                textAlign: TextAlign.center,
                style: AppTextStyles.heading1(),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Save toward personal goals in Bitcoin, fund with Naira, and track your savings in sats and estimated Naira value.',
                textAlign: TextAlign.center,
                style: AppTextStyles.body(color: AppColors.textSecondary),
              ),
              const Spacer(),
              BitSavePrimaryButton(
                label: 'Create Account',
                onPressed: () => nav.navigateToAuthView(
                  authType: AuthType.register,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              BitSaveSecondaryButton(
                label: 'Log In',
                onPressed: () => nav.navigateToAuthView(
                  authType: AuthType.login,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Wrap(
                alignment: WrapAlignment.center,
                children: [
                  Text(
                    'By continuing, you agree to our ',
                    style: AppTextStyles.caption(),
                  ),
                  GestureDetector(
                    onTap: () => _openUrl('https://bitsave.io/terms'),
                    child: Text(
                      'Terms of Service',
                      style: AppTextStyles.caption(color: AppColors.primaryLight),
                    ),
                  ),
                  Text(' and ', style: AppTextStyles.caption()),
                  GestureDetector(
                    onTap: () => _openUrl('https://bitsave.io/privacy'),
                    child: Text(
                      'Privacy Notice',
                      style: AppTextStyles.caption(color: AppColors.primaryLight),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:stacked/stacked.dart';
import '../../common/app_theme.dart';
import '../../components/bitsave_components.dart';
import 'auth_viewmodel.dart';
import 'auth_view.dart';

class ForgotPasswordView extends ViewModelWidget<AuthViewModel> {
  final void Function(AuthType, {String? email}) onSwitch;
  const ForgotPasswordView({required this.onSwitch, super.key});

  @override
  Widget build(BuildContext context, AuthViewModel model) {
    return Scaffold(
      backgroundColor: context.bsTheme.background,
      appBar: BitSaveAppBar(
        title: 'Forgot Password',
        onBack: () => onSwitch(AuthType.login),
      ),
      body: SafeArea(
        child: Center(
            child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: ListView(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  children: [
                    Text('Reset your password',
                        style: AppTextStyles.heading1(
                            color: context.bsTheme.textPrimary)),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Enter the email address associated with your BitSave account.',
                      style: AppTextStyles.body(
                          color: context.bsTheme.textSecondary),
                    ),
                    const SizedBox(height: AppSpacing.base),
                    const BitSaveInfoBanner(
                      message:
                          'Password recovery is awaiting backend endpoint support (/auth/forgot-password). We will not pretend an email was sent until the endpoint is active.',
                      icon: Icons.info_outline_rounded,
                      color: AppColors.warning,
                    ),
                    const SizedBox(height: AppSpacing.base),
                    BitSaveInputField(
                      controller: model.email,
                      label: 'Email address',
                      hint: 'you@example.com',
                      keyboardType: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    BitSavePrimaryButton(
                      label: 'Request Reset (Endpoint Pending)',
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Password recovery endpoint is not yet available on the backend.',
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    BitSaveSecondaryButton(
                      label: 'Back to Log In',
                      onPressed: () => onSwitch(AuthType.login),
                    ),
                  ],
                ))),
      ),
    );
  }
}

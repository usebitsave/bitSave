import 'package:flutter/material.dart';
import 'package:stacked/stacked.dart';

import '../../../common/app_theme.dart';
import '../../../components/auth_text_field.dart';
import '../../../components/bitsave_components.dart';
import 'reset_password_viewmodel.dart';

class ResetPasswordView extends StackedView<ResetPasswordViewModel> {
  final String email;
  final String code;

  const ResetPasswordView({
    required this.email,
    required this.code,
    super.key,
  });

  @override
  ResetPasswordViewModel viewModelBuilder(BuildContext context) =>
      ResetPasswordViewModel(email: email, code: code);

  @override
  Widget builder(
    BuildContext context,
    ResetPasswordViewModel viewModel,
    Widget? child,
  ) {
    final bs = context.bsTheme;

    return Scaffold(
      backgroundColor: bs.background,
      appBar: const BitSaveAppBar(title: 'Reset Password'),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Set a new password',
                        style: AppTextStyles.heading1(color: bs.textPrimary)),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Enter a new password for ${viewModel.email}.',
                      style: AppTextStyles.body(color: bs.textSecondary),
                    ),
                    const SizedBox(height: AppSpacing.base),
                    AuthTextField(
                      label: 'New Password',
                      hint: 'Enter your password',
                      controller: viewModel.passwordController,
                      obscureText: !viewModel.passwordVisible,
                      onToggleObscure: viewModel.togglePasswordVisibility,
                      keyboardType: TextInputType.visiblePassword,
                      autofillHints: const [AutofillHints.newPassword],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    BitSavePrimaryButton(
                      label: 'Reset Password',
                      isLoading: viewModel.isBusy,
                      onPressed: viewModel.isBusy
                          ? null
                          : () {
                              final password =
                                  viewModel.passwordController.text.trim();
                              // API spec: passwords are 8–128 characters.
                              if (password.length < 8) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                        'Password must be at least 8 characters.'),
                                  ),
                                );
                                return;
                              }
                              viewModel.resetPassword(
                                viewModel.email,
                                viewModel.code,
                                password,
                              );
                            },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

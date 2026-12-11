import 'package:flutter/material.dart';
import 'package:stacked/stacked.dart';
import '../../common/app_theme.dart';
import '../../components/bitsave_components.dart';
import 'auth_viewmodel.dart';
import 'auth_view.dart';

/// Two-step password recovery:
/// 1. Enter your email to request a 6-digit reset code.
/// 2. Enter the code, then set a new password on the next screen.
///
/// Both calls go to the real backend endpoints (`/auth/forgot-password`,
/// `/auth/verify-reset`); the request step always shows the backend's
/// generic anti-enumeration message.
class ForgotPasswordView extends StatefulWidget {
  final void Function(AuthType, {String? email}) onSwitch;
  const ForgotPasswordView({required this.onSwitch, super.key});

  @override
  State<ForgotPasswordView> createState() => _ForgotPasswordViewState();
}

class _ForgotPasswordViewState extends State<ForgotPasswordView> {
  final _emailController = TextEditingController();
  final _codeController = TextEditingController();
  bool _codeStep = false;

  @override
  void dispose() {
    _emailController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ViewModelBuilder<AuthViewModel>.reactive(
      viewModelBuilder: () => AuthViewModel(),
      builder: (context, model, child) {
        return Scaffold(
          backgroundColor: context.bsTheme.background,
          appBar: BitSaveAppBar(
            title: 'Forgot Password',
            onBack: () => widget.onSwitch(AuthType.login),
          ),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: ListView(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  children: _codeStep
                      ? _buildCodeStep(context, model)
                      : _buildEmailStep(context, model),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  List<Widget> _buildEmailStep(BuildContext context, AuthViewModel model) {
    return [
      Text('Reset your password', style: AppTextStyles.heading1()),
      const SizedBox(height: AppSpacing.sm),
      Text(
        'Enter the email address associated with your BitSave account. We will send you a 6-digit reset code.',
        style: AppTextStyles.body(color: AppColors.textSecondary),
      ),
      const SizedBox(height: AppSpacing.base),
      BitSaveInputField(
        controller: _emailController,
        label: 'Email address',
        hint: 'you@example.com',
        keyboardType: TextInputType.emailAddress,
      ),
      const SizedBox(height: AppSpacing.lg),
      BitSavePrimaryButton(
        label: 'Request Reset Code',
        isLoading: model.isBusy,
        onPressed: model.isBusy
            ? null
            : () async {
                final email = _emailController.text.trim();
                final accepted = await model.requestPasswordResetFor(email);
                if (accepted && mounted) {
                  setState(() => _codeStep = true);
                }
              },
      ),
      const SizedBox(height: AppSpacing.md),
      BitSaveSecondaryButton(
        label: 'Back to Log In',
        onPressed: () => widget.onSwitch(AuthType.login),
      ),
    ];
  }

  List<Widget> _buildCodeStep(BuildContext context, AuthViewModel model) {
    final email = _emailController.text.trim();
    return [
      Text('Check your email', style: AppTextStyles.heading1()),
      const SizedBox(height: AppSpacing.sm),
      Text(
        'If an account exists for $email, a 6-digit reset code is on its way. Enter it below to set a new password.',
        style: AppTextStyles.body(color: AppColors.textSecondary),
      ),
      const SizedBox(height: AppSpacing.base),
      BitSaveInputField(
        controller: _codeController,
        label: 'Reset code',
        hint: '123456',
        keyboardType: TextInputType.number,
      ),
      const SizedBox(height: AppSpacing.lg),
      BitSavePrimaryButton(
        label: 'Continue',
        onPressed: () {
          final code = _codeController.text.replaceAll(RegExp(r'\s'), '');
          if (code.length != 6) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Enter the 6-digit reset code.'),
              ),
            );
            return;
          }
          model.submitOtp(email, code);
        },
      ),
      const SizedBox(height: AppSpacing.sm),
      Center(
        child: TextButton(
          onPressed: model.isCountdownActive
              ? null
              : () async {
                  final messenger = ScaffoldMessenger.of(context);
                  await model.resendOtp(email);
                  if (!mounted) return;
                  messenger.showSnackBar(
                    const SnackBar(
                      content: Text(
                        'If an account exists for this email, a new reset code has been sent.',
                      ),
                    ),
                  );
                },
          child: Text(
            model.isCountdownActive
                ? 'Resend in ${model.countdown}s'
                : 'Resend code',
          ),
        ),
      ),
      BitSaveSecondaryButton(
        label: 'Use a different email',
        onPressed: () => setState(() => _codeStep = false),
      ),
      const SizedBox(height: AppSpacing.md),
      BitSaveSecondaryButton(
        label: 'Back to Log In',
        onPressed: () => widget.onSwitch(AuthType.login),
      ),
    ];
  }
}

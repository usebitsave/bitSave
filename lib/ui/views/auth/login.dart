import 'package:flutter/material.dart';
import 'package:stacked/stacked.dart';
import '../../common/app_theme.dart';
import '../../components/bitsave_components.dart';
import 'auth_view.dart';
import 'auth_viewmodel.dart';

class LoginScreen extends StatefulWidget {
  final Function(AuthType, {String? email}) onSwitch;
  final bool isAdmin;

  const LoginScreen({super.key, required this.onSwitch, required this.isAdmin});

  @override
  State<LoginScreen> createState() => _LoginState();
}

class _LoginState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    final accent = bs.isDark ? AppColors.primaryLight : AppColors.primary;

    return ViewModelBuilder<AuthViewModel>.reactive(
      viewModelBuilder: () => AuthViewModel(),
      builder: (context, model, child) => Scaffold(
        backgroundColor: bs.background,
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: bs.isDark
                  ? [const Color(0xFF2C1977), bs.background]
                  : [AppColors.primary.withValues(alpha: 0.08), bs.background],
              stops: const [0.0, 0.42],
            ),
          ),
          child: SafeArea(
            child: GestureDetector(
              onTap: () => FocusScope.of(context).unfocus(),
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.xl,
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.asset(
                              'assets/images/bitsaveicon.png',
                              width: 44,
                              height: 44,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text('BitSave',
                              style: AppTextStyles.heading2(
                                  color: bs.textPrimary)),
                        ],
                      ),
                      const SizedBox(height: 36),
                      Text('Welcome back',
                          style:
                              AppTextStyles.heading1(color: bs.textPrimary)),
                      const SizedBox(height: 6),
                      Text(
                        'Log in to manage your Bitcoin savings goals and wallet.',
                        style: AppTextStyles.body(color: bs.textSecondary),
                      ),
                      const SizedBox(height: 32),
                      BitSaveInputField(
                        controller: model.email,
                        label: 'Email address',
                        hint: 'you@example.com',
                        keyboardType: TextInputType.emailAddress,
                        validator: (v) {
                          final val = (v ?? '').trim();
                          if (val.isEmpty) return 'Email address is required';
                          if (!val.contains('@')) {
                            return 'Enter a valid email address';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      BitSavePasswordField(
                        controller: model.password,
                        label: 'Password',
                        hint: 'Enter your password',
                        validator: (v) {
                          if ((v ?? '').trim().isEmpty) {
                            return 'Password is required';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () =>
                              widget.onSwitch(AuthType.forgotPassword),
                          style: TextButton.styleFrom(
                            minimumSize: const Size(44, 44),
                            padding:
                                const EdgeInsets.symmetric(horizontal: 4),
                          ),
                          child: Text(
                            'Forgot password?',
                            style: AppTextStyles.caption(color: accent)
                                .copyWith(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      BitSavePrimaryButton(
                        label: 'Log In',
                        isLoading: model.isBusy,
                        onPressed: () async {
                          if (!_formKey.currentState!.validate()) return;
                          await model.login();
                          if (model.hasError && context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  model.modelError?.toString() ??
                                      'Unable to log in. Please check your credentials.',
                                ),
                                backgroundColor: AppColors.error,
                              ),
                            );
                          }
                        },
                      ),
                      const SizedBox(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            "Don't have an account? ",
                            style: AppTextStyles.caption(
                                color: bs.textSecondary),
                          ),
                          TextButton(
                            onPressed: () =>
                                widget.onSwitch(AuthType.register),
                            style: TextButton.styleFrom(
                              minimumSize: const Size(44, 44),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 6),
                            ),
                            child: Text(
                              'Create account',
                              style: AppTextStyles.caption(color: accent)
                                  .copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

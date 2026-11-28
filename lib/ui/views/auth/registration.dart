import 'package:flutter/material.dart';
import 'package:stacked/stacked.dart';
import 'package:stacked_services/stacked_services.dart';
import '../../../app/app.locator.dart';
import '../../../app/app.router.dart';
import '../../common/app_theme.dart';
import '../../components/bitsave_components.dart';
import 'auth_view.dart';
import 'auth_viewmodel.dart';

class RegisterScreen extends StatefulWidget {
  final Function(AuthType, {String? email}) onSwitch;

  const RegisterScreen({super.key, required this.onSwitch});

  @override
  State<RegisterScreen> createState() => _RegisterState();
}

class _RegisterState extends State<RegisterScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();
  bool _acceptedTerms = false;

  @override
  void dispose() {
    _phoneController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    final accent = bs.isDark ? AppColors.primaryLight : AppColors.primary;

    return ViewModelBuilder<AuthViewModel>.reactive(
      viewModelBuilder: () => AuthViewModel(),
      builder: (context, model, child) {
        return Scaffold(
          backgroundColor: bs.background,
          body: Container(
            width: double.infinity,
            height: double.infinity,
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
                    vertical: AppSpacing.base,
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        IconButton(
                          onPressed: () => widget.onSwitch(AuthType.login),
                          padding: EdgeInsets.zero,
                          alignment: Alignment.centerLeft,
                          icon: Icon(
                            Icons.arrow_back_ios_new_rounded,
                            color: bs.textPrimary,
                            size: 20,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Create your BitSave account',
                          style: AppTextStyles.heading1(color: bs.textPrimary),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Start saving in Bitcoin with Naira — simple, secure, and built for you.',
                          style: AppTextStyles.body(color: bs.textSecondary),
                        ),
                        const SizedBox(height: 28),
                        BitSaveInputField(
                          controller: model.firstname,
                          label: 'Full name',
                          hint: 'e.g. Amrah Sali',
                          keyboardType: TextInputType.name,
                          validator: (v) => (v?.trim().isEmpty ?? true)
                              ? 'Full name is required'
                              : null,
                        ),
                        const SizedBox(height: 14),
                        BitSaveInputField(
                          controller: model.email,
                          label: 'Email address',
                          hint: 'you@example.com',
                          keyboardType: TextInputType.emailAddress,
                          validator: (v) {
                            final val = (v ?? '').trim();
                            if (val.isEmpty) return 'Email is required';
                            if (!RegExp(r'^[\w-.]+@([\w-]+\.)+[\w-]{2,}$')
                                .hasMatch(val)) {
                              return 'Enter a valid email address';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                        BitSaveInputField(
                          controller: _phoneController,
                          label: 'Phone number (+234)',
                          hint: '0801 234 5678',
                          keyboardType: TextInputType.phone,
                          validator: (v) {
                            final digits =
                                (v ?? '').replaceAll(RegExp(r'\D'), '');
                            if (digits.isEmpty) {
                              return 'Phone number is required';
                            }
                            if (digits.length < 10 || digits.length > 13) {
                              return 'Enter a valid Nigerian phone number';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                        BitSavePasswordField(
                          controller: model.password,
                          label: 'Password',
                          hint: 'At least 8 characters',
                          validator: (v) {
                            if (v == null || v.isEmpty) {
                              return 'Password is required';
                            }
                            if (v.length < 8) {
                              return 'Use at least 8 characters';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                        BitSavePasswordField(
                          controller: _confirmPasswordController,
                          label: 'Confirm password',
                          hint: 'Re-enter your password',
                          validator: (v) {
                            if (v == null || v.isEmpty) {
                              return 'Please confirm your password';
                            }
                            if (v != model.password.text) {
                              return 'Passwords do not match';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Checkbox(
                              value: _acceptedTerms,
                              activeColor: accent,
                              side: BorderSide(color: bs.textMuted),
                              onChanged: (v) =>
                                  setState(() => _acceptedTerms = v ?? false),
                            ),
                            Expanded(
                              child: GestureDetector(
                                onTap: () => setState(
                                    () => _acceptedTerms = !_acceptedTerms),
                                child: Text(
                                  'I agree to the BitSave Terms of Service and Privacy Notice.',
                                  style: AppTextStyles.caption(
                                      color: bs.textSecondary),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        BitSavePrimaryButton(
                          label: 'Create Account',
                          isLoading: model.isBusy,
                          onPressed: () {
                            if (!_acceptedTerms) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Please accept the Terms of Service and Privacy Notice.',
                                  ),
                                ),
                              );
                              return;
                            }
                            if (_formKey.currentState!.validate()) {
                              model.register(
                                fullName: model.firstname.text.trim(),
                                phone: _phoneController.text.trim(),
                                onSuccess: () {
                                  locator<NavigationService>()
                                      .clearStackAndShow(Routes.homeView);
                                },
                              );
                            }
                          },
                        ),
                        const SizedBox(height: 20),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Already have an account? ',
                              style: AppTextStyles.caption(
                                  color: bs.textSecondary),
                            ),
                            TextButton(
                              onPressed: () => widget.onSwitch(AuthType.login),
                              style: TextButton.styleFrom(
                                minimumSize: const Size(44, 44),
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 6),
                              ),
                              child: Text(
                                'Log in',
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
        );
      },
    );
  }
}

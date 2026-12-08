import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:stacked/stacked.dart';

import '../../common/app_theme.dart';
import '../../components/auth_text_field.dart';
import 'auth_view.dart';
import 'auth_viewmodel.dart';

class LoginScreen extends StatefulWidget {
  final Function(AuthType, {String? email}) onSwitch;
  final bool isAdmin;

  const LoginScreen({required this.onSwitch, required this.isAdmin});

  @override
  State<LoginScreen> createState() => _LoginState();
}

class _LoginState extends State<LoginScreen> {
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
              stops: const [0.0, 0.55],
              colors: bs.isDark
                  ? const [Color(0xFF3B2490), AppColors.bgDark]
                  : const [Color(0xFFECE6FB), AppColors.bgLight],
            ),
          ),
          width: double.infinity,
          height: double.infinity,
          child: SafeArea(
            child: GestureDetector(
              onTap: () => FocusScope.of(context).unfocus(),
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: MediaQuery.of(context).size.height -
                        MediaQuery.of(context).padding.top -
                        MediaQuery.of(context).padding.bottom,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 32),

                      // ── Title ────────────────────────────────────────────
                      Text(
                        'Login to your account',
                        style: GoogleFonts.redHatDisplay(
                          color: bs.textPrimary,
                          fontSize: 29,
                          fontWeight: FontWeight.bold,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        "Welcome back! Let's pick up where you left off.",
                        style: GoogleFonts.redHatDisplay(
                          color: bs.textSecondary,
                          fontSize: 14,
                          fontWeight: FontWeight.w400,
                          height: 1.4,
                        ),
                      ),

                      const SizedBox(height: 32),

                      // ── Email field ──────────────────────────────────────
                      AuthTextField(
                        label: 'Email',
                        hint: 'Enter your email',
                        controller: model.email,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [
                          AutofillHints.email,
                          AutofillHints.username,
                        ],
                      ),

                      const SizedBox(height: 18),

                      // ── Password field ───────────────────────────────────
                      AuthTextField(
                        label: 'Password',
                        hint: 'Enter your password',
                        controller: model.password,
                        obscureText: model.obscure,
                        onToggleObscure: model.toggleObscure,
                        autofillHints: const [AutofillHints.password],
                      ),

                      const SizedBox(height: 6),

                      // ── Forgot password ──────────────────────────────────
                      TextButton(
                        onPressed: () =>
                            widget.onSwitch(AuthType.forgotPassword),
                        style: TextButton.styleFrom(
                          foregroundColor: accent,
                          minimumSize: const Size(44, 44),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          textStyle: GoogleFonts.redHatDisplay(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        child: const Text('Forgot Password?'),
                      ),

                      const SizedBox(height: 20),

                      // ── Login button ─────────────────────────────────────
                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: ElevatedButton(
                          onPressed: model.isBusy
                              ? null
                              : () async {
                                  final emailVal = model.email.text.trim();
                                  final passVal = model.password.text.trim();
                                  if (emailVal.isEmpty || passVal.isEmpty) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Please enter both your email and password.',
                                          style: GoogleFonts.redHatDisplay(
                                              color: Colors.white),
                                        ),
                                        backgroundColor:
                                            const Color(0xFF6B4EE6),
                                        behavior: SnackBarBehavior.floating,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                      ),
                                    );
                                    return;
                                  }
                                  await model.login();
                                  // If model still has an error message after login attempt, show it
                                  if (model.hasError) {
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            model.modelError?.toString() ??
                                                'Invalid credentials. Please try again.',
                                            style: GoogleFonts.redHatDisplay(
                                                color: Colors.white),
                                          ),
                                          backgroundColor: Colors.redAccent,
                                          behavior: SnackBarBehavior.floating,
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                        ),
                                      );
                                    }
                                  }
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            disabledBackgroundColor:
                                AppColors.primary.withValues(alpha: 0.6),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(28),
                            ),
                            textStyle: GoogleFonts.redHatDisplay(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          child: model.isBusy
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text('Login'),
                        ),
                      ),

                      const SizedBox(height: 24),

                      // ── Sign-up prompt ───────────────────────────────────
                      Center(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              "Don't have an account? ",
                              style: GoogleFonts.redHatDisplay(
                                color: bs.textSecondary,
                                fontSize: 14,
                              ),
                            ),
                            GestureDetector(
                              onTap: () => widget.onSwitch(AuthType.register),
                              child: Text(
                                'Create an account',
                                style: GoogleFonts.redHatDisplay(
                                  color: accent,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 40),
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

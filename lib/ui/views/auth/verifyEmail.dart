import 'package:flutter/material.dart';
import 'package:stacked/stacked.dart';
import 'package:stacked_services/stacked_services.dart';

import '../../../app/app.locator.dart';
import '../../../app/app.router.dart';
import '../../common/app_theme.dart';
import '../../components/bitsave_components.dart';
import 'auth_viewmodel.dart';

class EmailVerificationView extends StatefulWidget {
  const EmailVerificationView({super.key});

  @override
  State<EmailVerificationView> createState() => _EmailVerificationViewState();
}

class _EmailVerificationViewState extends State<EmailVerificationView> {
  @override
  Widget build(BuildContext context) {
    return ViewModelBuilder<AuthViewModel>.reactive(
      viewModelBuilder: () => AuthViewModel(),
      onViewModelReady: (model) {
        model.startVerificationCheckTimer(() {
          if (mounted) {
            locator<NavigationService>().clearStackAndShow(Routes.homeView);
          }
        });
      },
      onDispose: (model) {
        model.cancelVerificationTimer();
      },
      builder: (context, model, child) {
        final bs = context.bsTheme;
        final accent = bs.isDark ? AppColors.primaryLight : AppColors.primary;
        final displayEmail = model.email.text.isNotEmpty
            ? model.email.text
            : "your email address";

        return Scaffold(
          backgroundColor: bs.background,
          body: SafeArea(
            child: GestureDetector(
              onTap: () => FocusScope.of(context).unfocus(),
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: MediaQuery.of(context).size.height -
                          MediaQuery.of(context).padding.top -
                          MediaQuery.of(context).padding.bottom,
                      maxWidth: 560,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 8),

                        // ── Back ───────────────────────────────────────────
                        IconButton(
                          onPressed: () {
                            // Clear stack back to the main login/auth route
                            locator<NavigationService>()
                                .clearStackAndShow(Routes.authView);
                          },
                          style: IconButton.styleFrom(
                            minimumSize: const Size(44, 44),
                            padding: EdgeInsets.zero,
                            foregroundColor: bs.textPrimary,
                          ),
                          icon: const Icon(Icons.arrow_back, size: 22),
                        ),

                        const SizedBox(height: 24),

                        // ── Title ──────────────────────────────────────────
                        Text(
                          'Verify your Email',
                          style: AppTextStyles.heading1(color: bs.textPrimary)
                              .copyWith(fontSize: 28),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'We\'ve sent a verification link to $displayEmail. Please click the link inside the email to activate your account.',
                          style: AppTextStyles.body(color: bs.textSecondary),
                        ),

                        const SizedBox(height: 40),

                        // ── Verification status ────────────────────────────
                        Center(
                          child: Column(
                            children: [
                              Container(
                                width: 64,
                                height: 64,
                                decoration: BoxDecoration(
                                  color: accent.withValues(alpha: 0.12),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.mark_email_unread_outlined,
                                  color: accent,
                                  size: 30,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'Awaiting Verification',
                                style: AppTextStyles.heading3(
                                        color: bs.textPrimary)
                                    .copyWith(fontSize: 17),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'The app will automatically log you in once your email is verified.',
                                textAlign: TextAlign.center,
                                style: AppTextStyles.caption(
                                    color: bs.textSecondary),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 32),

                        // ── Resend ─────────────────────────────────────────
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              "Didn't get the email? ",
                              style: AppTextStyles.caption(
                                  color: bs.textSecondary),
                            ),
                            TextButton(
                              onPressed: model.isCountdownActive
                                  ? null
                                  : () async {
                                      await model.sendVerificationEmail();
                                      model.startCountdown();
                                      if (!mounted) return;
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        const SnackBar(
                                          content:
                                              Text("Verification link resent!"),
                                          behavior: SnackBarBehavior.floating,
                                        ),
                                      );
                                    },
                              style: TextButton.styleFrom(
                                foregroundColor: accent,
                                minimumSize: const Size(44, 44),
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 8),
                                textStyle: AppTextStyles.caption(color: accent)
                                    .copyWith(fontWeight: FontWeight.w600),
                              ),
                              child: Text(
                                model.isCountdownActive
                                    ? "Resend in ${model.countdown}s"
                                    : "Resend it.",
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 16),

                        // ── Check Status Button ────────────────────────────
                        BitSavePrimaryButton(
                          label: 'Check Verification Status',
                          isLoading: model.isBusy,
                          onPressed: model.isBusy
                              ? null
                              : () async {
                                  final isVerified = await model
                                      .checkEmailVerificationStatus();
                                  if (!mounted) return;
                                  if (isVerified) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                            "Email verified successfully!"),
                                        behavior: SnackBarBehavior.floating,
                                      ),
                                    );
                                    locator<NavigationService>()
                                        .clearStackAndShow(Routes.homeView);
                                  } else {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                            "Email is not verified yet. Please check your inbox."),
                                        behavior: SnackBarBehavior.floating,
                                      ),
                                    );
                                  }
                                },
                        ),
                        const SizedBox(height: 24),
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

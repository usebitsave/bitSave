import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:stacked/stacked.dart';
import 'package:stacked_services/stacked_services.dart';
import '../../common/app_colors.dart';
import '../../components/auth_text_field.dart';
import '../../../app/app.locator.dart';
import '../../../app/app.router.dart';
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
  final TextEditingController _confirmPasswordController =
      TextEditingController();
  bool _confirmObscure = true;

  @override
  void dispose() {
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ViewModelBuilder<AuthViewModel>.reactive(
      viewModelBuilder: () => AuthViewModel(),
      builder: (context, model, child) {
        return Scaffold(
          backgroundColor: const Color(0xFF0F0A1E),
          body: Container(
            width: double.infinity,
            height: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF3B2490), // deep purple top
                  Color(0xFF0F0A1E), // near-black bottom
                ],
                stops: [0.0, 0.6],
              ),
            ),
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
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 8),

                          // ── Back ─────────────────────────────────────────
                          IconButton(
                            onPressed: () => widget.onSwitch(AuthType.login),
                            style: IconButton.styleFrom(
                              minimumSize: const Size(44, 44),
                              padding: EdgeInsets.zero,
                              foregroundColor: Colors.white,
                            ),
                            icon: const Icon(
                              Icons.arrow_back_ios_new_rounded,
                              size: 20,
                            ),
                          ),

                          const SizedBox(height: 24),

                          // ── Title ────────────────────────────────────────
                          Text(
                            'Create an account',
                            style: GoogleFonts.redHatDisplay(
                              color: Colors.white,
                              fontSize: 29,
                              fontWeight: FontWeight.bold,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'We need this information to verify your identity.',
                            style: GoogleFonts.redHatDisplay(
                              color: Colors.white.withValues(alpha: 0.55),
                              fontSize: 14,
                              fontWeight: FontWeight.w400,
                              height: 1.4,
                            ),
                          ),

                          const SizedBox(height: 32),

                          // ── Full Name field ──────────────────────────────
                          AuthTextField(
                            label: 'Full name',
                            hint: 'Enter your name',
                            controller: model.firstname,
                            keyboardType: TextInputType.name,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.name],
                            validator: (v) => (v?.isEmpty ?? true)
                                ? 'Full name is required'
                                : null,
                          ),

                          const SizedBox(height: 18),

                          // ── Email field ──────────────────────────────────
                          AuthTextField(
                            label: 'Email',
                            hint: 'Enter your email',
                            controller: model.email,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.email],
                            validator: (v) {
                              if (v == null || v.isEmpty) {
                                return 'Email is required';
                              }
                              if (!RegExp(
                                      r'^[\w-]+(\.[\w-]+)*@[\w-]+(\.[\w-]+)+$')
                                  .hasMatch(v)) {
                                return 'Invalid email address';
                              }
                              return null;
                            },
                          ),

                          const SizedBox(height: 18),

                          // ── Password field ───────────────────────────────
                          AuthTextField(
                            label: 'Password',
                            hint: 'Enter your password',
                            controller: model.password,
                            obscureText: model.obscure,
                            onToggleObscure: model.toggleObscure,
                            autofillHints: const [AutofillHints.newPassword],
                            validator: (v) {
                              if (v == null || v.isEmpty) {
                                return 'Password is required';
                              }
                              if (v.length < 8) {
                                return 'At least 8 characters';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 8),
                          Padding(
                            padding: const EdgeInsets.only(left: 4),
                            child: Text(
                              'Use at least 8 characters.',
                              style: GoogleFonts.redHatDisplay(
                                color: Colors.white.withValues(alpha: 0.45),
                                fontSize: 12.5,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ),

                          const SizedBox(height: 18),

                          // ── Confirm Password field ───────────────────────
                          StatefulBuilder(
                            builder: (ctx, setInner) => AuthTextField(
                              label: 'Confirm Password',
                              hint: 'Confirm your password',
                              controller: _confirmPasswordController,
                              obscureText: _confirmObscure,
                              onToggleObscure: () => setInner(
                                () => _confirmObscure = !_confirmObscure,
                              ),
                              autofillHints: const [AutofillHints.newPassword],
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
                          ),

                          const SizedBox(height: 32),

                          // ── Continue button ──────────────────────────────
                          SizedBox(
                            width: double.infinity,
                            height: 56,
                            child: ElevatedButton(
                              onPressed: model.isBusy
                                  ? null
                                  : () {
                                      if (_formKey.currentState!.validate()) {
                                        model.register(
                                          fullName: model.firstname.text.trim(),
                                          onSuccess: () {
                                            locator<NavigationService>()
                                                .clearStackAndShow(
                                                    Routes.homeView);
                                          },
                                        );
                                      }
                                    },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: kcPrimaryColor,
                                foregroundColor: Colors.white,
                                disabledBackgroundColor:
                                    kcPrimaryColor.withValues(alpha: 0.6),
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
                                  : const Text('Continue'),
                            ),
                          ),

                          const SizedBox(height: 24),

                          // ── Already have account ─────────────────────────
                          Center(
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  'Have an account? ',
                                  style: GoogleFonts.redHatDisplay(
                                    color: Colors.white.withValues(alpha: 0.55),
                                    fontSize: 14,
                                  ),
                                ),
                                GestureDetector(
                                  onTap: () =>
                                      widget.onSwitch(AuthType.adminLogin),
                                  child: Text(
                                    'Log in',
                                    style: GoogleFonts.redHatDisplay(
                                      color: kcAccentColor,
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
                      ), // Column
                    ), // Form
                  ), // ConstrainedBox
                ), // SingleChildScrollView
              ), // GestureDetector
            ), // SafeArea
          ), // gradient Container
        ); // Scaffold
      },
    );
  }
}

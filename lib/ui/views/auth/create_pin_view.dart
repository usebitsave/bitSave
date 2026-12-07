import 'package:flutter/material.dart';
import 'package:stacked/stacked.dart';
import 'package:stacked_services/stacked_services.dart';

import '../../../app/app.locator.dart';
import '../../../app/app.router.dart';
import '../../common/app_theme.dart';
import '../../components/code_input.dart';
import 'auth_view.dart';
import 'auth_viewmodel.dart';

class CreatePinScreen extends StatefulWidget {
  final Function(AuthType) onSwitch;

  const CreatePinScreen({
    required this.onSwitch,
    super.key,
  });

  @override
  State<CreatePinScreen> createState() => _CreatePinScreenState();
}

class _CreatePinScreenState extends State<CreatePinScreen> {
  final TextEditingController _pinController = TextEditingController();

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    return ViewModelBuilder<AuthViewModel>.reactive(
      viewModelBuilder: () => AuthViewModel(),
      builder: (context, model, child) {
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
                          onPressed: () => widget.onSwitch(AuthType.otpVerify),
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
                          'Create a transaction PIN',
                          style: AppTextStyles.heading1(color: bs.textPrimary)
                              .copyWith(fontSize: 28),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          "You'll use this 4-digit PIN to confirm transactions in bitSave.",
                          style: AppTextStyles.body(color: bs.textSecondary),
                        ),

                        const SizedBox(height: 48),

                        // ── PIN Input Boxes ───────────────────────────────
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10.0),
                          child: CodeInputWidget(
                            codeController: _pinController,
                            length: 4,
                            onCompleted: (pin) {
                              model.createPin(pin, () {
                                locator<NavigationService>()
                                    .clearStackAndShow(Routes.homeView);
                              });
                            },
                          ),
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

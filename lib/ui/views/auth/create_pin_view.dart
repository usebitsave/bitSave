import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:stacked/stacked.dart';
import 'package:stacked_services/stacked_services.dart';

import '../../../app/app.locator.dart';
import '../../../app/app.router.dart';
import '../../common/app_theme.dart';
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
  String _pin = '';
  bool _submitting = false;
  bool _isConfirmPhase = false;
  String? _firstPin;
  String? _errorText;

  static const int _pinLength = 4;

  Future<void> _onDigit(String digit, AuthViewModel model) async {
    if (_submitting || _pin.length >= _pinLength) return;
    HapticFeedback.lightImpact();
    setState(() {
      _errorText = null;
      _pin += digit;
    });
    if (_pin.length < _pinLength) return;

    if (!_isConfirmPhase) {
      // First entry complete: switch to confirmation.
      setState(() {
        _firstPin = _pin;
        _pin = '';
        _isConfirmPhase = true;
      });
      return;
    }

    if (_pin != _firstPin) {
      HapticFeedback.mediumImpact();
      setState(() {
        _errorText = 'PINs do not match. Try again.';
        _pin = '';
      });
      return;
    }

    _submitting = true;
    final pin = _pin;
    final ok = await model.createPin(pin, () {
      locator<NavigationService>().clearStackAndShow(Routes.homeView);
    });
    if (!ok && mounted) {
      setState(() {
        _submitting = false;
        _isConfirmPhase = false;
        _firstPin = null;
        _pin = '';
      });
    }
  }

  void _onBackspace() {
    if (_submitting) return;
    setState(() {
      _errorText = null;
      if (_pin.isNotEmpty) {
        _pin = _pin.substring(0, _pin.length - 1);
      }
    });
  }

  void _onBack() {
    if (_isConfirmPhase) {
      setState(() {
        _isConfirmPhase = false;
        _firstPin = null;
        _pin = '';
        _errorText = null;
      });
    } else {
      widget.onSwitch(AuthType.otpVerify);
    }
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
          body: SafeArea(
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
                        onPressed: _onBack,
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
                        _isConfirmPhase
                            ? 'Confirm your PIN'
                            : 'Create a transaction PIN',
                        style: AppTextStyles.heading1(color: bs.textPrimary)
                            .copyWith(fontSize: 28),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _isConfirmPhase
                            ? 'Re-enter the same 4-digit PIN to confirm it.'
                            : "You'll use this 4-digit PIN to confirm transactions in bitSave.",
                        style: AppTextStyles.body(color: bs.textSecondary),
                      ),

                      const SizedBox(height: 44),

                      // ── PIN dots ───────────────────────────────────────
                      Semantics(
                        container: true,
                        label:
                            'PIN entry, ${_pin.length} of $_pinLength digits entered',
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(_pinLength, (index) {
                            final filled = index < _pin.length;
                            final isCurrent = index == _pin.length;
                            return Container(
                              margin:
                                  EdgeInsets.only(left: index == 0 ? 0 : 18),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 160),
                                curve: Curves.easeOut,
                                width: 16,
                                height: 16,
                                decoration: BoxDecoration(
                                  color: filled ? accent : Colors.transparent,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: filled
                                        ? accent
                                        : isCurrent
                                            ? accent
                                            : bs.border,
                                    width: filled ? 1 : 2,
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),
                      ),

                      if (_errorText != null) ...[
                        const SizedBox(height: 16),
                        Center(
                          child: Text(
                            _errorText!,
                            style:
                                AppTextStyles.caption(color: AppColors.error),
                          ),
                        ),
                      ],

                      const SizedBox(height: 56),

                      // ── Keypad ─────────────────────────────────────────
                      _buildKeypad(context, bs, accent, model),

                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildKeypad(
    BuildContext context,
    BitSaveThemeColors bs,
    Color accent,
    AuthViewModel model,
  ) {
    // Bare numerals spread edge-to-edge — no button chrome, so the pad
    // fits any screen width cleanly. Ripple stays circular for feedback.
    Widget keyButton(String label, VoidCallback onTap) {
      return Semantics(
        button: true,
        label: 'Digit $label',
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 72,
            height: 72,
            child: Center(
              child: Text(
                label,
                style: TextStyle(
                  color: bs.textPrimary,
                  fontSize: 26,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      );
    }

    Widget keyRow(List<String> digits) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children:
            digits.map((d) => keyButton(d, () => _onDigit(d, model))).toList(),
      );
    }

    return Column(
      children: [
        keyRow(const ['1', '2', '3']),
        const SizedBox(height: 8),
        keyRow(const ['4', '5', '6']),
        const SizedBox(height: 8),
        keyRow(const ['7', '8', '9']),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const SizedBox(width: 72, height: 72),
            keyButton('0', () => _onDigit('0', model)),
            Semantics(
              button: true,
              label: 'Delete last digit',
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: _onBackspace,
                child: SizedBox(
                  width: 72,
                  height: 72,
                  child: Center(
                    child: Icon(
                      Icons.backspace_outlined,
                      color: bs.textSecondary,
                      size: 26,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

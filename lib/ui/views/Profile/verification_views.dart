import 'dart:async';
import 'package:flutter/material.dart';
import '../../common/app_theme.dart';
import '../../components/bitsave_components.dart';

/// Phone Number Verification (+234) with OTP flow.
/// Prepared for backend SMS/OTP provider integration.
class PhoneVerificationView extends StatefulWidget {
  final String? initialPhone;
  const PhoneVerificationView({super.key, this.initialPhone});

  @override
  State<PhoneVerificationView> createState() => _PhoneVerificationViewState();
}

enum _PhoneStep { enterPhone, enterOtp, verified }

class _PhoneVerificationViewState extends State<PhoneVerificationView> {
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();

  _PhoneStep _step = _PhoneStep.enterPhone;
  bool _isLoading = false;
  int _resendSeconds = 0;
  Timer? _timer;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.initialPhone != null) {
      _phoneController.text = widget.initialPhone!;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _phoneController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  void _startCountdown() {
    _timer?.cancel();
    setState(() => _resendSeconds = 60);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_resendSeconds <= 1) {
        t.cancel();
        setState(() => _resendSeconds = 0);
      } else {
        setState(() => _resendSeconds--);
      }
    });
  }

  Future<void> _sendOtp() async {
    final digits = _phoneController.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 10 || digits.length > 13) {
      setState(() => _error = 'Enter a valid Nigerian phone number.');
      return;
    }
    setState(() {
      _error = null;
      _isLoading = true;
    });
    await Future.delayed(const Duration(milliseconds: 350));
    if (!mounted) return;
    _startCountdown();
    setState(() {
      _isLoading = false;
      _step = _PhoneStep.enterOtp;
    });
  }

  Future<void> _verifyOtp() async {
    if (_otpController.text.trim().length < 6) {
      setState(() => _error = 'Enter the 6-digit verification code.');
      return;
    }
    setState(() {
      _isLoading = true;
      _error =
          'Backend SMS/OTP verification endpoint is not yet active. Phone verification cannot be completed until the provider is connected.';
    });
    await Future.delayed(const Duration(milliseconds: 300));
    if (mounted) setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    return Scaffold(
      backgroundColor: bs.background,
      appBar: const BitSaveAppBar(title: 'Phone Verification'),
      body: Center(
          child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.base),
                children: [
                  const BitSaveInfoBanner(
                    message:
                        'Phone OTP verification requires the backend SMS provider endpoint (/auth/phone/send-otp & /verify-otp).',
                    icon: Icons.sms_outlined,
                    color: AppColors.info,
                  ),
                  const SizedBox(height: AppSpacing.base),
                  if (_error != null) ...[
                    BitSaveInfoBanner(
                      message: _error!,
                      icon: Icons.error_outline_rounded,
                      color: AppColors.warning,
                    ),
                    const SizedBox(height: AppSpacing.base),
                  ],
                  if (_step == _PhoneStep.enterPhone) ...[
                    BitSaveInputField(
                      controller: _phoneController,
                      label: 'Nigerian Phone Number (+234)',
                      hint: '+234 801 234 5678',
                      keyboardType: TextInputType.phone,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    BitSavePrimaryButton(
                      label: 'Send Verification Code',
                      isLoading: _isLoading,
                      onPressed: _sendOtp,
                    ),
                  ] else if (_step == _PhoneStep.enterOtp) ...[
                    Text(
                      'Enter the 6-digit OTP sent to ${_phoneController.text.trim()}',
                      style: AppTextStyles.body(color: bs.textPrimary),
                    ),
                    const SizedBox(height: AppSpacing.base),
                    BitSaveInputField(
                      controller: _otpController,
                      label: '6-Digit OTP',
                      hint: '000000',
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _resendSeconds > 0
                              ? 'Resend available in ${_resendSeconds}s'
                              : 'Did not receive a code?',
                          style: AppTextStyles.caption(),
                        ),
                        TextButton(
                          onPressed: _resendSeconds == 0 ? _sendOtp : null,
                          child: const Text('Resend OTP'),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.base),
                    BitSavePrimaryButton(
                      label: 'Verify Phone Number',
                      isLoading: _isLoading,
                      onPressed: _verifyOtp,
                    ),
                  ] else
                    BitSaveStatePlaceholder(
                      icon: Icons.check_circle_rounded,
                      iconColor: AppColors.success,
                      title: 'Phone Verified',
                      subtitle: 'Your phone number has been verified.',
                      actionLabel: 'Done',
                      onAction: () => Navigator.of(context).pop(),
                    ),
                ],
              ))),
    );
  }
}

/// NIN Verification Flow with consent, masked display, and honest backend gating.
class NinVerificationView extends StatefulWidget {
  const NinVerificationView({super.key});

  @override
  State<NinVerificationView> createState() => _NinVerificationViewState();
}

enum _NinStatus { notStarted, pending, verified, failed }

class _NinVerificationViewState extends State<NinVerificationView> {
  final _ninController = TextEditingController();
  bool _consent = false;
  bool _isSubmitting = false;
  _NinStatus _status = _NinStatus.notStarted;
  String? _maskedNin;
  String? _error;

  @override
  void dispose() {
    _ninController.dispose();
    super.dispose();
  }

  String _maskNin(String raw) {
    if (raw.length < 4) return '•••••••••••';
    return '•••••••${raw.substring(raw.length - 4)}';
  }

  Future<void> _submitNin() async {
    final digits = _ninController.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length != 11) {
      setState(() => _error = 'NIN must be exactly 11 digits.');
      return;
    }
    if (!_consent) {
      setState(
          () => _error = 'Please provide consent before submitting your NIN.');
      return;
    }

    setState(() {
      _error = null;
      _isSubmitting = true;
    });
    await Future.delayed(const Duration(milliseconds: 350));
    if (!mounted) return;

    // Clear raw NIN from controller immediately so it is never kept in memory/UI
    final masked = _maskNin(digits);
    _ninController.clear();

    setState(() {
      _isSubmitting = false;
      _maskedNin = masked;
      _status = _NinStatus.pending;
    });
  }

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    final accent = bs.isDark ? AppColors.primaryLight : AppColors.primary;
    return Scaffold(
      backgroundColor: bs.background,
      appBar: const BitSaveAppBar(title: 'NIN Verification'),
      body: Center(
          child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.base),
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Why NIN Verification is Required',
                          style: AppTextStyles.heading3(color: bs.textPrimary)),
                      const SizedBox(height: 6),
                      Text(
                        'Nigerian National Identification Number (NIN) verification helps satisfy regulatory identity requirements for Naira payment providers when enabled.',
                        style: AppTextStyles.caption(color: bs.textSecondary),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.base),
                  if (_error != null) ...[
                    BitSaveInfoBanner(
                      message: _error!,
                      icon: Icons.error_outline_rounded,
                      color: AppColors.error,
                    ),
                    const SizedBox(height: AppSpacing.base),
                  ],
                  if (_status == _NinStatus.notStarted ||
                      _status == _NinStatus.failed) ...[
                    BitSaveInputField(
                      controller: _ninController,
                      label: '11-Digit NIN',
                      hint: 'Enter your 11-digit NIN',
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Checkbox(
                          value: _consent,
                          activeColor: accent,
                          side: BorderSide(color: bs.textMuted),
                          onChanged: (v) =>
                              setState(() => _consent = v ?? false),
                        ),
                        Expanded(
                          child: Text(
                            'I consent to BitSave securely submitting my NIN to the approved verification provider.',
                            style: AppTextStyles.caption(),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    BitSavePrimaryButton(
                      label: _status == _NinStatus.failed
                          ? 'Retry Verification'
                          : 'Submit NIN',
                      isLoading: _isSubmitting,
                      onPressed: _submitNin,
                    ),
                  ] else ...[
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Verification Status',
                                style: AppTextStyles.heading3(
                                    color: bs.textPrimary)),
                            BitSaveStatusBadge(
                              status: _status == _NinStatus.verified
                                  ? 'completed'
                                  : 'pending',
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        BitSaveKeyValueRow(
                          label: 'Submitted NIN',
                          value: _maskedNin ?? '•••••••••••',
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Awaiting backend NIN verification provider integration. Your full NIN is masked and not stored in plain text.',
                          style: AppTextStyles.caption(color: bs.textSecondary),
                        ),
                      ],
                    ),
                  ],
                ],
              ))),
    );
  }
}

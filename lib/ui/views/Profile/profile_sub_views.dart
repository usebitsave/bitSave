import 'package:flutter/material.dart';
import '../../../app/app.locator.dart';
import '../../../services/authentication_service.dart';
import '../../../state.dart';
import '../../common/app_theme.dart';
import '../../components/bitsave_components.dart';
import 'verification_views.dart';

class PersonalInfoView extends StatefulWidget {
  const PersonalInfoView({super.key});

  @override
  State<PersonalInfoView> createState() => _PersonalInfoViewState();
}

class _PersonalInfoViewState extends State<PersonalInfoView> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  bool _isEditing = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final auth = locator<AuthenticationService>();
    _nameController.text = auth.currentUser?.fullName ?? '';
    _phoneController.text = profile.value.phone ?? '';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _saveChanges() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    await Future.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;
    setState(() {
      _isSaving = false;
      _isEditing = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Profile update endpoint (PUT /api/v1/users/me) is awaiting backend integration.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = locator<AuthenticationService>();
    final email = auth.apiProfile?.email ?? auth.currentUser?.email ?? '—';
    final name = _nameController.text.isNotEmpty
        ? _nameController.text
        : (auth.currentUser?.fullName ?? '—');

    return Scaffold(
      backgroundColor: context.bsTheme.background,
      appBar: BitSaveAppBar(
        title: 'Personal Information',
        actions: [
          if (!_isEditing)
            TextButton(
              onPressed: () => setState(() => _isEditing = true),
              child: const Text('Edit'),
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.base),
          children: [
            if (_isEditing) ...[
              Center(
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 36,
                      backgroundColor: (context.bsTheme.isDark
                              ? AppColors.primaryLight
                              : AppColors.primary)
                          .withValues(alpha: 0.14),
                      child: Text(
                        name.isNotEmpty && name != '—'
                            ? name[0].toUpperCase()
                            : 'B',
                        style: AppTextStyles.heading1(
                          color: context.bsTheme.isDark
                              ? AppColors.primaryLight
                              : AppColors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextButton.icon(
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Profile photo upload is awaiting backend media endpoint integration.',
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.photo_camera_outlined, size: 16),
                      label: const Text('Change Photo'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              BitSaveInputField(
                controller: _nameController,
                label: 'Full Name',
                hint: 'Enter your full name',
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Full name is required' : null,
              ),
              const SizedBox(height: AppSpacing.md),
              BitSaveInputField(
                controller: _phoneController,
                label: 'Phone Number (+234)',
                hint: '+234 801 234 5678',
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: AppSpacing.md),
              const BitSaveInfoBanner(
                message:
                    'Email address changes require backend verification and are read-only here.',
                icon: Icons.info_outline_rounded,
                color: AppColors.info,
              ),
              const SizedBox(height: AppSpacing.lg),
              BitSavePrimaryButton(
                label: 'Save Changes',
                isLoading: _isSaving,
                onPressed: _saveChanges,
              ),
              const SizedBox(height: AppSpacing.md),
              BitSaveSecondaryButton(
                label: 'Cancel',
                onPressed: () => setState(() => _isEditing = false),
              ),
            ] else ...[
              BitSaveCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    BitSaveKeyValueRow(label: 'Full Name', value: name),
                    BitSaveKeyValueRow(label: 'Email Address', value: email),
                    BitSaveKeyValueRow(
                      label: 'Phone Number',
                      value: _phoneController.text.isNotEmpty
                          ? _phoneController.text
                          : 'Not verified',
                    ),
                    const BitSaveKeyValueRow(
                      label: 'Verification Status',
                      value: 'Pending',
                      valueColor: AppColors.warning,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.base),
              BitSaveSecondaryButton(
                label: 'Verify Phone Number (+234)',
                icon: Icons.sms_outlined,
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => PhoneVerificationView(
                      initialPhone: _phoneController.text,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              BitSaveSecondaryButton(
                label: 'Verify Identity (NIN)',
                icon: Icons.verified_user_outlined,
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const NinVerificationView()),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class SecuritySettingsView extends StatefulWidget {
  const SecuritySettingsView({super.key});

  @override
  State<SecuritySettingsView> createState() => _SecuritySettingsViewState();
}

class _SecuritySettingsViewState extends State<SecuritySettingsView> {
  bool _biometricLock = false;
  bool _twoFactorPrep = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.bsTheme.background,
      appBar: const BitSaveAppBar(title: 'Security'),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.base),
        children: [
          BitSaveCard(
            child: Column(
              children: [
                SwitchListTile(
                  value: _biometricLock,
                  activeColor: AppColors.primaryLight,
                  contentPadding: EdgeInsets.zero,
                  title: Text('Biometric App Unlock',
                      style: AppTextStyles.bodyMedium()),
                  subtitle: Text(
                    'Use Face ID or fingerprint on this device only. Biometrics never leave your device.',
                    style: AppTextStyles.caption(),
                  ),
                  onChanged: (v) => setState(() => _biometricLock = v),
                ),
                const Divider(color: AppColors.borderDark),
                SwitchListTile(
                  value: _twoFactorPrep,
                  activeColor: AppColors.primaryLight,
                  contentPadding: EdgeInsets.zero,
                  title: Text('Two-Factor Authentication (2FA)',
                      style: AppTextStyles.bodyMedium()),
                  subtitle: Text(
                    'Awaiting backend 2FA endpoint support.',
                    style: AppTextStyles.caption(),
                  ),
                  onChanged: null,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.base),
          BitSaveCard(
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Change password endpoint is awaiting backend support.',
                  ),
                ),
              );
            },
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Change Password', style: AppTextStyles.bodyMedium()),
                const Icon(Icons.chevron_right_rounded, color: Colors.white54),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class KycVerificationView extends StatelessWidget {
  const KycVerificationView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.bsTheme.background,
      appBar: const BitSaveAppBar(title: 'Identity Verification'),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.base),
        children: [
          const BitSaveInfoBanner(
            message:
                'Complete phone and NIN verification when required by payment providers. Verification status is enforced by the backend.',
            icon: Icons.verified_user_outlined,
            color: AppColors.info,
          ),
          const SizedBox(height: AppSpacing.base),
          BitSaveCard(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const PhoneVerificationView()),
            ),
            child: Row(
              children: [
                const Icon(Icons.sms_outlined, color: AppColors.primaryLight),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Phone Number Verification (+234)',
                          style: AppTextStyles.bodyMedium()),
                      Text('Verify via SMS OTP', style: AppTextStyles.caption()),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: Colors.white54),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          BitSaveCard(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const NinVerificationView()),
            ),
            child: Row(
              children: [
                const Icon(Icons.badge_outlined, color: AppColors.bitcoinOrange),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('NIN Verification', style: AppTextStyles.bodyMedium()),
                      Text('Submit 11-digit National ID',
                          style: AppTextStyles.caption()),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: Colors.white54),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class LinkedBankAccountsView extends StatelessWidget {
  const LinkedBankAccountsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.bsTheme.background,
      appBar: const BitSaveAppBar(title: 'Linked Bank Accounts'),
      body: Padding(
        padding: const EdgeInsets.all(AppSpacing.base),
        child: Column(
          children: [
            const BitSaveInfoBanner(
              message:
                  'Bank account linking and account name resolution will be activated when MavaPay payout endpoints are enabled.',
              icon: Icons.account_balance_rounded,
              color: AppColors.info,
            ),
            const Expanded(
              child: BitSaveStatePlaceholder(
                icon: Icons.account_balance_outlined,
                title: 'No Linked Bank Accounts',
                subtitle:
                    'Add a Nigerian bank account here once payout provider support is active.',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class NotificationPreferencesView extends StatefulWidget {
  const NotificationPreferencesView({super.key});

  @override
  State<NotificationPreferencesView> createState() =>
      _NotificationPreferencesViewState();
}

class _NotificationPreferencesViewState
    extends State<NotificationPreferencesView> {
  bool _txUpdates = true;
  bool _savingsReminders = true;
  bool _educationUpdates = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.bsTheme.background,
      appBar: const BitSaveAppBar(title: 'Notifications'),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.base),
        children: [
          BitSaveCard(
            child: Column(
              children: [
                SwitchListTile(
                  value: _txUpdates,
                  activeColor: AppColors.primaryLight,
                  contentPadding: EdgeInsets.zero,
                  title:
                      Text('Transaction Updates', style: AppTextStyles.bodyMedium()),
                  subtitle: Text('Deposits, receives, and sends',
                      style: AppTextStyles.caption()),
                  onChanged: (v) => setState(() => _txUpdates = v),
                ),
                const Divider(color: AppColors.borderDark),
                SwitchListTile(
                  value: _savingsReminders,
                  activeColor: AppColors.primaryLight,
                  contentPadding: EdgeInsets.zero,
                  title: Text('Savings Reminders',
                      style: AppTextStyles.bodyMedium()),
                  subtitle: Text('Stay on track with your Bitcoin goals',
                      style: AppTextStyles.caption()),
                  onChanged: (v) => setState(() => _savingsReminders = v),
                ),
                const Divider(color: AppColors.borderDark),
                SwitchListTile(
                  value: _educationUpdates,
                  activeColor: AppColors.primaryLight,
                  contentPadding: EdgeInsets.zero,
                  title: Text('Education & Product Updates',
                      style: AppTextStyles.bodyMedium()),
                  subtitle: Text('Bitcoin tips and app announcements',
                      style: AppTextStyles.caption()),
                  onChanged: (v) => setState(() => _educationUpdates = v),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class HelpSupportView extends StatelessWidget {
  const HelpSupportView({super.key});

  static const List<Map<String, String>> _faqs = [
    {
      'q': 'Bitcoin basics',
      'a':
          'Bitcoin is digital money secured by a decentralized network. 1 BTC equals 100,000,000 satoshis (sats).'
    },
    {
      'q': 'Naira deposits',
      'a':
          'You fund Bitcoin purchases in Naira via supported bank transfer providers. Naira values shown for Bitcoin are estimates.'
    },
    {
      'q': 'Buying Bitcoin',
      'a':
          'Enter a Naira amount, review the conversion quote and fees, transfer to the provided account, and track delivery.'
    },
    {
      'q': 'Lightning vs on-chain',
      'a':
          'Lightning is designed for fast, low-fee payments. On-chain settles directly on the Bitcoin blockchain.'
    },
    {
      'q': 'Sending and receiving',
      'a':
          'Always double-check Lightning invoices and Bitcoin addresses before confirming. Confirmed transfers cannot be reversed.'
    },
    {
      'q': 'Wallet recovery',
      'a':
          'Keep your approved wallet recovery backup offline and private. BitSave never stores your recovery phrase on its servers.'
    },
    {
      'q': 'Fees',
      'a':
          'Provider conversion fees and Bitcoin network fees are always displayed before you confirm a transaction.'
    },
    {
      'q': 'Withdrawals',
      'a':
          'BTC-to-Naira withdrawals to linked Nigerian bank accounts are enabled when the payout provider is active.'
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.bsTheme.background,
      appBar: const BitSaveAppBar(title: 'Help & Support'),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.base),
        children: [
          Text('Frequently Asked Questions', style: AppTextStyles.heading3()),
          const SizedBox(height: AppSpacing.md),
          ..._faqs.map((item) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: BitSaveCard(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  child: ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    iconColor: Colors.white70,
                    collapsedIconColor: Colors.white54,
                    title: Text(item['q']!, style: AppTextStyles.bodyMedium()),
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(item['a']!, style: AppTextStyles.caption()),
                      ),
                    ],
                  ),
                ),
              )),
        ],
      ),
    );
  }
}

class LegalAboutView extends StatelessWidget {
  const LegalAboutView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.bsTheme.background,
      appBar: const BitSaveAppBar(title: 'Legal, Risk & About'),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.base),
        children: [
          BitSaveCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Bitcoin Volatility Risk', style: AppTextStyles.heading3()),
                const SizedBox(height: 6),
                Text(
                  'Bitcoin prices fluctuate against Naira (NGN). Estimated Naira values are informational and not guaranteed.',
                  style: AppTextStyles.caption(),
                ),
                const Divider(color: AppColors.borderDark, height: 24),
                Text('Custody & Key Responsibility',
                    style: AppTextStyles.heading3()),
                const SizedBox(height: 6),
                Text(
                  'BitSave never collects or stores your private keys or seed phrases on backend servers.',
                  style: AppTextStyles.caption(),
                ),
                const Divider(color: AppColors.borderDark, height: 24),
                Text('Fees & Providers', style: AppTextStyles.heading3()),
                const SizedBox(height: 6),
                Text(
                  'Applicable conversion and network fees are disclosed during quote review before confirmation.',
                  style: AppTextStyles.caption(),
                ),
                const Divider(color: AppColors.borderDark, height: 24),
                const BitSaveKeyValueRow(label: 'App Version', value: '1.0.0+4'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class CloseAccountView extends StatelessWidget {
  const CloseAccountView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.bsTheme.background,
      appBar: const BitSaveAppBar(title: 'Close Account'),
      body: Padding(
        padding: const EdgeInsets.all(AppSpacing.base),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const BitSaveInfoBanner(
              message:
                  'Account closure is permanent and separate from logging out. Ensure any Bitcoin balance is withdrawn or backed up before closing your account.',
              icon: Icons.warning_amber_rounded,
              color: AppColors.error,
            ),
            const SizedBox(height: AppSpacing.lg),
            BitSaveSecondaryButton(
              label: 'Close Account (Awaiting Backend Endpoint)',
              borderColor: AppColors.error.withValues(alpha: 0.5),
              textColor: AppColors.error,
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Account closure endpoint is awaiting backend implementation.',
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

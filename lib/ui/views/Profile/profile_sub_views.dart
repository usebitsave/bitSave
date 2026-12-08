import 'dart:io';

import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../app/app.locator.dart';
import '../../../core/config/app_config.dart';
import '../../../core/data/models/user_model.dart';
import '../../../services/authentication_service.dart';
import '../../../services/local_profile_store.dart';
import '../../../services/notifications_service.dart';
import '../../../services/security_preferences_store.dart';
import '../../../services/profile_picture_service.dart';
import '../../../state.dart';
import '../../common/app_theme.dart';
import '../../components/bitsave_components.dart';
import '../../components/profile_picture.dart';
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
  final _pictureService = ProfilePictureService();
  final _localProfileStore = LocalProfileStore();
  bool _isEditing = false;
  bool _isSaving = false;
  bool _changingPhoto = false;
  bool _hasPicture = false;

  /// Last-saved values. The read-only view renders these — never the editor
  /// controllers — so cancelled or unsaved edits can never look saved.
  String _savedName = '';
  String _savedPhone = '';
  bool _hasLocalSave = false;

  @override
  void initState() {
    super.initState();
    final auth = locator<AuthenticationService>();
    _savedName = auth.currentUser?.fullName ?? profile.value.firstName ?? '';
    _savedPhone = profile.value.phone ?? '';
    _nameController.text = _savedName;
    _phoneController.text = _savedPhone;
    _loadPicture();
    _loadLocalProfile();
  }

  Future<void> _loadLocalProfile() async {
    final override = await _localProfileStore.load();
    if (!mounted || override == null) return;
    setState(() {
      _savedName = override.fullName;
      _savedPhone = override.phone;
      _hasLocalSave = true;
      if (!_isEditing) {
        _nameController.text = override.fullName;
        _phoneController.text = override.phone;
      }
    });
  }

  Future<void> _loadPicture() async {
    await _pictureService.loadSavedProfilePicture();
    if (mounted) {
      setState(
        () => _hasPicture = profile.value.picture?.url?.isNotEmpty ?? false,
      );
    }
  }

  Future<void> _changePhoto() async {
    setState(() => _changingPhoto = true);
    try {
      await _pictureService.pickAndSaveProfilePicture();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not update profile photo. Please try again.'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _changingPhoto = false;
          _hasPicture = profile.value.picture?.url?.isNotEmpty ?? false;
        });
      }
    }
  }

  Future<void> _removePhoto() async {
    await _pictureService.clearProfilePicture();
    if (mounted) setState(() => _hasPicture = false);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _saveChanges() async {
    if (!_formKey.currentState!.validate()) return;
    final fullName = _nameController.text.trim();
    final phone = _phoneController.text.trim();
    setState(() => _isSaving = true);
    try {
      // Server profile updates (PUT /users/me) are not integrated yet, so the
      // edit is persisted on this device and labelled as such.
      await _localProfileStore.save(fullName: fullName, phone: phone);
      locator<AuthenticationService>()
          .applyLocalProfile(fullName: fullName, phone: phone);
      if (!mounted) return;
      setState(() {
        _savedName = fullName;
        _savedPhone = phone;
        _hasLocalSave = true;
        _isSaving = false;
        _isEditing = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Saved on this device. Account sync will be enabled when profile '
            'updates launch.',
          ),
        ),
      );
    } catch (e) {
      debugPrint('PersonalInfo save error: $e');
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not save your changes. Please try again.'),
        ),
      );
    }
  }

  /// Discards editor edits and restores the last-saved values.
  void _cancelEditing() {
    setState(() {
      _nameController.text = _savedName;
      _phoneController.text = _savedPhone;
      _isEditing = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = locator<AuthenticationService>();
    final email =
        auth.apiProfile?.email ?? auth.currentUser?.email ?? 'Not set';
    // Read-only mode shows last-saved values only.
    final name = _savedName.isNotEmpty ? _savedName : 'Not set';
    final isVerified = profile.value.status == UserStatus.ACTIVE ||
        profile.value.approvalStatus == ApprovalStatus.APPROVED;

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
        child: Center(
            child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: ListView(
                  padding: const EdgeInsets.all(AppSpacing.base),
                  children: [
                    if (_isEditing) ...[
                      Center(
                        child: Column(
                          children: [
                            ProfilePicture(size: 72, fallbackLabel: name),
                            const SizedBox(height: 6),
                            TextButton.icon(
                              onPressed: _changingPhoto ? null : _changePhoto,
                              icon: _changingPhoto
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2),
                                    )
                                  : const Icon(Icons.photo_camera_outlined,
                                      size: 16),
                              label: Text(_changingPhoto
                                  ? 'Updating…'
                                  : 'Change Photo'),
                            ),
                            if (_hasPicture)
                              TextButton(
                                onPressed: _changingPhoto ? null : _removePhoto,
                                child: const Text('Remove Photo'),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      BitSaveInputField(
                        controller: _nameController,
                        label: 'Full Name',
                        hint: 'Enter your full name',
                        validator: (v) => (v ?? '').trim().isEmpty
                            ? 'Full name is required'
                            : null,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      BitSaveInputField(
                        controller: _phoneController,
                        label: 'Phone Number (+234)',
                        hint: '+234 801 234 5678',
                        keyboardType: TextInputType.phone,
                        validator: (v) {
                          final digits =
                              (v ?? '').replaceAll(RegExp(r'\D'), '');
                          if (digits.isEmpty) return null;
                          if (digits.length < 10 || digits.length > 15) {
                            return 'Enter a valid phone number';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: AppSpacing.md),
                      const BitSaveInfoBanner(
                        message:
                            'Changes are saved on this device for now and will sync to your bitSave account when profile updates launch. Email address changes require verification and are read-only here.',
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
                        onPressed: _isSaving ? null : _cancelEditing,
                      ),
                    ] else ...[
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          BitSaveKeyValueRow(label: 'Full Name', value: name),
                          BitSaveKeyValueRow(
                              label: 'Email Address', value: email),
                          BitSaveKeyValueRow(
                            label: 'Phone Number',
                            value: _savedPhone.isNotEmpty
                                ? _savedPhone
                                : 'Not set',
                          ),
                          BitSaveKeyValueRow(
                            label: 'Verification Status',
                            value: isVerified ? 'Verified' : 'Pending',
                            valueColor: isVerified
                                ? AppColors.success
                                : AppColors.warning,
                          ),
                          if (_hasLocalSave) ...[
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              'Saved on this device — account sync pending.',
                              style: AppTextStyles.caption(
                                  color: context.bsTheme.textMuted),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: AppSpacing.base),
                      BitSaveSecondaryButton(
                        label: 'Verify Phone Number (+234)',
                        icon: Icons.sms_outlined,
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => PhoneVerificationView(
                              initialPhone: _savedPhone,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      BitSaveSecondaryButton(
                        label: 'Verify Identity (NIN)',
                        icon: Icons.verified_user_outlined,
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const NinVerificationView()),
                        ),
                      ),
                    ],
                  ],
                ))),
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
  final SecurityPreferencesStore _store = SecurityPreferencesStore();

  bool _biometricLock = false;
  bool _isLoading = true;
  bool _twoFactorPrep = false;

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    final enabled = await _store.loadBiometricUnlock();
    if (!mounted) return;
    setState(() {
      _biometricLock = enabled;
      _isLoading = false;
    });
  }

  Future<void> _setBiometricLock(bool value) async {
    setState(() => _biometricLock = value);
    try {
      await _store.saveBiometricUnlock(value);
    } catch (e) {
      debugPrint('SecurityPreferences save error: $e');
      if (!mounted) return;
      setState(() => _biometricLock = !value);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not save this setting. Please try again.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    final accent = bs.isDark ? AppColors.primaryLight : AppColors.primary;
    return Scaffold(
        backgroundColor: bs.background,
        appBar: const BitSaveAppBar(title: 'Security'),
        body: Center(
          child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView(
                      padding: const EdgeInsets.all(AppSpacing.base),
                      children: [
                        SwitchListTile(
                          value: _biometricLock,
                          activeColor: accent,
                          contentPadding: EdgeInsets.zero,
                          title: Text('Biometric App Unlock',
                              style: AppTextStyles.bodyMedium(
                                  color: bs.textPrimary)),
                          subtitle: Text(
                            _biometricLock
                                ? 'Preference saved on this device. Not active yet — the app will not prompt for Face ID or fingerprint.'
                                : 'Face ID or fingerprint on this device only. Not active yet — saved as your preference for when app lock launches. Biometrics never leave your device.',
                            style:
                                AppTextStyles.caption(color: bs.textSecondary),
                          ),
                          onChanged: _setBiometricLock,
                        ),
                        Divider(color: bs.border.withValues(alpha: 0.6)),
                        SwitchListTile(
                          value: _twoFactorPrep,
                          activeColor: accent,
                          contentPadding: EdgeInsets.zero,
                          title: Text('Two-Factor Authentication (2FA)',
                              style: AppTextStyles.bodyMedium(
                                  color: bs.textPrimary)),
                          subtitle: Text(
                            'Awaiting backend 2FA endpoint support.',
                            style:
                                AppTextStyles.caption(color: bs.textSecondary),
                          ),
                          onChanged: null,
                        ),
                        const SizedBox(height: AppSpacing.base),
                        InkWell(
                          onTap: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Change password endpoint is awaiting backend support.',
                                ),
                              ),
                            );
                          },
                          child: Center(
                              child: ConstrainedBox(
                                  constraints:
                                      const BoxConstraints(maxWidth: 560),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 14),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text('Change Password',
                                            style: AppTextStyles.bodyMedium(
                                                color: bs.textPrimary)),
                                        Icon(Icons.chevron_right_rounded,
                                            color: bs.textMuted),
                                      ],
                                    ),
                                  ))),
                        ),
                      ],
                    )),
        ));
  }
}

class KycVerificationView extends StatelessWidget {
  const KycVerificationView({super.key});

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    final accent = bs.isDark ? AppColors.primaryLight : AppColors.primary;

    Widget row(IconData icon, String label, String sub, VoidCallback onTap) {
      return InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: bs.border.withValues(alpha: 0.6)),
            ),
          ),
          child: Row(
            children: [
              Icon(icon, color: accent, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label,
                        style: AppTextStyles.bodyMedium(color: bs.textPrimary)),
                    Text(sub,
                        style: AppTextStyles.caption(color: bs.textSecondary)),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: bs.textMuted),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: bs.background,
      appBar: const BitSaveAppBar(title: 'Identity Verification'),
      body: Center(
          child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.base),
                children: [
                  const BitSaveInfoBanner(
                    message:
                        'Complete phone and NIN verification when required by payment providers. Verification status is enforced by the backend.',
                    icon: Icons.verified_user_outlined,
                    color: AppColors.info,
                  ),
                  const SizedBox(height: AppSpacing.base),
                  row(
                    Icons.sms_outlined,
                    'Phone Number Verification (+234)',
                    'Verify via SMS OTP',
                    () => Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) => const PhoneVerificationView()),
                    ),
                  ),
                  row(
                    Icons.badge_outlined,
                    'NIN Verification',
                    'Submit 11-digit National ID',
                    () => Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) => const NinVerificationView()),
                    ),
                  ),
                ],
              ))),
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
      body: Center(
          child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Padding(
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
              ))),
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
  final NotificationsService _service = NotificationsService.instance;

  bool _txUpdates = true;
  bool _savingsReminders = true;
  bool _educationUpdates = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    await _service.load();
    if (!mounted) return;
    setState(() {
      _txUpdates = _service.preferences.transactionUpdates;
      _savingsReminders = _service.preferences.savingsReminders;
      _educationUpdates = _service.preferences.educationUpdates;
      _isLoading = false;
    });
  }

  Future<void> _setTransactionUpdates(bool value) async {
    setState(() => _txUpdates = value);
    await _service.updatePreferences(transactionUpdates: value);
  }

  Future<void> _setSavingsReminders(bool value) async {
    setState(() => _savingsReminders = value);
    await _service.updatePreferences(savingsReminders: value);
  }

  Future<void> _setEducationUpdates(bool value) async {
    setState(() => _educationUpdates = value);
    await _service.updatePreferences(educationUpdates: value);
  }

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    final accent = bs.isDark ? AppColors.primaryLight : AppColors.primary;
    return Scaffold(
      backgroundColor: bs.background,
      appBar: const BitSaveAppBar(title: 'Notifications'),
      body: Center(
          child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView(
                      padding: const EdgeInsets.all(AppSpacing.base),
                      children: [
                        SwitchListTile(
                          value: _txUpdates,
                          activeColor: accent,
                          contentPadding: EdgeInsets.zero,
                          title: Text('Transaction Updates',
                              style: AppTextStyles.bodyMedium(
                                  color: bs.textPrimary)),
                          subtitle: Text('Deposits, receives, and sends',
                              style: AppTextStyles.caption(
                                  color: bs.textSecondary)),
                          onChanged: _setTransactionUpdates,
                        ),
                        Divider(color: bs.border.withValues(alpha: 0.6)),
                        SwitchListTile(
                          value: _savingsReminders,
                          activeColor: accent,
                          contentPadding: EdgeInsets.zero,
                          title: Text('Savings Reminders',
                              style: AppTextStyles.bodyMedium(
                                  color: bs.textPrimary)),
                          subtitle: Text(
                              'Stay on track with your Bitcoin goals',
                              style: AppTextStyles.caption(
                                  color: bs.textSecondary)),
                          onChanged: _setSavingsReminders,
                        ),
                        Divider(color: bs.border.withValues(alpha: 0.6)),
                        SwitchListTile(
                          value: _educationUpdates,
                          activeColor: accent,
                          contentPadding: EdgeInsets.zero,
                          title: Text('Education & Product Updates',
                              style: AppTextStyles.bodyMedium(
                                  color: bs.textPrimary)),
                          subtitle: Text('Bitcoin tips and app announcements',
                              style: AppTextStyles.caption(
                                  color: bs.textSecondary)),
                          onChanged: _setEducationUpdates,
                        ),
                      ],
                    ))),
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

  Future<void> _sendSupportEmail(
    BuildContext context, {
    required String subject,
    required String intro,
  }) async {
    var version = 'unknown';
    try {
      final info = await PackageInfo.fromPlatform();
      version = '${info.version}+${info.buildNumber}';
    } catch (_) {
      // Version metadata is optional context; never block the email.
    }

    final body = '$intro\n\n'
        '---\n'
        'App version: $version\n'
        'Platform: ${Platform.operatingSystem} '
        '${Platform.operatingSystemVersion}\n\n'
        'Please do not include passwords, PINs or wallet recovery phrases.';

    final uri = Uri(
      scheme: 'mailto',
      path: AppConfig.supportEmail,
      queryParameters: {'subject': subject, 'body': body},
    );

    var launched = false;
    try {
      launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint('Could not open support email: $e');
    }

    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'No email app found. Write to ${AppConfig.supportEmail}.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;

    return Scaffold(
      backgroundColor: context.bsTheme.background,
      appBar: const BitSaveAppBar(title: 'Help & Support'),
      body: Center(
          child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.base),
                children: [
                  Text('Contact us',
                      style: AppTextStyles.heading3(color: bs.textPrimary)),
                  const SizedBox(height: AppSpacing.sm),
                  BitSaveCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        _SupportAction(
                          icon: Icons.mail_outline_rounded,
                          title: 'Contact Support',
                          subtitle: 'Email our team about your account',
                          onTap: () => _sendSupportEmail(
                            context,
                            subject: 'bitSave support request',
                            intro:
                                'Hi bitSave team,\n\nI need help with the following:',
                          ),
                        ),
                        Divider(
                          color: bs.border.withValues(alpha: 0.6),
                          height: 1,
                        ),
                        _SupportAction(
                          icon: Icons.bug_report_outlined,
                          title: 'Report an issue',
                          subtitle: 'Tell us what went wrong so we can fix it',
                          onTap: () => _sendSupportEmail(
                            context,
                            subject: 'bitSave issue report',
                            intro:
                                'Hi bitSave team,\n\nI found an issue:\n\nWhat happened:\n\nSteps to reproduce:',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text('Frequently Asked Questions',
                      style: AppTextStyles.heading3(color: bs.textPrimary)),
                  const SizedBox(height: AppSpacing.md),
                  ..._faqs.map(
                    (item) => Column(
                      children: [
                        ExpansionTile(
                          tilePadding:
                              const EdgeInsets.symmetric(horizontal: 4),
                          iconColor: bs.textSecondary,
                          collapsedIconColor: bs.textMuted,
                          title: Text(
                            item['q']!,
                            style:
                                AppTextStyles.bodyMedium(color: bs.textPrimary),
                          ),
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Text(
                                item['a']!,
                                style: AppTextStyles.caption(
                                    color: bs.textSecondary),
                              ),
                            ),
                          ],
                        ),
                        Divider(color: bs.border.withValues(alpha: 0.6)),
                      ],
                    ),
                  ),
                ],
              ))),
    );
  }
}

class _SupportAction extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _SupportAction({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    final accent = bs.isDark ? AppColors.primaryLight : AppColors.primary;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.base),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: accent, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.bodyMedium(color: bs.textPrimary)
                        .copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: AppTextStyles.caption(color: bs.textSecondary),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: bs.textMuted, size: 20),
          ],
        ),
      ),
    );
  }
}

class LegalAboutView extends StatelessWidget {
  const LegalAboutView({super.key});

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    Widget section(String title, String body) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: AppTextStyles.heading3(color: bs.textPrimary)),
            const SizedBox(height: 6),
            Text(body, style: AppTextStyles.caption(color: bs.textSecondary)),
          ],
        );
    Widget divider() =>
        Divider(color: bs.border.withValues(alpha: 0.6), height: 28);

    return Scaffold(
      backgroundColor: bs.background,
      appBar: const BitSaveAppBar(title: 'Legal, Risk & About'),
      body: Center(
          child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.base),
                children: [
                  section(
                    'Bitcoin Volatility Risk',
                    'Bitcoin prices fluctuate against Naira (NGN). Estimated Naira values are informational and not guaranteed.',
                  ),
                  divider(),
                  section(
                    'Custody & Key Responsibility',
                    'BitSave never collects or stores your private keys or seed phrases on backend servers.',
                  ),
                  divider(),
                  section(
                    'Fees & Providers',
                    'Applicable conversion and network fees are disclosed during quote review before confirmation.',
                  ),
                  divider(),
                  const BitSaveKeyValueRow(
                      label: 'App Version', value: '1.0.0+4'),
                ],
              ))),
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
      body: Center(
          child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Padding(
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
              ))),
    );
  }
}

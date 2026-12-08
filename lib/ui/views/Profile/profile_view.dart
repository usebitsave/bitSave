import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:stacked/stacked.dart';
import 'package:stacked_services/stacked_services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/app.locator.dart';
import '../../../app/app.logger.dart';
import '../../../app/app.router.dart';
import '../../../core/data/models/user_model.dart';
import '../../../core/utils/local_store_dir.dart';
import '../../../core/utils/local_stotage.dart';
import '../../../services/authentication_service.dart';
import '../../../services/theme_service.dart';
import '../../../state.dart';
import '../../common/app_theme.dart';
import '../../components/profile_picture.dart';
import '../auth/auth_view.dart';
import '../wallet/wallet_setup_view.dart';
import 'profile_sub_views.dart';

// ── ViewModel ────────────────────────────────────────────────────────────────
class ProfileViewModel extends BaseViewModel {
  final log = getLogger('ProfileViewModel');
  final _authService = locator<AuthenticationService>();
  final _snackbar = locator<SnackbarService>();
  final _navigation = locator<NavigationService>();

  String get userEmail =>
      _authService.apiProfile?.email ??
      _authService.currentUser?.email ??
      'Not set';

  String get displayName {
    final full = _authService.currentUser?.fullName.trim() ?? '';
    if (full.isNotEmpty) return full;
    final first = profile.value.firstName?.trim() ?? '';
    if (first.isNotEmpty) return first;
    final email = userEmail;
    return email.contains('@') ? email.split('@').first : 'BitSave Saver';
  }

  String? get avatarUrl => profile.value.picture?.url;

  bool get isVerified =>
      profile.value.status == UserStatus.ACTIVE ||
      profile.value.approvalStatus == ApprovalStatus.APPROVED;

  String get verificationLabel => isVerified ? 'Verified' : 'Pending';

  void copyEmail() {
    if (userEmail == 'Not set') return;
    Clipboard.setData(ClipboardData(text: userEmail));
    _snackbar.showSnackbar(
      message: 'Email copied to clipboard.',
      duration: const Duration(seconds: 2),
    );
  }

  Future<void> launchSupport() async {
    final uri = Uri.parse('mailto:support@bitsave.io');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      _snackbar.showSnackbar(message: 'Could not open mail app.');
    }
  }

  Future<void> launchPrivacyPolicy() async {
    final uri = Uri.parse('https://bitsave.io/privacy');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> launchTerms() async {
    final uri = Uri.parse('https://bitsave.io/terms');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> logout() async {
    setBusy(true);
    try {
      await _authService.logout();
      final ls = locator<LocalStorage>();
      await ls.delete(LocalStorageDir.authUser);
      await ls.delete(LocalStorageDir.authToken);
      profile.value = User();
      userLoggedIn.value = false;
      _navigation.clearStackAndShow(
        Routes.authView,
        arguments: const AuthViewArguments(authType: AuthType.login),
      );
    } catch (e) {
      _snackbar.showSnackbar(message: 'Logout failed. Try again.');
    } finally {
      setBusy(false);
    }
  }
}

// ── View ─────────────────────────────────────────────────────────────────────
class ProfileView extends StackedView<ProfileViewModel> {
  const ProfileView({super.key});

  @override
  ProfileViewModel viewModelBuilder(BuildContext context) => ProfileViewModel();

  void _push(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  Future<void> _confirmLogout(
      BuildContext context, ProfileViewModel viewModel) async {
    final bs = context.bsTheme;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log out of BitSave?'),
        content: Text(
          'You will need to sign in again to access your savings and wallet.',
          style: AppTextStyles.body(color: bs.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Log Out'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await viewModel.logout();
    }
  }

  @override
  Widget builder(
      BuildContext context, ProfileViewModel viewModel, Widget? child) {
    final bs = context.bsTheme;
    final accent = bs.isDark ? AppColors.primaryLight : AppColors.primary;
    final verifiedColor =
        viewModel.isVerified ? AppColors.success : AppColors.warning;

    return Scaffold(
      backgroundColor: bs.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 108),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Top Bar ──
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(
                        'Settings',
                        style: AppTextStyles.heading1(color: bs.textPrimary)
                            .copyWith(fontSize: 26),
                      ),
                      InkWell(
                        onTap: () =>
                            _push(context, const KycVerificationView()),
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: verifiedColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: verifiedColor.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                viewModel.isVerified
                                    ? Icons.verified_rounded
                                    : Icons.shield_outlined,
                                size: 14,
                                color: verifiedColor,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                viewModel.verificationLabel,
                                style:
                                    AppTextStyles.caption(color: verifiedColor)
                                        .copyWith(fontWeight: FontWeight.w700),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // ── Account Identity Card ──
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => _push(context, const PersonalInfoView()),
                      borderRadius: BorderRadius.circular(22),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: bs.surface,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: bs.border),
                          boxShadow: bs.isDark
                              ? null
                              : [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.04),
                                    blurRadius: 16,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                        ),
                        child: Row(
                          children: [
                            ProfilePicture(
                              size: 58,
                              fallbackLabel: viewModel.displayName,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    viewModel.displayName,
                                    style: AppTextStyles.heading3(
                                            color: bs.textPrimary)
                                        .copyWith(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w700,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 3),
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          viewModel.userEmail,
                                          style: AppTextStyles.caption(
                                              color: bs.textSecondary),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      if (viewModel.userEmail != 'Not set') ...[
                                        const SizedBox(width: 6),
                                        GestureDetector(
                                          onTap: viewModel.copyEmail,
                                          behavior: HitTestBehavior.opaque,
                                          child: Icon(
                                            Icons.copy_rounded,
                                            size: 13,
                                            color: bs.textMuted,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 11, vertical: 7),
                              decoration: BoxDecoration(
                                color: accent.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.edit_outlined,
                                      size: 14, color: accent),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Edit',
                                    style: AppTextStyles.caption(color: accent)
                                        .copyWith(fontWeight: FontWeight.w700),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 22),

                  // ── APPEARANCE & PREFERENCES ──
                  _sectionTitle(context, 'PREFERENCES'),
                  const SizedBox(height: 8),
                  const _AppearanceCard(),
                  const SizedBox(height: 10),
                  _SettingsCard(items: [
                    _SettingsItem(
                      icon: Icons.notifications_none_rounded,
                      label: 'Notifications',
                      subtitle: 'Transactions, goal reminders & alerts',
                      onTap: () => _push(
                        context,
                        const NotificationPreferencesView(),
                      ),
                    ),
                  ]),

                  const SizedBox(height: 20),

                  // ── ACCOUNT ──
                  _sectionTitle(context, 'ACCOUNT'),
                  const SizedBox(height: 8),
                  _SettingsCard(items: [
                    _SettingsItem(
                      icon: Icons.person_outline_rounded,
                      label: 'Personal Information',
                      subtitle: 'Name, photo & phone number',
                      onTap: () => _push(context, const PersonalInfoView()),
                    ),
                    _SettingsItem(
                      icon: Icons.verified_user_outlined,
                      label: 'Identity Verification',
                      subtitle: 'Phone OTP & NIN verification',
                      trailingBadge: viewModel.verificationLabel,
                      trailingBadgeColor: verifiedColor,
                      onTap: () => _push(context, const KycVerificationView()),
                    ),
                  ]),

                  const SizedBox(height: 20),

                  // ── SECURITY & WALLET ──
                  _sectionTitle(context, 'SECURITY & WALLET'),
                  const SizedBox(height: 8),
                  _SettingsCard(items: [
                    _SettingsItem(
                      icon: Icons.lock_outline_rounded,
                      label: 'Security & PIN',
                      subtitle: 'Biometrics, 2FA & password',
                      onTap: () => _push(context, const SecuritySettingsView()),
                    ),
                    _SettingsItem(
                      icon: Icons.backup_rounded,
                      label: 'Wallet & Recovery',
                      subtitle: 'Recovery guidance & node sync',
                      onTap: () => _push(context, const WalletRecoveryView()),
                    ),
                    _SettingsItem(
                      icon: Icons.account_balance_outlined,
                      label: 'Linked Bank Accounts',
                      subtitle: 'Manage Naira payout destinations',
                      onTap: () =>
                          _push(context, const LinkedBankAccountsView()),
                    ),
                  ]),

                  const SizedBox(height: 20),

                  // ── SUPPORT & LEGAL ──
                  _sectionTitle(context, 'SUPPORT & LEGAL'),
                  const SizedBox(height: 8),
                  _SettingsCard(items: [
                    _SettingsItem(
                      icon: Icons.help_outline_rounded,
                      label: 'Help & Support',
                      subtitle: 'FAQs and support channels',
                      onTap: () => _push(context, const HelpSupportView()),
                    ),
                    _SettingsItem(
                      icon: Icons.article_outlined,
                      label: 'Terms of Service',
                      subtitle: 'BitSave terms & user agreement',
                      onTap: viewModel.launchTerms,
                    ),
                    _SettingsItem(
                      icon: Icons.privacy_tip_outlined,
                      label: 'Privacy Policy',
                      subtitle: 'How we protect your data',
                      onTap: viewModel.launchPrivacyPolicy,
                    ),
                    _SettingsItem(
                      icon: Icons.info_outline_rounded,
                      label: 'Risk Disclosure & About',
                      subtitle: 'Bitcoin volatility, custody & app info',
                      onTap: () => _push(context, const LegalAboutView()),
                    ),
                  ]),

                  const SizedBox(height: 20),

                  // ── ACCOUNT ACTIONS ──
                  _sectionTitle(context, 'ACCOUNT ACTIONS'),
                  const SizedBox(height: 8),
                  _SettingsCard(items: [
                    _SettingsItem(
                      icon: Icons.logout_rounded,
                      label: viewModel.isBusy ? 'Logging out…' : 'Log Out',
                      subtitle: 'Sign out on this device',
                      iconColor: AppColors.error,
                      textColor: AppColors.error,
                      showTrailing: false,
                      onTap: viewModel.isBusy
                          ? () {}
                          : () => _confirmLogout(context, viewModel),
                    ),
                    _SettingsItem(
                      icon: Icons.person_off_outlined,
                      label: 'Close Account',
                      subtitle: 'Permanently delete your BitSave account',
                      iconColor: AppColors.error,
                      textColor: AppColors.error,
                      onTap: () => _push(context, const CloseAccountView()),
                    ),
                  ]),

                  const SizedBox(height: 22),
                  Center(
                    child: Text(
                      'BitSave v1.0.0',
                      style: AppTextStyles.caption(color: bs.textMuted),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(BuildContext context, String title) {
    final bs = context.bsTheme;
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        title,
        style: AppTextStyles.label(color: bs.textMuted).copyWith(
          fontSize: 11.5,
          letterSpacing: 0.9,
        ),
      ),
    );
  }
}

/// Unified Appearance segmented control inside a grouped card (Light / Dark / System).
class _AppearanceCard extends StatelessWidget {
  const _AppearanceCard();

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    final accent = bs.isDark ? AppColors.primaryLight : AppColors.primary;

    return ValueListenableBuilder<AppThemePreference>(
      valueListenable: ThemeService.instance.preference,
      builder: (context, current, _) {
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: bs.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: bs.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child:
                        Icon(Icons.palette_outlined, color: accent, size: 18),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Appearance',
                          style: AppTextStyles.bodyMedium(color: bs.textPrimary)
                              .copyWith(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          'Sync across onboarding, auth & tabs',
                          style: AppTextStyles.caption(color: bs.textMuted),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: bs.chipBackground,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      ThemeService.instance.preferenceLabel,
                      style: AppTextStyles.label(color: accent)
                          .copyWith(fontSize: 10.5),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: bs.background,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: bs.border),
                ),
                child: Row(
                  children: [
                    _AppearanceSegment(
                      icon: Icons.light_mode_rounded,
                      label: 'Light',
                      selected: current == AppThemePreference.light,
                      accent: accent,
                      onTap: () => ThemeService.instance
                          .setPreference(AppThemePreference.light),
                    ),
                    const SizedBox(width: 4),
                    _AppearanceSegment(
                      icon: Icons.dark_mode_rounded,
                      label: 'Dark',
                      selected: current == AppThemePreference.dark,
                      accent: accent,
                      onTap: () => ThemeService.instance
                          .setPreference(AppThemePreference.dark),
                    ),
                    const SizedBox(width: 4),
                    _AppearanceSegment(
                      icon: Icons.brightness_auto_rounded,
                      label: 'System',
                      selected: current == AppThemePreference.system,
                      accent: accent,
                      onTap: () => ThemeService.instance
                          .setPreference(AppThemePreference.system),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _AppearanceSegment extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  const _AppearanceSegment({
    required this.icon,
    required this.label,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
            decoration: BoxDecoration(
              color: selected ? accent : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 15,
                  color: selected ? Colors.white : bs.textSecondary,
                ),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.caption(
                      color: selected ? Colors.white : bs.textSecondary,
                    ).copyWith(
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Grouped Settings Card ────────────────────────────────────────────────────
class _SettingsCard extends StatelessWidget {
  final List<_SettingsItem> items;
  const _SettingsCard({required this.items});

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    final defaultAccent =
        bs.isDark ? AppColors.primaryLight : AppColors.primary;

    return Container(
      decoration: BoxDecoration(
        color: bs.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: bs.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: List.generate(items.length, (i) {
          final item = items[i];
          final iconCol = item.iconColor ?? defaultAccent;
          final labelCol = item.textColor ?? bs.textPrimary;

          return Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: item.onTap,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: iconCol.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(item.icon, color: iconCol, size: 18),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.label,
                            style: AppTextStyles.bodyMedium(color: labelCol)
                                .copyWith(fontWeight: FontWeight.w600),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (item.subtitle != null) ...[
                            const SizedBox(height: 1),
                            Text(
                              item.subtitle!,
                              style: AppTextStyles.caption(color: bs.textMuted),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (item.trailingBadge != null) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: (item.trailingBadgeColor ?? defaultAccent)
                              .withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          item.trailingBadge!,
                          style: AppTextStyles.label(
                            color: item.trailingBadgeColor ?? defaultAccent,
                          ).copyWith(fontSize: 10.5),
                        ),
                      ),
                    ],
                    if (item.showTrailing) ...[
                      const SizedBox(width: 8),
                      Icon(Icons.chevron_right_rounded,
                          color: bs.textMuted, size: 20),
                    ],
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _SettingsItem {
  final IconData icon;
  final String label;
  final String? subtitle;
  final Color? iconColor;
  final Color? textColor;
  final String? trailingBadge;
  final Color? trailingBadgeColor;
  final bool showTrailing;
  final VoidCallback onTap;

  const _SettingsItem({
    required this.icon,
    required this.label,
    this.subtitle,
    this.iconColor,
    this.textColor,
    this.trailingBadge,
    this.trailingBadgeColor,
    this.showTrailing = true,
    required this.onTap,
  });
}

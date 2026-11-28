import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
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

  String get verificationLabel =>
      isVerified ? 'Verified' : 'Pending Verification';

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

  @override
  Widget builder(
      BuildContext context, ProfileViewModel viewModel, Widget? child) {
    final bs = context.bsTheme;
    final accent = bs.isDark ? AppColors.primaryLight : AppColors.primary;

    return Scaffold(
      backgroundColor: bs.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 115),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Profile',
                style: AppTextStyles.heading1(color: bs.textPrimary)
                    .copyWith(fontSize: 24),
              ),
              const SizedBox(height: 16),

              // ── Profile Header (tap anywhere to edit) ──
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const PersonalInfoView(),
                    ),
                  ),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: bs.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: bs.border),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.14),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: accent.withValues(alpha: 0.35),
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: (viewModel.avatarUrl != null &&
                                  viewModel.avatarUrl!.isNotEmpty)
                              ? Image.network(
                                  viewModel.avatarUrl!,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => _InitialAvatar(
                                    name: viewModel.displayName,
                                    accent: accent,
                                  ),
                                )
                              : _InitialAvatar(
                                  name: viewModel.displayName,
                                  accent: accent,
                                ),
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
                                        fontWeight: FontWeight.w700),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                viewModel.userEmail,
                                style: AppTextStyles.caption(
                                    color: bs.textSecondary),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(10),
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

              const SizedBox(height: 20),

              // ── ACCOUNT ──
              _sectionTitle(context, 'ACCOUNT'),
              const SizedBox(height: 8),
              _SettingsCard(items: [
                _SettingsItem(
                  icon: Icons.verified_user_outlined,
                  label: 'Identity Verification',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => const KycVerificationView()),
                  ),
                ),
              ]),

              const SizedBox(height: 18),

              // ── SECURITY & WALLET ──
              _sectionTitle(context, 'SECURITY & WALLET'),
              const SizedBox(height: 8),
              _SettingsCard(items: [
                _SettingsItem(
                  icon: Icons.lock_outline_rounded,
                  label: 'Security',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => const SecuritySettingsView()),
                  ),
                ),
                _SettingsItem(
                  icon: Icons.backup_rounded,
                  label: 'Wallet & Recovery',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => const WalletRecoveryView()),
                  ),
                ),
                _SettingsItem(
                  icon: Icons.account_balance_outlined,
                  label: 'Linked Bank Accounts',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => const LinkedBankAccountsView()),
                  ),
                ),
              ]),

              const SizedBox(height: 18),

              // ── PREFERENCES ──
              _sectionTitle(context, 'PREFERENCES'),
              const SizedBox(height: 8),
              const _AppearanceCard(),
              const SizedBox(height: 10),
              _SettingsCard(items: [
                _SettingsItem(
                  icon: Icons.notifications_none_rounded,
                  label: 'Notifications',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => const NotificationPreferencesView()),
                  ),
                ),
              ]),

              const SizedBox(height: 18),

              // ── SUPPORT ──
              _sectionTitle(context, 'SUPPORT'),
              const SizedBox(height: 8),
              _SettingsCard(items: [
                _SettingsItem(
                  icon: Icons.help_outline_rounded,
                  label: 'Help & Support',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const HelpSupportView()),
                  ),
                ),
              ]),

              const SizedBox(height: 18),

              // ── LEGAL ──
              _sectionTitle(context, 'LEGAL'),
              const SizedBox(height: 8),
              _SettingsCard(items: [
                _SettingsItem(
                  icon: Icons.article_outlined,
                  label: 'Terms',
                  onTap: viewModel.launchTerms,
                ),
                _SettingsItem(
                  icon: Icons.privacy_tip_outlined,
                  label: 'Privacy',
                  onTap: viewModel.launchPrivacyPolicy,
                ),
                _SettingsItem(
                  icon: Icons.info_outline_rounded,
                  label: 'About BitSave',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const LegalAboutView()),
                  ),
                ),
              ]),

              const SizedBox(height: 18),

              // ── ACCOUNT ACTIONS ──
              _sectionTitle(context, 'ACCOUNT ACTIONS'),
              const SizedBox(height: 8),
              _SettingsCard(items: [
                _SettingsItem(
                  icon: Icons.logout_rounded,
                  label: viewModel.isBusy ? 'Logging out...' : 'Log Out',
                  iconColor: AppColors.error,
                  textColor: AppColors.error,
                  onTap: viewModel.isBusy ? () {} : viewModel.logout,
                ),
                _SettingsItem(
                  icon: Icons.person_off_outlined,
                  label: 'Close Account',
                  iconColor: AppColors.error,
                  textColor: AppColors.error,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const CloseAccountView()),
                  ),
                ),
              ]),

              const SizedBox(height: 18),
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
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _InitialAvatar extends StatelessWidget {
  final String name;
  final Color accent;
  const _InitialAvatar({required this.name, required this.accent});

  @override
  Widget build(BuildContext context) {
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'B';
    return Center(
      child: Text(
        initial,
        style: GoogleFonts.redHatDisplay(
          color: accent,
          fontSize: 23,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Inline Appearance selector directly under PREFERENCES (Light / Dark / System).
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
            borderRadius: BorderRadius.circular(16),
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
                    child: Icon(Icons.palette_outlined,
                        color: accent, size: 18),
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
                          ThemeService.instance.preferenceLabel,
                          style: AppTextStyles.caption(color: bs.textMuted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _AppearanceChip(
                    icon: Icons.light_mode_rounded,
                    label: 'Light',
                    selected: current == AppThemePreference.light,
                    accent: accent,
                    onTap: () => ThemeService.instance
                        .setPreference(AppThemePreference.light),
                  ),
                  const SizedBox(width: 8),
                  _AppearanceChip(
                    icon: Icons.dark_mode_rounded,
                    label: 'Dark',
                    selected: current == AppThemePreference.dark,
                    accent: accent,
                    onTap: () => ThemeService.instance
                        .setPreference(AppThemePreference.dark),
                  ),
                  const SizedBox(width: 8),
                  _AppearanceChip(
                    icon: Icons.brightness_auto_rounded,
                    label: 'System',
                    selected: current == AppThemePreference.system,
                    accent: accent,
                    onTap: () => ThemeService.instance
                        .setPreference(AppThemePreference.system),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _AppearanceChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  const _AppearanceChip({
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
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          decoration: BoxDecoration(
            color: selected
                ? accent.withValues(alpha: 0.14)
                : bs.surfaceElevated,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? accent : bs.border,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 15,
                color: selected ? accent : bs.textSecondary,
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: AppTextStyles.caption(
                  color: selected ? accent : bs.textSecondary,
                ).copyWith(
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Settings Card ─────────────────────────────────────────────────────────────
class _SettingsCard extends StatelessWidget {
  final List<_SettingsItem> items;
  const _SettingsCard({required this.items});

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    final defaultAccent = bs.isDark ? AppColors.primaryLight : AppColors.primary;

    return Container(
      decoration: BoxDecoration(
        color: bs.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: bs.border),
      ),
      child: Column(
        children: List.generate(items.length, (i) {
          final item = items[i];
          final iconCol = item.iconColor ?? defaultAccent;
          final labelCol = item.textColor ?? bs.textPrimary;

          return Column(
            children: [
              ListTile(
                leading: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: iconCol.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(item.icon, color: iconCol, size: 18),
                ),
                title: Text(
                  item.label,
                  style: AppTextStyles.bodyMedium(color: labelCol)
                      .copyWith(fontWeight: FontWeight.w600),
                ),
                subtitle: item.sublabel != null
                    ? Text(
                        item.sublabel!,
                        style: AppTextStyles.caption(color: bs.textMuted),
                      )
                    : null,
                trailing: Icon(Icons.arrow_forward_ios_rounded,
                    color: bs.textMuted, size: 14),
                onTap: item.onTap,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
              ),
              if (i < items.length - 1)
                Divider(
                  color: bs.border,
                  height: 1,
                  indent: 64,
                ),
            ],
          );
        }),
      ),
    );
  }
}

class _SettingsItem {
  final IconData icon;
  final String label;
  final String? sublabel;
  final Color? iconColor;
  final Color? textColor;
  final VoidCallback onTap;

  const _SettingsItem({
    required this.icon,
    required this.label,
    this.sublabel,
    this.iconColor,
    this.textColor,
    required this.onTap,
  });
}

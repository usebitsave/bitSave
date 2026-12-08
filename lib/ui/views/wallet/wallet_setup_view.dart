import 'package:flutter/material.dart';
import '../../../app/app.locator.dart';
import '../../../services/breez_wallet_service.dart';
import '../../common/app_theme.dart';
import '../../components/bitsave_components.dart';

/// Wallet Setup Introduction, Connect Progress, and Recovery Guidance.
class WalletSetupView extends StatefulWidget {
  const WalletSetupView({super.key});

  @override
  State<WalletSetupView> createState() => _WalletSetupViewState();
}

class _WalletSetupViewState extends State<WalletSetupView> {
  final _breezService = locator<BreezWalletService>();
  bool _isConnecting = false;
  String? _statusMessage;

  Future<void> _connectWallet() async {
    setState(() {
      _isConnecting = true;
      _statusMessage = null;
    });
    final ok = await _breezService.initializeWallet();
    if (!mounted) return;
    setState(() {
      _isConnecting = false;
      _statusMessage = ok
          ? 'Wallet SDK initialized successfully.'
          : 'Native Breez SDK is not linked in this build yet. Wallet creation cannot be completed until the Breez SDK binary is restored.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    final accent = bs.isDark ? AppColors.primaryLight : AppColors.primary;
    return Scaffold(
      backgroundColor: bs.background,
      appBar: const BitSaveAppBar(title: 'Bitcoin Wallet Setup'),
      body: Center(
          child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.base),
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.account_balance_wallet_rounded,
                      color: accent,
                      size: 26,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text('What is a Bitcoin Wallet?',
                      style: AppTextStyles.heading2(color: bs.textPrimary)),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'A Bitcoin wallet stores the cryptographic keys that allow you to receive and send Bitcoin on the Bitcoin and Lightning networks.',
                    style: AppTextStyles.body(color: bs.textSecondary),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text('How Your BitSave Wallet Works',
                      style: AppTextStyles.heading3(color: bs.textPrimary)),
                  const SizedBox(height: AppSpacing.sm),
                  const _InfoBullet(
                    title: 'Key Responsibility & Custody',
                    body:
                        'BitSave integrates with Breez SDK for Lightning & Bitcoin operations. Private keys and recovery material are never sent to the BitSave backend.',
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const _InfoBullet(
                    title: 'Why Recovery Matters',
                    body:
                        'If you lose access to your phone or reinstall the app, your approved wallet backup is the only way to restore access to your Bitcoin balance.',
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (_statusMessage != null) ...[
                    BitSaveInfoBanner(
                      message: _statusMessage!,
                      icon: _breezService.isSdkLinked
                          ? Icons.check_circle_outline
                          : Icons.info_outline_rounded,
                      color: _breezService.isSdkLinked
                          ? AppColors.success
                          : AppColors.warning,
                    ),
                    const SizedBox(height: AppSpacing.base),
                  ],
                  BitSavePrimaryButton(
                    label: _isConnecting
                        ? 'Connecting Wallet...'
                        : 'Connect Wallet SDK',
                    isLoading: _isConnecting,
                    onPressed: _connectWallet,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  BitSaveSecondaryButton(
                    label: 'Open Wallet Recovery & Backup',
                    icon: Icons.security_rounded,
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) => const WalletRecoveryView()),
                    ),
                  ),
                ],
              ))),
    );
  }
}

class _InfoBullet extends StatelessWidget {
  final String title;
  final String body;
  const _InfoBullet({required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: AppTextStyles.bodyMedium(color: bs.textPrimary)
                .copyWith(fontWeight: FontWeight.w600)),
        const SizedBox(height: 4),
        Text(body, style: AppTextStyles.caption(color: bs.textSecondary)),
      ],
    );
  }
}

/// Wallet Backup & Recovery Screen.
class WalletRecoveryView extends StatelessWidget {
  const WalletRecoveryView({super.key});

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    final breez = locator<BreezWalletService>();

    return Scaffold(
      backgroundColor: bs.background,
      appBar: const BitSaveAppBar(title: 'Wallet Backup & Recovery'),
      body: Center(
          child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.base),
                children: [
                  BitSaveInfoBanner(
                    message: breez.isSdkLinked
                        ? 'Your Breez SDK wallet is active. Follow SDK backup steps to protect your funds.'
                        : 'Breez SDK is not linked in this build. Seed phrase generation and recovery are disabled until the SDK is connected so no unverified recovery material is shown.',
                    icon: Icons.shield_outlined,
                    color: breez.isSdkLinked
                        ? AppColors.success
                        : AppColors.warning,
                  ),
                  const SizedBox(height: AppSpacing.base),
                  Text('Wallet Details',
                      style: AppTextStyles.heading3(color: bs.textPrimary)),
                  const SizedBox(height: AppSpacing.sm),
                  BitSaveKeyValueRow(
                    label: 'Wallet Provider',
                    value: breez.isSdkLinked
                        ? 'Breez SDK'
                        : 'Breez SDK (coming soon)',
                  ),
                  BitSaveKeyValueRow(
                    label: 'Public Wallet ID',
                    value: breez.publicWalletId ?? 'Not provisioned yet',
                  ),
                  const BitSaveKeyValueRow(
                    label: 'Supported Networks',
                    value: 'Lightning, Bitcoin On-chain',
                  ),
                  BitSaveKeyValueRow(
                    label: 'Backup Status',
                    value: breez.isBackedUp ? 'Reviewed' : 'Not Backed Up',
                    valueColor: breez.isBackedUp
                        ? AppColors.success
                        : AppColors.warning,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text('Security Rules',
                      style: AppTextStyles.heading3(color: bs.textPrimary)),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    '• BitSave never stores your recovery phrase on our servers.\n'
                    '• Never share your recovery phrase with anyone, including support.\n'
                    '• Store backups offline in a safe place.',
                    style: AppTextStyles.body(color: bs.textSecondary),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  BitSavePrimaryButton(
                    label: 'Acknowledge Recovery Guidance',
                    onPressed: () {
                      breez.markBackupReviewed();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text('Recovery guidance acknowledged')),
                      );
                      Navigator.of(context).pop();
                    },
                  ),
                ],
              ))),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../common/app_theme.dart';
import '../../components/bitsave_components.dart';
import '../buy/buy_bitcoin_flow_view.dart';
import '../wallet/receive_bitcoin_view.dart';

/// SCR-Deposit Currency Selection: NGN, USD, BTC, SATS.
class DepositCurrencyView extends StatelessWidget {
  const DepositCurrencyView({super.key});

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    final accent = bs.isDark ? AppColors.primaryLight : AppColors.primary;

    return Scaffold(
      backgroundColor: bs.background,
      appBar: const BitSaveAppBar(title: 'Deposit'),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.base),
        children: [
          Text(
            'Choose a currency',
            style: AppTextStyles.heading2(color: bs.textPrimary),
          ),
          const SizedBox(height: 4),
          Text(
            'Select how you want to fund your BitSave savings.',
            style: AppTextStyles.body(color: bs.textSecondary),
          ),
          const SizedBox(height: AppSpacing.lg),
          _CurrencyOptionCard(
            symbol: '₦',
            code: 'NGN',
            title: 'Nigerian Naira',
            subtitle: 'Fund via bank transfer and convert into Bitcoin.',
            accentColor: accent,
            badge: 'Available',
            badgeColor: AppColors.success,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const BuyBitcoinFlowView()),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _CurrencyOptionCard(
            symbol: '\$',
            code: 'USD',
            title: 'US Dollar',
            subtitle: 'International USD funding options.',
            accentColor: AppColors.info,
            badge: 'Unavailable',
            badgeColor: AppColors.warning,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const UsdDepositView()),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _CurrencyOptionCard(
            symbol: '₿',
            code: 'BTC',
            title: 'Bitcoin',
            subtitle: 'Receive BTC over Lightning or Bitcoin On-chain.',
            accentColor: AppColors.bitcoinOrange,
            badge: 'Wallet',
            badgeColor: AppColors.bitcoinOrange,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const ReceiveBitcoinView(initialSatsMode: false),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _CurrencyOptionCard(
            symbol: '丰',
            code: 'SATS',
            title: 'Satoshis',
            subtitle: 'Request and receive Bitcoin denominated in sats.',
            accentColor: AppColors.primaryLight,
            badge: 'Wallet',
            badgeColor: AppColors.primaryLight,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const ReceiveBitcoinView(initialSatsMode: true),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CurrencyOptionCard extends StatelessWidget {
  final String symbol;
  final String code;
  final String title;
  final String subtitle;
  final Color accentColor;
  final String badge;
  final Color badgeColor;
  final VoidCallback onTap;

  const _CurrencyOptionCard({
    required this.symbol,
    required this.code,
    required this.title,
    required this.subtitle,
    required this.accentColor,
    required this.badge,
    required this.badgeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    return BitSaveCard(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(
              child: Text(
                symbol,
                style: GoogleFonts.redHatDisplay(
                  color: accentColor,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      '$title ($code)',
                      style: AppTextStyles.heading3(color: bs.textPrimary)
                          .copyWith(fontSize: 15),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: badgeColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        badge,
                        style: AppTextStyles.label(color: badgeColor)
                            .copyWith(fontSize: 10),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: AppTextStyles.caption(color: bs.textSecondary),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: bs.textMuted),
        ],
      ),
    );
  }
}

/// Separate USD Deposit screen communicating actual provider/backend status.
class UsdDepositView extends StatelessWidget {
  const UsdDepositView({super.key});

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    return Scaffold(
      backgroundColor: bs.background,
      appBar: const BitSaveAppBar(title: 'Deposit USD'),
      body: Padding(
        padding: const EdgeInsets.all(AppSpacing.base),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            BitSaveStatePlaceholder(
              icon: Icons.attach_money_rounded,
              iconColor: AppColors.warning,
              title: 'USD Funding Unavailable',
              subtitle:
                  'USD deposits are not yet supported by our active payment providers. Nigerian Naira virtual accounts only accept NGN transfers.',
              actionLabel: 'Deposit NGN Instead',
              onAction: () => Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (_) => const BuyBitcoinFlowView()),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            BitSaveSecondaryButton(
              label: 'Back to Deposit Options',
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}

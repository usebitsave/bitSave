import 'package:flutter/material.dart';

import '../../common/app_theme.dart';
import '../../components/bitsave_components.dart';
import '../buy/buy_bitcoin_flow_view.dart';
import '../wallet/receive_bitcoin_view.dart';

/// Deposit entry point: pick how to fund your BitSave savings.
///
/// Per the backend API spec: Naira funding goes through
/// `POST /quotes` → `POST /transactions` (NGN only); USD funding is not
/// supported by the active providers yet; BTC/SATS use the wallet receive
/// flow (Lightning / on-chain).
class DepositCurrencyView extends StatelessWidget {
  const DepositCurrencyView({super.key});

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    final accent = bs.isDark ? AppColors.primaryLight : AppColors.primary;

    Widget currencyRow({
      required String symbol,
      required String title,
      required String subtitle,
      required VoidCallback onTap,
    }) {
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
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Center(
                  child: Text(
                    symbol,
                    style: TextStyle(
                      color: accent,
                      fontSize: 20,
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
              Icon(Icons.chevron_right_rounded, color: bs.textMuted),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: bs.background,
      appBar: const BitSaveAppBar(title: 'Deposit'),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.base),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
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
                  currencyRow(
                    symbol: '₦',
                    title: 'Nigerian Naira (NGN)',
                    subtitle:
                        'Fund via bank transfer and convert into Bitcoin.',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) => const BuyBitcoinFlowView()),
                    ),
                  ),
                  currencyRow(
                    symbol: '\$',
                    title: 'US Dollar (USD)',
                    subtitle: 'Not yet available — NGN deposits only for now.',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const UsdDepositView()),
                    ),
                  ),
                  currencyRow(
                    symbol: '₿',
                    title: 'Bitcoin (BTC)',
                    subtitle: 'Receive BTC over Lightning or Bitcoin On-chain.',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            const ReceiveBitcoinView(initialSatsMode: false),
                      ),
                    ),
                  ),
                  currencyRow(
                    symbol: '丰',
                    title: 'Satoshis (SATS)',
                    subtitle:
                        'Request and receive Bitcoin denominated in sats.',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            const ReceiveBitcoinView(initialSatsMode: true),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// USD deposits are not supported by the active payment providers (the
/// backend quote/deposit contract is NGN-only per API-SPEC §5–6), so this
/// screen honestly explains that and offers the NGN path instead.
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
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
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
                    MaterialPageRoute(
                        builder: (_) => const BuyBitcoinFlowView()),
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
        ),
      ),
    );
  }
}

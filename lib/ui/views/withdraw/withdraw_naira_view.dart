import 'package:flutter/material.dart';
import '../../../app/app.locator.dart';
import '../../../services/bitcoin_price_service.dart';
import '../../../services/breez_wallet_service.dart';
import '../../common/app_theme.dart';
import '../../components/bitsave_components.dart';

/// BTC-to-NGN Sell & Bank Withdrawal Flow.
/// Prepared cleanly for MavaPay / backend payout integration.
class WithdrawNairaView extends StatefulWidget {
  const WithdrawNairaView({super.key});

  @override
  State<WithdrawNairaView> createState() => _WithdrawNairaViewState();
}

enum _WithdrawStep { amount, quote, bankAccount, confirm, status }

class _WithdrawNairaViewState extends State<WithdrawNairaView> {
  final _breezService = locator<BreezWalletService>();
  final _priceService = locator<BitcoinPriceService>();

  final _satsController = TextEditingController();
  final _accountNumberController = TextEditingController();
  final _bankNameController = TextEditingController();

  _WithdrawStep _step = _WithdrawStep.amount;

  /// Backend/provider sell-and-payout endpoint is not yet active.
  bool get _isProviderAvailable => false;

  @override
  void dispose() {
    _satsController.dispose();
    _accountNumberController.dispose();
    _bankNameController.dispose();
    super.dispose();
  }

  int get _sats => int.tryParse(_satsController.text.trim()) ?? 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.bsTheme.background,
      appBar: BitSaveAppBar(
        title: 'Withdraw Naira',
        onBack: () {
          if (_step.index > 0 && _step != _WithdrawStep.status) {
            setState(() => _step = _WithdrawStep.values[_step.index - 1]);
          } else {
            Navigator.of(context).pop();
          }
        },
      ),
      // Cap width so the flow stays balanced on large screens.
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.base),
            children: [
              if (!_isProviderAvailable) ...[
                const BitSaveInfoBanner(
                  message:
                      'BTC-to-Naira withdrawals are not available yet. You can preview the flow below — payouts are disabled until the provider is live.',
                  icon: Icons.info_outline_rounded,
                  color: AppColors.warning,
                ),
                const SizedBox(height: AppSpacing.base),
              ],
              switch (_step) {
                _WithdrawStep.amount => _buildAmountStep(),
                _WithdrawStep.quote => _buildQuoteStep(),
                _WithdrawStep.bankAccount => _buildBankStep(),
                _WithdrawStep.confirm => _buildConfirmStep(),
                _WithdrawStep.status => _buildStatusStep(),
              },
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAmountStep() {
    final avail = _breezService.confirmedSats;
    final hasRate = _priceService.btcPriceNgn.value > 0;
    final estNgn = hasRate ? _priceService.satsToNgn(_sats) : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Available Bitcoin',
                style: AppTextStyles.caption(
                    color: context.bsTheme.textSecondary)),
            Text(
              BitSaveFormatters.formatSats(avail),
              style:
                  AppTextStyles.bodyMedium(color: context.bsTheme.textPrimary)
                      .copyWith(fontWeight: FontWeight.w600),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.base),
        BitSaveInputField(
          controller: _satsController,
          label: 'Bitcoin to Sell (sats)',
          hint: 'e.g. 25000',
          keyboardType: TextInputType.number,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          estNgn != null
              ? 'Estimated Naira proceeds: ${BitSaveFormatters.formatNgn(estNgn, estimated: true)}'
              : 'Estimated Naira proceeds: Exchange rate unavailable',
          style: AppTextStyles.caption(color: context.bsTheme.textMuted),
        ),
        const SizedBox(height: AppSpacing.xl),
        BitSavePrimaryButton(
          label: 'Review Sell Quote',
          onPressed: _sats > 0
              ? () => setState(() => _step = _WithdrawStep.quote)
              : null,
        ),
      ],
    );
  }

  Widget _buildQuoteStep() {
    final estNgn = _priceService.satsToNgn(_sats);
    return Column(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Sell Quote Review',
                style:
                    AppTextStyles.heading3(color: context.bsTheme.textPrimary)),
            const SizedBox(height: AppSpacing.md),
            BitSaveKeyValueRow(
                label: 'Sats to Sell',
                value: BitSaveFormatters.formatSats(_sats)),
            BitSaveKeyValueRow(
                label: 'Estimated Proceeds',
                value: BitSaveFormatters.formatNgn(estNgn, estimated: true)),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        BitSavePrimaryButton(
          label: 'Select Bank Account',
          onPressed: () => setState(() => _step = _WithdrawStep.bankAccount),
        ),
      ],
    );
  }

  Widget _buildBankStep() {
    return Column(
      children: [
        BitSaveInputField(
          controller: _bankNameController,
          label: 'Bank Name',
          hint: 'Select bank',
        ),
        const SizedBox(height: AppSpacing.md),
        BitSaveInputField(
          controller: _accountNumberController,
          label: 'Account Number (10 digits)',
          hint: '0123456789',
          keyboardType: TextInputType.number,
        ),
        const SizedBox(height: AppSpacing.lg),
        BitSavePrimaryButton(
          label: 'Continue to Confirmation',
          onPressed: () {
            final bank = _bankNameController.text.trim();
            final acct = _accountNumberController.text.trim();
            if (bank.isEmpty || !RegExp(r'^\d{10}$').hasMatch(acct)) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                      'Enter your bank name and a 10-digit account number.'),
                ),
              );
              return;
            }
            setState(() => _step = _WithdrawStep.confirm);
          },
        ),
      ],
    );
  }

  Widget _buildConfirmStep() {
    final acct = _accountNumberController.text.trim();
    return Column(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Withdrawal Summary',
                style:
                    AppTextStyles.heading3(color: context.bsTheme.textPrimary)),
            const SizedBox(height: AppSpacing.md),
            BitSaveKeyValueRow(
                label: 'Amount to Sell',
                value: BitSaveFormatters.formatSats(_sats)),
            BitSaveKeyValueRow(
                label: 'Bank',
                value: _bankNameController.text.trim().isEmpty
                    ? 'Not entered'
                    : _bankNameController.text.trim()),
            BitSaveKeyValueRow(
              label: 'Account',
              value: acct.isEmpty
                  ? 'Not entered'
                  : BitSaveFormatters.maskAccountNumber(acct),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        BitSavePrimaryButton(
          label: _isProviderAvailable
              ? 'Confirm Withdrawal'
              : 'Provider Unavailable (Coming Soon)',
          onPressed: _isProviderAvailable
              ? () => setState(() => _step = _WithdrawStep.status)
              : null,
        ),
      ],
    );
  }

  Widget _buildStatusStep() {
    return BitSaveStatePlaceholder(
      icon: Icons.account_balance_rounded,
      title: 'Withdrawal Unavailable',
      subtitle: 'Payout provider is not yet enabled.',
      actionLabel: 'Back',
      onAction: () => Navigator.of(context).pop(),
    );
  }
}

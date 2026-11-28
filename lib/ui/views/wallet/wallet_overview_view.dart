import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../app/app.locator.dart';
import '../../../core/data/models/api_models.dart';
import '../../../services/bitcoin_price_service.dart';
import '../../../services/breez_wallet_service.dart';
import '../../../services/wallet_service.dart';
import '../../common/app_theme.dart';
import '../../components/bitsave_components.dart';
import '../activity/transaction_detail_view.dart';
import '../deposit/deposit_currency_view.dart';
import 'receive_bitcoin_view.dart';
import 'wallet_setup_view.dart';

class WalletOverviewView extends StatefulWidget {
  const WalletOverviewView({super.key});

  @override
  State<WalletOverviewView> createState() => _WalletOverviewViewState();
}

class _WalletOverviewViewState extends State<WalletOverviewView> {
  final _walletService = locator<WalletService>();
  final _priceService = locator<BitcoinPriceService>();
  final _breezService = locator<BreezWalletService>();

  bool _isLoading = true;
  bool _hideBalance = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      await Future.wait([
        _walletService.fetchWallet(),
        _walletService.fetchTransactions(),
        _priceService.fetchPrice(),
      ]);
    } catch (_) {
      _error = 'Unable to refresh wallet details. Pull down to retry.';
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    final wallet = _walletService.wallet;
    final confirmedSats = _breezService.confirmedSats;
    final hasRate = _priceService.btcPriceNgn.value > 0;
    final estimatedNgn = hasRate ? _priceService.satsToNgn(confirmedSats) : null;
    final txs = _walletService.transactions.take(5).toList();

    return Scaffold(
      backgroundColor: bs.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadData,
          color: bs.isDark ? AppColors.primaryLight : AppColors.primary,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Wallet',
                      style: AppTextStyles.heading1(color: bs.textPrimary)),
                  IconButton(
                    icon: Icon(
                      _hideBalance
                          ? Icons.visibility_off_rounded
                          : Icons.visibility_rounded,
                      color: bs.textSecondary,
                    ),
                    tooltip: _hideBalance ? 'Show balance' : 'Hide balance',
                    onPressed: () =>
                        setState(() => _hideBalance = !_hideBalance),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              if (_error != null) ...[
                BitSaveInfoBanner(
                  message: _error!,
                  icon: Icons.warning_amber_rounded,
                  color: AppColors.error,
                  actionLabel: 'Retry',
                  onAction: _loadData,
                ),
                const SizedBox(height: AppSpacing.base),
              ],

              // Main Wallet Balance Card
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.primary, Color(0xFF23165B)],
                  ),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: Colors.white12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Confirmed Spendable Balance',
                          style: AppTextStyles.caption(color: Colors.white70),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.black26,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _breezService.isSdkLinked
                                    ? Icons.check_circle_rounded
                                    : Icons.sync_problem_rounded,
                                size: 13,
                                color: _breezService.isSdkLinked
                                    ? AppColors.success
                                    : AppColors.warning,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                _breezService.isSdkLinked ? 'Ready' : 'SDK Pending',
                                style: AppTextStyles.label(color: Colors.white),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (_isLoading && wallet == null)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: LinearProgressIndicator(
                          color: AppColors.primaryLight,
                          backgroundColor: Colors.white12,
                        ),
                      )
                    else ...[
                      Text(
                        _hideBalance
                            ? '•••••••• BTC'
                            : BitSaveFormatters.formatBtcFromSats(confirmedSats),
                        style: AppTextStyles.heading1(color: Colors.white)
                            .copyWith(fontSize: 28),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _hideBalance
                            ? '•••••• sats'
                            : BitSaveFormatters.formatSats(confirmedSats),
                        style: AppTextStyles.bodyMedium(color: AppColors.bitcoinOrange),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _hideBalance
                            ? 'Estimated Naira value: ••••••'
                            : (estimatedNgn != null
                                ? 'Estimated Naira value: ${BitSaveFormatters.formatNgn(estimatedNgn, estimated: true)} (not guaranteed)'
                                : 'Estimated Naira value: Exchange rate unavailable'),
                        style: AppTextStyles.caption(color: Colors.white70),
                      ),
                    ],
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: BitSavePrimaryButton(
                            label: 'Receive',
                            icon: Icons.qr_code_2_rounded,
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => const ReceiveBitcoinView()),
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: BitSaveSecondaryButton(
                            label: 'Deposit',
                            icon: Icons.add_rounded,
                            borderColor: Colors.white30,
                            textColor: Colors.white,
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => const DepositCurrencyView()),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.base),
              if (!_breezService.isSdkLinked) ...[
                BitSaveInfoBanner(
                  message:
                      'Wallet setup required: Live Lightning and on-chain transfers are unavailable until the Breez SDK completes initialization.',
                  icon: Icons.info_outline_rounded,
                  color: AppColors.warning,
                  actionLabel: 'Setup',
                  onAction: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const WalletSetupView()),
                  ),
                ),
                const SizedBox(height: AppSpacing.base),
              ],

              // Network Readiness & Status Card
              BitSaveCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Network Readiness', style: AppTextStyles.heading3()),
                    const SizedBox(height: AppSpacing.md),
                    _ReadinessRow(
                      icon: Icons.bolt_rounded,
                      color: AppColors.bitcoinOrange,
                      title: 'Lightning Network',
                      status: _breezService.isSdkLinked
                          ? 'Connected'
                          : 'Awaiting Breez SDK',
                      ready: _breezService.isSdkLinked,
                    ),
                    Divider(color: bs.border, height: 20),
                    _ReadinessRow(
                      icon: Icons.currency_bitcoin_rounded,
                      color: AppColors.primaryLight,
                      title: 'Bitcoin On-Chain',
                      status: _breezService.isSdkLinked
                          ? 'Connected'
                          : 'Awaiting Breez SDK',
                      ready: _breezService.isSdkLinked,
                    ),
                    Divider(color: bs.border, height: 20),
                    InkWell(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const WalletSetupView()),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            const Icon(Icons.shield_outlined,
                                color: AppColors.info, size: 20),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Wallet Setup & Recovery',
                                      style: AppTextStyles.bodyMedium(
                                          color: bs.textPrimary)),
                                  Text(
                                    _breezService.isBackedUp
                                        ? 'Recovery guidance reviewed'
                                        : 'Review custody model and recovery options',
                                    style: AppTextStyles.caption(
                                        color: bs.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                            Icon(Icons.chevron_right_rounded,
                                color: bs.textMuted),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // Wallet Activity Summary
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Wallet Activity', style: AppTextStyles.heading2()),
                  Text('${txs.length} recent', style: AppTextStyles.caption()),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              if (txs.isEmpty)
                BitSaveCard(
                  child: BitSaveStatePlaceholder(
                    icon: Icons.account_balance_wallet_outlined,
                    title: 'No Wallet Activity Yet',
                    subtitle:
                        'Buy Bitcoin with Naira or receive Bitcoin to see your wallet activity here.',
                  ),
                )
              else
                ...txs.map((tx) => Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: _WalletTxTile(tx: tx),
                    )),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReadinessRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String status;
  final bool ready;

  const _ReadinessRow({
    required this.icon,
    required this.color,
    required this.title,
    required this.status,
    required this.ready,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 12),
        Expanded(child: Text(title, style: AppTextStyles.bodyMedium())),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: (ready ? AppColors.success : AppColors.warning)
                .withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            status,
            style: AppTextStyles.label(
              color: ready ? AppColors.success : AppColors.warning,
            ),
          ),
        ),
      ],
    );
  }
}

class _WalletTxTile extends StatelessWidget {
  final BitSaveTransaction tx;
  const _WalletTxTile({required this.tx});

  @override
  Widget build(BuildContext context) {
    final dateStr = tx.createdAt != null
        ? DateFormat('MMM d, y • HH:mm').format(tx.createdAt!.toLocal())
        : 'Pending timestamp';
    return BitSaveCard(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => TransactionDetailView(transaction: tx)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.primaryLight.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.currency_bitcoin_rounded,
                color: AppColors.bitcoinOrange, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tx.type.toUpperCase(), style: AppTextStyles.bodyMedium()),
                Text(dateStr, style: AppTextStyles.caption()),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                BitSaveFormatters.formatSats(tx.btcAmountSats),
                style: AppTextStyles.bodyMedium(),
              ),
              const SizedBox(height: 4),
              BitSaveStatusBadge(status: tx.status),
            ],
          ),
        ],
      ),
    );
  }
}

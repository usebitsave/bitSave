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
import '../withdraw/withdraw_naira_view.dart';
import 'receive_bitcoin_view.dart';
import 'send_bitcoin_view.dart';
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
  final PageController _walletPageController = PageController();
  int _walletPage = 0;

  @override
  void dispose() {
    _walletPageController.dispose();
    super.dispose();
  }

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

  Widget _buildWalletAction({
    required BuildContext context,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    final bs = context.bsTheme;
    final accent = bs.isDark ? AppColors.primaryLight : AppColors.primary;
    return Expanded(
      child: Column(
        children: [
          Material(
            color: bs.surfaceElevated,
            shape: CircleBorder(side: BorderSide(color: bs.border)),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onTap,
              child: SizedBox(
                width: 56,
                height: 56,
                child: Icon(icon, color: accent, size: 24),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: AppTextStyles.caption(color: bs.textPrimary)
                .copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    final wallet = _walletService.wallet;
    final confirmedSats = _breezService.confirmedSats;
    final hasRate = _priceService.btcPriceNgn.value > 0;
    final estimatedNgn =
        hasRate ? _priceService.satsToNgn(confirmedSats) : null;
    final txs = _walletService.transactions.take(5).toList();

    final accent = bs.isDark ? AppColors.primaryLight : AppColors.primary;

    return Scaffold(
      backgroundColor: bs.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadData,
          color: accent,
          // Cap width so the layout stays balanced on large screens.
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                children: [
                  Text('Wallet',
                      style: AppTextStyles.heading1(color: bs.textPrimary)),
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

                  // Main Wallet Balance Card — swipe between BTC and Naira
                  Container(
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: accent,
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: Stack(
                      children: [
                        // Subtle watermark circles (reference-card motif).
                        Positioned(
                          right: -44,
                          top: -54,
                          child: Container(
                            width: 190,
                            height: 190,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.07),
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                        Positioned(
                          right: 36,
                          bottom: -70,
                          child: Container(
                            width: 150,
                            height: 150,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.05),
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color:
                                          Colors.white.withValues(alpha: 0.18),
                                      shape: BoxShape.circle,
                                    ),
                                    child: _walletPage == 0
                                        ? const Icon(
                                            Icons.currency_bitcoin_rounded,
                                            color: Colors.white,
                                            size: 18,
                                          )
                                        : const Center(
                                            child: Text(
                                              '₦',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 16,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    _walletPage == 0
                                        ? 'Bitcoin Wallet'
                                        : 'Naira Wallet',
                                    style: AppTextStyles.bodyMedium(
                                            color: Colors.white)
                                        .copyWith(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700),
                                  ),
                                  const Spacer(),
                                  Material(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(20),
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(20),
                                      onTap: () => setState(
                                          () => _hideBalance = !_hideBalance),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 12, vertical: 8),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              _hideBalance
                                                  ? 'Show Balance'
                                                  : 'Hide Balance',
                                              style: const TextStyle(
                                                color: Color(0xFF130E29),
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Icon(
                                              _hideBalance
                                                  ? Icons.visibility_rounded
                                                  : Icons
                                                      .visibility_off_rounded,
                                              size: 15,
                                              color: const Color(0xFF130E29),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 20),
                              if (_isLoading && wallet == null)
                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 12),
                                  child: LinearProgressIndicator(
                                    color: Colors.white,
                                    backgroundColor: Colors.white24,
                                  ),
                                )
                              else
                                SizedBox(
                                  height: MediaQuery.textScalerOf(context)
                                      .scale(84)
                                      .clamp(84.0, 140.0),
                                  child: PageView(
                                    controller: _walletPageController,
                                    onPageChanged: (index) =>
                                        setState(() => _walletPage = index),
                                    children: [
                                      // BTC page
                                      Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          FittedBox(
                                            fit: BoxFit.scaleDown,
                                            child: Text(
                                              _hideBalance
                                                  ? '•••••••• BTC'
                                                  : BitSaveFormatters
                                                      .formatBtcFromSats(
                                                          confirmedSats),
                                              style: AppTextStyles.heading1(
                                                      color: Colors.white)
                                                  .copyWith(fontSize: 34),
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            _hideBalance
                                                ? '•••••• sats'
                                                : BitSaveFormatters.formatSats(
                                                    confirmedSats),
                                            style: AppTextStyles.bodyMedium(
                                                color: Colors.white
                                                    .withValues(alpha: 0.75)),
                                          ),
                                        ],
                                      ),
                                      // Naira page
                                      Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          FittedBox(
                                            fit: BoxFit.scaleDown,
                                            child: Text(
                                              _hideBalance
                                                  ? '•••••••• NGN'
                                                  : (estimatedNgn != null
                                                      ? BitSaveFormatters
                                                          .formatNgn(
                                                              estimatedNgn,
                                                              estimated: true)
                                                      : 'Rate unavailable'),
                                              style: AppTextStyles.heading1(
                                                      color: Colors.white)
                                                  .copyWith(fontSize: 34),
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            _hideBalance
                                                ? 'Balance hidden'
                                                : 'Est. from ${BitSaveFormatters.formatSats(confirmedSats)}',
                                            style: AppTextStyles.bodyMedium(
                                                color: Colors.white
                                                    .withValues(alpha: 0.75)),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(2, (index) {
                      final active = index == _walletPage;
                      return Semantics(
                        button: true,
                        label: index == 0
                            ? 'Show Bitcoin balance'
                            : 'Show Naira balance',
                        child: GestureDetector(
                          onTap: () {
                            if (_walletPageController.hasClients) {
                              _walletPageController.animateToPage(
                                index,
                                duration: const Duration(milliseconds: 280),
                                curve: Curves.easeOutCubic,
                              );
                            }
                          },
                          child: SizedBox(
                            width: 28,
                            height: 28,
                            child: Center(
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                width: active ? 20 : 7,
                                height: 7,
                                decoration: BoxDecoration(
                                  color: active ? accent : bs.border,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildWalletAction(
                        context: context,
                        icon: Icons.arrow_outward_rounded,
                        label: 'Transfer',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const SendBitcoinView()),
                        ),
                      ),
                      _buildWalletAction(
                        context: context,
                        icon: Icons.add_rounded,
                        label: 'Deposit',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const DepositCurrencyView()),
                        ),
                      ),
                      _buildWalletAction(
                        context: context,
                        icon: Icons.south_east_rounded,
                        label: 'Withdraw',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const WithdrawNairaView()),
                        ),
                      ),
                      _buildWalletAction(
                        context: context,
                        icon: Icons.qr_code_2_rounded,
                        label: 'Receive',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const ReceiveBitcoinView()),
                        ),
                      ),
                    ],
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
                        MaterialPageRoute(
                            builder: (_) => const WalletSetupView()),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.base),
                  ],

                  // Network Readiness & Status Card
                  BitSaveCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Network Readiness',
                            style: AppTextStyles.heading3()),
                        const SizedBox(height: AppSpacing.md),
                        _ReadinessRow(
                          icon: Icons.currency_bitcoin_rounded,
                          color: accent,
                          title: 'Bitcoin Network',
                          status: _breezService.isSdkLinked
                              ? 'Connected'
                              : 'Awaiting Breez SDK',
                          ready: _breezService.isSdkLinked,
                        ),
                        Divider(color: bs.border, height: 20),
                        InkWell(
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                                builder: (_) => const WalletSetupView()),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                Icon(Icons.shield_outlined,
                                    color: accent, size: 20),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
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

                  // Recent transactions
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Recent transactions',
                        style: AppTextStyles.caption(color: bs.textSecondary),
                      ),
                      Text(
                        '${txs.length} recent',
                        style: AppTextStyles.caption(color: bs.textMuted),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  if (txs.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 40),
                      child: Center(
                        child: Column(
                          children: [
                            Container(
                              width: 64,
                              height: 64,
                              decoration: BoxDecoration(
                                color: bs.surfaceElevated,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.receipt_long_outlined,
                                size: 28,
                                color: bs.textMuted,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'There are no transactions available.',
                              textAlign: TextAlign.center,
                              style: AppTextStyles.caption(
                                  color: bs.textSecondary),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    ...txs.map((tx) => _WalletTxTile(tx: tx)),
                ],
              ),
            ),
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

  bool get _isDebit {
    final t = tx.type.toUpperCase();
    return t == 'WITHDRAWAL' || t == 'SEND' || t == 'TRANSFER' || t == 'SELL';
  }

  String get _typeLabel {
    final raw = tx.type.replaceAll('_', ' ').toLowerCase();
    if (raw.isEmpty) return 'Transaction';
    return raw[0].toUpperCase() + raw.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    final accent = bs.isDark ? AppColors.primaryLight : AppColors.primary;
    final debit = _isDebit;
    final amountColor = debit ? AppColors.error : AppColors.success;
    final dateStr = tx.createdAt != null
        ? DateFormat('MMM d, y • HH:mm').format(tx.createdAt!.toLocal())
        : 'Pending timestamp';
    final sign = debit ? '-' : '+';
    final amount = tx.btcAmountSats > 0
        ? '$sign${BitSaveFormatters.formatSats(tx.btcAmountSats)}'
        : '$sign${BitSaveFormatters.formatNgn(double.tryParse(tx.fiatAmount) ?? 0.0)}';

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: bs.border.withValues(alpha: 0.6)),
        ),
      ),
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
              builder: (_) => TransactionDetailView(transaction: tx)),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child:
                  Icon(Icons.currency_bitcoin_rounded, color: accent, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _typeLabel,
                    style: AppTextStyles.bodyMedium(color: bs.textPrimary)
                        .copyWith(fontWeight: FontWeight.w600),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    dateStr,
                    style: AppTextStyles.caption(color: bs.textSecondary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              fit: FlexFit.loose,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      amount,
                      maxLines: 1,
                      style: AppTextStyles.bodyMedium(color: amountColor)
                          .copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: 4),
                  BitSaveStatusBadge(status: tx.status),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

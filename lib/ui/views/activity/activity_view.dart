import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:stacked/stacked.dart';
import '../../../app/app.locator.dart';
import '../../../app/app.logger.dart';
import '../../../core/data/models/api_models.dart';
import '../../../services/wallet_service.dart';
import '../../common/app_theme.dart';
import '../../components/bitsave_components.dart';
import '../deposit/deposit_currency_view.dart';
import 'transaction_detail_view.dart';

// ── ViewModel ────────────────────────────────────────────────────────────────
class ActivityViewModel extends BaseViewModel {
  final log = getLogger('ActivityViewModel');
  final _walletService = locator<WalletService>();

  static const List<String> filters = [
    'All',
    'Deposits',
    'Bitcoin purchases',
    'Receives',
    'Withdrawals',
    'Savings allocations',
  ];

  String _selectedFilter = 'All';
  String get selectedFilter => _selectedFilter;

  List<BitSaveTransaction> _transactions = [];
  List<BitSaveTransaction> get allTransactions => _transactions;

  List<BitSaveTransaction> get transactions {
    if (_selectedFilter == 'All') return _transactions;
    return _transactions.where((tx) {
      final t = tx.type.toUpperCase();
      switch (_selectedFilter) {
        case 'Deposits':
          return t == 'DEPOSIT' || t == 'NGN_DEPOSIT';
        case 'Bitcoin purchases':
          return t == 'BUY' ||
              t == 'PURCHASE' ||
              t == 'CONVERSION' ||
              t == 'SAVINGS';
        case 'Receives':
          return t == 'RECEIVE' || t == 'INCOMING';
        case 'Withdrawals':
          return t == 'WITHDRAWAL';
        case 'Savings allocations':
          return (tx.goalId != null && tx.goalId!.isNotEmpty) ||
              t == 'GOAL_ALLOCATION';
        default:
          return true;
      }
    }).toList();
  }

  double get totalDepositsNgn {
    return _transactions
        .where((tx) {
          final t = tx.type.toUpperCase();
          return (t == 'DEPOSIT' || t == 'NGN_DEPOSIT') &&
              tx.status.toLowerCase() == 'completed';
        })
        .fold(0.0, (sum, tx) => sum + (double.tryParse(tx.fiatAmount) ?? 0.0));
  }

  int get totalReceivedSats {
    return _transactions
        .where((tx) {
          final t = tx.type.toUpperCase();
          return (t == 'RECEIVE' ||
                  t == 'INCOMING' ||
                  t == 'BUY' ||
                  t == 'PURCHASE' ||
                  t == 'CONVERSION') &&
              tx.status.toLowerCase() == 'completed';
        })
        .fold(0, (sum, tx) => sum + tx.btcAmountSats);
  }

  int get totalSentSats {
    return _transactions
        .where((tx) {
          final t = tx.type.toUpperCase();
          return (t == 'SEND' || t == 'TRANSFER' || t == 'NOSTR_TRANSFER') &&
              tx.status.toLowerCase() == 'completed';
        })
        .fold(0, (sum, tx) => sum + tx.btcAmountSats);
  }

  double get totalWithdrawalsNgn {
    return _transactions
        .where((tx) =>
            tx.type.toUpperCase() == 'WITHDRAWAL' &&
            tx.status.toLowerCase() == 'completed')
        .fold(0.0, (sum, tx) => sum + (double.tryParse(tx.fiatAmount) ?? 0.0));
  }

  void setFilter(String filter) {
    _selectedFilter = filter;
    rebuildUi();
  }

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  Future<void> init() async {
    setBusy(true);
    _errorMessage = null;
    try {
      _transactions = await _walletService.fetchTransactions();
    } catch (e) {
      _errorMessage = 'Could not load transactions. Pull to refresh.';
      log.e('ActivityViewModel.init error: $e');
    } finally {
      setBusy(false);
    }
  }

  Future<void> refresh() => init();

  String typeLabel(BitSaveTransaction tx) {
    switch (tx.type.toUpperCase()) {
      case 'DEPOSIT':
      case 'NGN_DEPOSIT':
        return 'Naira Deposit';
      case 'BUY':
      case 'PURCHASE':
      case 'SAVINGS':
      case 'CONVERSION':
        return 'Bitcoin Purchase';
      case 'RECEIVE':
      case 'INCOMING':
        return 'Bitcoin Received';
      case 'SEND':
      case 'TRANSFER':
      case 'NOSTR_TRANSFER':
        return 'Bitcoin Sent';
      case 'SELL':
        return 'Bitcoin Sold';
      case 'WITHDRAWAL':
        return 'Naira Withdrawal';
      case 'GOAL_ALLOCATION':
        return 'Goal Allocation';
      default:
        return tx.type.isEmpty ? 'Transaction' : tx.type;
    }
  }

  bool isDebit(BitSaveTransaction tx) {
    final t = tx.type.toUpperCase();
    return t == 'WITHDRAWAL' || t == 'SEND' || t == 'TRANSFER' || t == 'SELL';
  }

  IconData typeIcon(BitSaveTransaction tx) {
    switch (tx.type.toUpperCase()) {
      case 'DEPOSIT':
      case 'NGN_DEPOSIT':
        return Icons.add_circle_outline_rounded;
      case 'BUY':
      case 'PURCHASE':
      case 'SAVINGS':
      case 'CONVERSION':
        return Icons.currency_bitcoin_rounded;
      case 'RECEIVE':
      case 'INCOMING':
        return Icons.arrow_downward_rounded;
      case 'SEND':
      case 'TRANSFER':
      case 'NOSTR_TRANSFER':
        return Icons.arrow_upward_rounded;
      case 'WITHDRAWAL':
        return Icons.account_balance_outlined;
      case 'GOAL_ALLOCATION':
        return Icons.savings_outlined;
      default:
        return Icons.swap_horiz_rounded;
    }
  }

  String formatDate(DateTime? dt) {
    if (dt == null) return '—';
    return DateFormat('d MMM yyyy, HH:mm').format(dt.toLocal());
  }

  String formatNgn(String amount) {
    final value = double.tryParse(amount) ?? 0.0;
    return BitSaveFormatters.formatNgn(value);
  }
}

// ── View ─────────────────────────────────────────────────────────────────────
class ActivityView extends StackedView<ActivityViewModel> {
  const ActivityView({super.key});

  @override
  ActivityViewModel viewModelBuilder(BuildContext context) =>
      ActivityViewModel();

  @override
  void onViewModelReady(ActivityViewModel viewModel) => viewModel.init();

  @override
  Widget builder(
      BuildContext context, ActivityViewModel viewModel, Widget? child) {
    final bs = context.bsTheme;
    final accent = bs.isDark ? AppColors.primaryLight : AppColors.primary;

    return Scaffold(
      backgroundColor: bs.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: viewModel.refresh,
          color: accent,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Activity',
                        style: AppTextStyles.heading1(color: bs.textPrimary)
                            .copyWith(fontSize: 24),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Keep track of your money and Bitcoin movements.',
                        style: AppTextStyles.caption(color: bs.textSecondary),
                      ),
                    ],
                  ),
                ),
              ),
              if (!viewModel.isBusy && viewModel.allTransactions.isNotEmpty)
                SliverToBoxAdapter(
                  child: _ActivitySummaryStrip(viewModel: viewModel),
                ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 46,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    scrollDirection: Axis.horizontal,
                    itemCount: ActivityViewModel.filters.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (ctx, idx) {
                      final f = ActivityViewModel.filters[idx];
                      final selected = viewModel.selectedFilter == f;
                      return ChoiceChip(
                        label: Text(f),
                        selected: selected,
                        onSelected: (_) => viewModel.setFilter(f),
                        backgroundColor: bs.chipBackground,
                        selectedColor: accent,
                        side: BorderSide(color: selected ? accent : bs.border),
                        labelStyle: AppTextStyles.caption(
                          color: selected ? Colors.white : bs.textSecondary,
                        ).copyWith(fontWeight: FontWeight.w600),
                      );
                    },
                  ),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 12)),
              if (viewModel.isBusy)
                const SliverPadding(
                  padding: EdgeInsets.fromLTRB(16, 0, 16, 110),
                  sliver: SliverToBoxAdapter(child: _ActivitySkeletonList()),
                )
              else if (viewModel.errorMessage != null)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 90),
                    child: BitSaveStatePlaceholder(
                      icon: Icons.cloud_off_rounded,
                      iconColor: AppColors.warning,
                      title: 'Unable to load activity',
                      subtitle: viewModel.errorMessage!,
                      actionLabel: 'Retry',
                      onAction: viewModel.refresh,
                    ),
                  ),
                )
              else if (viewModel.transactions.isEmpty)
                const SliverToBoxAdapter(child: _EmptyState())
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 115),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (ctx, i) => _TransactionTile(
                        tx: viewModel.transactions[i],
                        viewModel: viewModel,
                      ),
                      childCount: viewModel.transactions.length,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActivitySummaryStrip extends StatelessWidget {
  final ActivityViewModel viewModel;
  const _ActivitySummaryStrip({required this.viewModel});

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: SizedBox(
        height: 76,
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: [
            _SummaryStatCard(
              label: 'Deposits',
              value: BitSaveFormatters.formatNgn(viewModel.totalDepositsNgn),
              color: AppColors.success,
              bs: bs,
            ),
            const SizedBox(width: 10),
            _SummaryStatCard(
              label: 'BTC Received',
              value: BitSaveFormatters.formatSats(viewModel.totalReceivedSats),
              color: AppColors.bitcoinOrange,
              bs: bs,
            ),
            const SizedBox(width: 10),
            _SummaryStatCard(
              label: 'Withdrawals',
              value: BitSaveFormatters.formatNgn(viewModel.totalWithdrawalsNgn),
              color: AppColors.info,
              bs: bs,
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryStatCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final BitSaveThemeColors bs;

  const _SummaryStatCard({
    required this.label,
    required this.value,
    required this.color,
    required this.bs,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: bs.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: bs.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(label, style: AppTextStyles.label(color: bs.textMuted)),
          const SizedBox(height: 4),
          Text(
            value,
            style: AppTextStyles.bodyMedium(color: color)
                .copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _ActivitySkeletonList extends StatelessWidget {
  const _ActivitySkeletonList();

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    return Column(
      children: List.generate(
        5,
        (_) => Container(
          height: 68,
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
            color: bs.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: bs.border),
          ),
        ),
      ),
    );
  }
}

class _TransactionTile extends StatelessWidget {
  final BitSaveTransaction tx;
  final ActivityViewModel viewModel;
  const _TransactionTile({required this.tx, required this.viewModel});

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    final debit = viewModel.isDebit(tx);
    final amountColor = debit ? AppColors.error : AppColors.success;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: BitSaveCard(
        padding: const EdgeInsets.all(14),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => TransactionDetailView(transaction: tx),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: amountColor.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: Icon(
                viewModel.typeIcon(tx),
                color: amountColor,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    viewModel.typeLabel(tx),
                    style: AppTextStyles.bodyMedium(color: bs.textPrimary)
                        .copyWith(fontWeight: FontWeight.w600),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    viewModel.formatDate(tx.createdAt),
                    style: AppTextStyles.caption(color: bs.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  tx.btcAmountSats > 0
                      ? '${debit ? '-' : '+'}${BitSaveFormatters.formatSats(tx.btcAmountSats)}'
                      : '${debit ? '-' : '+'}${viewModel.formatNgn(tx.fiatAmount)}',
                  style: AppTextStyles.bodyMedium(color: amountColor)
                      .copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                BitSaveStatusBadge(status: tx.status),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    final accent = bs.isDark ? AppColors.primaryLight : AppColors.primary;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 110),
      child: BitSaveCard(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.receipt_long_rounded, size: 30, color: accent),
            ),
            const SizedBox(height: 16),
            Text(
              'No activity yet.',
              style: AppTextStyles.heading2(color: bs.textPrimary)
                  .copyWith(fontSize: 18),
            ),
            const SizedBox(height: 6),
            Text(
              'Your deposits, Bitcoin purchases, sends, receives and savings allocations will appear here.',
              textAlign: TextAlign.center,
              style: AppTextStyles.body(color: bs.textSecondary),
            ),
            const SizedBox(height: 20),
            BitSavePrimaryButton(
              label: 'Deposit',
              icon: Icons.add_rounded,
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const DepositCurrencyView()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

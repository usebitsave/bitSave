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
    return _transactions.where((tx) {
      final t = tx.type.toUpperCase();
      return (t == 'DEPOSIT' || t == 'NGN_DEPOSIT') &&
          tx.status.toLowerCase() == 'completed';
    }).fold(0.0, (sum, tx) => sum + (double.tryParse(tx.fiatAmount) ?? 0.0));
  }

  int get totalReceivedSats {
    return _transactions.where((tx) {
      final t = tx.type.toUpperCase();
      return (t == 'RECEIVE' ||
              t == 'INCOMING' ||
              t == 'BUY' ||
              t == 'PURCHASE' ||
              t == 'CONVERSION') &&
          tx.status.toLowerCase() == 'completed';
    }).fold(0, (sum, tx) => sum + tx.btcAmountSats);
  }

  int get totalSentSats {
    return _transactions.where((tx) {
      final t = tx.type.toUpperCase();
      return (t == 'SEND' || t == 'TRANSFER' || t == 'NOSTR_TRANSFER') &&
          tx.status.toLowerCase() == 'completed';
    }).fold(0, (sum, tx) => sum + tx.btcAmountSats);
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
          // Cap width so the layout stays balanced on large screens.
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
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
                        ],
                      ),
                    ),
                  ),
                  if (!viewModel.isBusy && viewModel.allTransactions.isNotEmpty)
                    SliverToBoxAdapter(
                      child: _ActivitySummaryStrip(viewModel: viewModel),
                    ),
                  SliverToBoxAdapter(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: ActivityViewModel.filters.map((f) {
                          final selected = viewModel.selectedFilter == f;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(f),
                              selected: selected,
                              onSelected: (_) => viewModel.setFilter(f),
                              backgroundColor: bs.chipBackground,
                              selectedColor: accent,
                              side: BorderSide(
                                  color: selected ? accent : bs.border),
                              labelStyle: AppTextStyles.caption(
                                color:
                                    selected ? Colors.white : bs.textSecondary,
                              ).copyWith(fontWeight: FontWeight.w600),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 12)),
                  if (viewModel.isBusy)
                    const SliverPadding(
                      padding: EdgeInsets.fromLTRB(16, 0, 16, 96),
                      sliver:
                          SliverToBoxAdapter(child: _ActivitySkeletonList()),
                    )
                  else if (viewModel.errorMessage != null)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 96),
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
                    SliverToBoxAdapter(
                      child:
                          _EmptyState(selectedFilter: viewModel.selectedFilter),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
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

    Widget stat(String label, String value) => Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: AppTextStyles.label(color: bs.textMuted),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  style: AppTextStyles.bodyMedium(color: bs.textPrimary)
                      .copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        );

    Widget divider() => Container(
          width: 1,
          height: 36,
          margin: const EdgeInsets.symmetric(horizontal: 12),
          color: bs.border,
        );

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          stat(
            'Deposits',
            BitSaveFormatters.formatNgn(viewModel.totalDepositsNgn),
          ),
          divider(),
          stat(
            'BTC Received',
            BitSaveFormatters.formatSats(viewModel.totalReceivedSats),
          ),
          divider(),
          stat(
            'Withdrawals',
            BitSaveFormatters.formatNgn(viewModel.totalWithdrawalsNgn),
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
                      tx.btcAmountSats > 0
                          ? '${debit ? '-' : '+'}${BitSaveFormatters.formatSats(tx.btcAmountSats)}'
                          : '${debit ? '-' : '+'}${viewModel.formatNgn(tx.fiatAmount)}',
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

class _EmptyState extends StatelessWidget {
  final String selectedFilter;
  const _EmptyState({required this.selectedFilter});

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    final accent = bs.isDark ? AppColors.primaryLight : AppColors.primary;
    final isAll = selectedFilter == 'All';
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 96),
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
              isAll
                  ? 'No activity yet.'
                  : 'No ${selectedFilter.toLowerCase()} yet.',
              style: AppTextStyles.heading2(color: bs.textPrimary)
                  .copyWith(fontSize: 18),
            ),
            const SizedBox(height: 6),
            Text(
              isAll
                  ? 'Your deposits, Bitcoin purchases, sends, receives and savings allocations will appear here.'
                  : 'Your ${selectedFilter.toLowerCase()} will appear here.',
              textAlign: TextAlign.center,
              style: AppTextStyles.body(color: bs.textSecondary),
            ),
            if (isAll) ...[
              const SizedBox(height: 20),
              BitSavePrimaryButton(
                label: 'Deposit',
                icon: Icons.add_rounded,
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                      builder: (_) => const DepositCurrencyView()),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

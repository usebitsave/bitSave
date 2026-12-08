import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

  static const List<String> statusFilters = [
    'All',
    'Successful',
    'Pending',
    'Failed',
  ];

  String _selectedStatus = 'All';
  String get selectedStatus => _selectedStatus;

  List<BitSaveTransaction> _transactions = [];
  List<BitSaveTransaction> get allTransactions => _transactions;

  bool _matchesCategory(BitSaveTransaction tx) {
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
  }

  bool _matchesStatus(BitSaveTransaction tx) {
    final s = tx.status.toLowerCase();
    switch (_selectedStatus) {
      case 'Successful':
        return s == 'completed' || s == 'successful' || s == 'success';
      case 'Pending':
        return s == 'pending' || s == 'processing';
      case 'Failed':
        return s == 'failed' || s == 'reversed' || s == 'error';
      default:
        return true;
    }
  }

  List<BitSaveTransaction> get transactions {
    return _transactions
        .where((tx) => _matchesCategory(tx) && _matchesStatus(tx))
        .toList();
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

  void setStatusFilter(String status) {
    _selectedStatus = status;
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

/// Section header for a group of history entries sharing a calendar day.
String _historyGroupLabel(DateTime? dt) {
  if (dt == null) return 'Unknown date';
  final local = dt.toLocal();
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final date = DateTime(local.year, local.month, local.day);
  if (date == today) return 'Today';
  if (date == today.subtract(const Duration(days: 1))) return 'Yesterday';
  return DateFormat('d MMM yyyy').format(local);
}

// ── View ─────────────────────────────────────────────────────────────────────
class ActivityView extends StackedView<ActivityViewModel> {
  const ActivityView({super.key});

  @override
  ActivityViewModel viewModelBuilder(BuildContext context) =>
      ActivityViewModel();

  @override
  void onViewModelReady(ActivityViewModel viewModel) => viewModel.init();

  Future<void> _downloadHistoryCsv(
      BuildContext context, ActivityViewModel viewModel) async {
    final rows = <String>['Date,Type,Status,NGN,Sats,Reference'];
    for (final tx in viewModel.allTransactions) {
      rows.add(
        '${tx.createdAt?.toLocal().toIso8601String() ?? ''},${tx.type},${tx.status},${tx.fiatAmount},${tx.btcAmountSats},${tx.id}',
      );
    }
    await Clipboard.setData(ClipboardData(text: rows.join('\n')));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
            'History copied as CSV — paste into Sheets or Excel to save it.'),
      ),
    );
  }

  Widget _filterDropdown(
    BuildContext context, {
    required BitSaveThemeColors bs,
    required String value,
    required List<String> items,
    required ValueChanged<String> onChanged,
  }) {
    return Expanded(
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: bs.surfaceElevated,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: bs.border),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: value,
            isExpanded: true,
            icon: Icon(Icons.arrow_drop_down_rounded,
                color: bs.textMuted, size: 20),
            dropdownColor: bs.surfaceElevated,
            style: AppTextStyles.caption(color: bs.textPrimary)
                .copyWith(fontSize: 13, fontWeight: FontWeight.w600),
            items: items
                .map((e) => DropdownMenuItem(
                      value: e,
                      child:
                          Text(e, maxLines: 1, overflow: TextOverflow.ellipsis),
                    ))
                .toList(),
            onChanged: (v) {
              if (v != null) onChanged(v);
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget builder(
      BuildContext context, ActivityViewModel viewModel, Widget? child) {
    final bs = context.bsTheme;
    final accent = bs.isDark ? AppColors.primaryLight : AppColors.primary;

    // Flatten transactions with date-group headers for the history list.
    final historyEntries = <Object>[];
    String? lastGroup;
    for (final tx in viewModel.transactions) {
      final label = _historyGroupLabel(tx.createdAt);
      if (label != lastGroup) {
        historyEntries.add(label);
        lastGroup = label;
      }
      historyEntries.add(tx);
    }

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
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Activity',
                              style:
                                  AppTextStyles.heading1(color: bs.textPrimary)
                                      .copyWith(fontSize: 24),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: viewModel.allTransactions.isEmpty
                                ? null
                                : () => _downloadHistoryCsv(context, viewModel),
                            style: TextButton.styleFrom(
                              foregroundColor: accent,
                              minimumSize: const Size(44, 44),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 8),
                              textStyle: AppTextStyles.caption(color: accent)
                                  .copyWith(fontWeight: FontWeight.w700),
                            ),
                            icon: const Icon(Icons.download_rounded, size: 16),
                            label: const Text('Download'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: Row(
                        children: [
                          _filterDropdown(
                            context,
                            bs: bs,
                            value: viewModel.selectedFilter == 'All'
                                ? 'All Categories'
                                : viewModel.selectedFilter,
                            items: const [
                              'All Categories',
                              'Deposits',
                              'Bitcoin purchases',
                              'Receives',
                              'Withdrawals',
                              'Savings allocations',
                            ],
                            onChanged: (v) => viewModel
                                .setFilter(v == 'All Categories' ? 'All' : v),
                          ),
                          const SizedBox(width: 12),
                          _filterDropdown(
                            context,
                            bs: bs,
                            value: viewModel.selectedStatus == 'All'
                                ? 'All Status'
                                : viewModel.selectedStatus,
                            items: const [
                              'All Status',
                              'Successful',
                              'Pending',
                              'Failed',
                            ],
                            onChanged: (v) => viewModel
                                .setStatusFilter(v == 'All Status' ? 'All' : v),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (!viewModel.isBusy && viewModel.allTransactions.isNotEmpty)
                    SliverToBoxAdapter(
                      child: _ActivitySummaryStrip(viewModel: viewModel),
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
                          (ctx, i) {
                            final entry = historyEntries[i];
                            if (entry is String) {
                              return Padding(
                                padding: EdgeInsets.only(
                                    top: i == 0 ? 8 : 18, bottom: 8),
                                child: Text(
                                  entry,
                                  style: AppTextStyles.caption(
                                          color: bs.textSecondary)
                                      .copyWith(
                                          fontWeight: FontWeight.w600,
                                          letterSpacing: 0.4),
                                ),
                              );
                            }
                            return _TransactionTile(
                              tx: entry as BitSaveTransaction,
                              viewModel: viewModel,
                            );
                          },
                          childCount: historyEntries.length,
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
      padding: const EdgeInsets.fromLTRB(28, 56, 28, 96),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: bs.surfaceElevated,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.receipt_long_outlined,
                size: 24,
                color: bs.textMuted,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              isAll
                  ? 'No activity yet'
                  : 'No ${selectedFilter.toLowerCase()} yet',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium(color: bs.textPrimary)
                  .copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Text(
              isAll
                  ? 'Deposits, purchases, sends and receives will appear here.'
                  : 'Your ${selectedFilter.toLowerCase()} will appear here.',
              textAlign: TextAlign.center,
              style: AppTextStyles.caption(color: bs.textSecondary),
            ),
            if (isAll) ...[
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                      builder: (_) => const DepositCurrencyView()),
                ),
                style: TextButton.styleFrom(
                  foregroundColor: accent,
                  minimumSize: const Size(44, 44),
                  textStyle: AppTextStyles.caption(color: accent)
                      .copyWith(fontWeight: FontWeight.w700),
                ),
                child: const Text('Deposit'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

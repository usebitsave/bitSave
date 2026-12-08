import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../app/app.locator.dart';
import '../../../core/data/models/api_models.dart';
import '../../../services/bitcoin_price_service.dart';
import '../../../services/breez_wallet_service.dart';
import '../../../services/wallet_service.dart';
import '../../common/app_theme.dart';
import '../../components/bitsave_components.dart';
import 'goals_viewmodel.dart';

class GoalDetailView extends StatefulWidget {
  final BitSaveSavingsGoal goal;
  final GoalsViewModel goalsViewModel;

  const GoalDetailView({
    super.key,
    required this.goal,
    required this.goalsViewModel,
  });

  @override
  State<GoalDetailView> createState() => _GoalDetailViewState();
}

class _GoalDetailViewState extends State<GoalDetailView> {
  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    final accent = bs.isDark ? AppColors.primaryLight : AppColors.primary;
    final goal = widget.goal;
    final priceService = locator<BitcoinPriceService>();
    final walletService = locator<WalletService>();

    final goalTxs =
        walletService.transactions.where((tx) => tx.goalId == goal.id).toList();
    final confirmedSats = goalTxs
        .where((tx) => tx.status.toLowerCase() == 'completed')
        .fold<int>(0, (sum, tx) => sum + tx.btcAmountSats);
    final hasRate = priceService.btcPriceNgn.value > 0;
    final targetSats =
        hasRate ? priceService.ngnToSats(goal.targetAmountDouble) : 0;
    final remainingSats =
        (targetSats - confirmedSats) < 0 ? 0 : (targetSats - confirmedSats);
    final estimatedNgn = hasRate ? priceService.satsToNgn(confirmedSats) : null;
    final progress =
        targetSats > 0 ? (confirmedSats / targetSats).clamp(0.0, 1.0) : 0.0;

    final deadlineStr = goal.deadline != null
        ? DateFormat('MMM d, y').format(goal.deadline!.toLocal())
        : 'No deadline';
    return Scaffold(
      backgroundColor: bs.background,
      appBar: BitSaveAppBar(
        title: goal.name,
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded,
                color: AppColors.error),
            tooltip: 'Archive Goal',
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (_) => AlertDialog(
                  backgroundColor: bs.surface,
                  title: Text('Archive Goal?',
                      style: AppTextStyles.heading3(color: bs.textPrimary)),
                  content: Text(
                    'Are you sure you want to archive "${goal.name}"? Any Bitcoin balance remains safely in your wallet.',
                    style: AppTextStyles.body(color: bs.textSecondary),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      child: const Text('Cancel'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      child: const Text('Archive',
                          style: TextStyle(color: AppColors.error)),
                    ),
                  ],
                ),
              );
              if (confirm == true && context.mounted) {
                await widget.goalsViewModel.deleteGoal(goal.id);
                if (context.mounted) Navigator.of(context).pop();
              }
            },
          ),
        ],
      ),
      body: Center(
          child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.base),
                children: [
                  // Hero goal progress
                  Text('Bitcoin Target & Progress',
                      style: AppTextStyles.caption(color: bs.textSecondary)),
                  const SizedBox(height: 8),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      BitSaveFormatters.formatBtcFromSats(confirmedSats),
                      style: AppTextStyles.heading1(color: bs.textPrimary)
                          .copyWith(fontSize: 30),
                    ),
                  ),
                  Text(
                    '${BitSaveFormatters.formatSats(confirmedSats)} allocated',
                    style: AppTextStyles.bodyMedium(color: bs.textSecondary),
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 9,
                      backgroundColor: bs.surfaceElevated,
                      color: accent,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('${(progress * 100).toStringAsFixed(1)}% complete',
                          style: AppTextStyles.caption(color: accent)
                              .copyWith(fontWeight: FontWeight.w700)),
                      Text('Deadline: $deadlineStr',
                          style:
                              AppTextStyles.caption(color: bs.textSecondary)),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),

                  BitSavePrimaryButton(
                    label: 'Add to Goal',
                    icon: Icons.bolt_rounded,
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => AllocateGoalView(goal: goal),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.base),

                  // Breakdown
                  Text('Allocation Summary',
                      style: AppTextStyles.heading3(color: bs.textPrimary)),
                  const SizedBox(height: AppSpacing.sm),
                  BitSaveKeyValueRow(
                    label: 'Total Goal Target',
                    value: targetSats > 0
                        ? '${BitSaveFormatters.formatBtcFromSats(targetSats)} (${BitSaveFormatters.formatSats(targetSats)})'
                        : 'Rate unavailable',
                  ),
                  BitSaveKeyValueRow(
                    label: 'BTC Allocated',
                    value: BitSaveFormatters.formatBtcFromSats(confirmedSats),
                  ),
                  BitSaveKeyValueRow(
                    label: 'Remaining Target',
                    value: targetSats > 0
                        ? BitSaveFormatters.formatBtcFromSats(remainingSats)
                        : '—',
                  ),
                  BitSaveKeyValueRow(
                    label: 'Estimated Naira Value',
                    value: estimatedNgn != null
                        ? '${BitSaveFormatters.formatNgn(estimatedNgn, estimated: true)} (est.)'
                        : 'Rate unavailable',
                  ),
                  const SizedBox(height: AppSpacing.base),

                  Text('Allocation History',
                      style: AppTextStyles.heading3(color: bs.textPrimary)),
                  const SizedBox(height: AppSpacing.sm),
                  if (goalTxs.isEmpty)
                    Text(
                      'No confirmed allocations for this goal yet.',
                      style: AppTextStyles.caption(color: bs.textSecondary),
                    )
                  else
                    ...goalTxs.map((tx) {
                      final raw = tx.type.replaceAll('_', ' ').toLowerCase();
                      final label = raw.isEmpty
                          ? 'Transaction'
                          : raw[0].toUpperCase() + raw.substring(1);
                      return Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                                color: bs.border.withValues(alpha: 0.6)),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    BitSaveFormatters.formatSats(
                                        tx.btcAmountSats),
                                    style: AppTextStyles.bodyMedium(
                                            color: bs.textPrimary)
                                        .copyWith(fontWeight: FontWeight.w600),
                                  ),
                                  Text(
                                    label,
                                    style: AppTextStyles.caption(
                                        color: bs.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                            BitSaveStatusBadge(status: tx.status),
                          ],
                        ),
                      );
                    }),
                ],
              ))),
    );
  }
}

class AllocateGoalView extends StatefulWidget {
  final BitSaveSavingsGoal goal;
  const AllocateGoalView({super.key, required this.goal});

  @override
  State<AllocateGoalView> createState() => _AllocateGoalViewState();
}

class _AllocateGoalViewState extends State<AllocateGoalView> {
  final _satsController = TextEditingController();
  final _breezService = locator<BreezWalletService>();
  final _priceService = locator<BitcoinPriceService>();

  @override
  void dispose() {
    _satsController.dispose();
    super.dispose();
  }

  int get _sats => int.tryParse(_satsController.text.trim()) ?? 0;

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    final availableSats = _breezService.confirmedSats;
    final hasRate = _priceService.btcPriceNgn.value > 0;
    final estNgn = hasRate ? _priceService.satsToNgn(_sats) : null;

    return Scaffold(
      backgroundColor: bs.background,
      appBar: const BitSaveAppBar(title: 'Allocate Bitcoin'),
      body: Center(
          child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.base),
                children: [
                  const BitSaveInfoBanner(
                    message:
                        'Goal allocation API is awaiting backend endpoint confirmation. You can preview the allocation breakdown below.',
                    icon: Icons.info_outline_rounded,
                    color: AppColors.warning,
                  ),
                  const SizedBox(height: AppSpacing.base),
                  BitSaveKeyValueRow(label: 'Goal', value: widget.goal.name),
                  BitSaveKeyValueRow(
                    label: 'Available Bitcoin',
                    value: BitSaveFormatters.formatSats(availableSats),
                  ),
                  const SizedBox(height: AppSpacing.base),
                  BitSaveInputField(
                    controller: _satsController,
                    label: 'Amount to Allocate (sats)',
                    hint: 'e.g. 10000',
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    estNgn != null
                        ? 'Estimated Naira value: ${BitSaveFormatters.formatNgn(estNgn, estimated: true)}'
                        : 'Estimated Naira value: Exchange rate unavailable',
                    style: AppTextStyles.caption(color: bs.textSecondary),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  const BitSavePrimaryButton(
                    label: 'Confirm Allocation',
                    onPressed: null,
                  ),
                ],
              ))),
    );
  }
}

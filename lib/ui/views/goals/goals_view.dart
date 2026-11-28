import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:stacked/stacked.dart';
import '../../../app/app.locator.dart';
import '../../../core/data/models/api_models.dart';
import '../../../services/bitcoin_price_service.dart';
import '../../common/app_theme.dart';
import '../../components/bitsave_calendar.dart';
import '../../components/bitsave_components.dart';
import 'goal_detail_view.dart';
import 'goals_viewmodel.dart';

class GoalsView extends StackedView<GoalsViewModel> {
  const GoalsView({super.key});

  @override
  GoalsViewModel viewModelBuilder(BuildContext context) => GoalsViewModel();

  @override
  void onViewModelReady(GoalsViewModel viewModel) => viewModel.init();

  @override
  Widget builder(BuildContext context, GoalsViewModel viewModel, Widget? child) {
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
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Your Savings',
                              style: AppTextStyles.heading1(
                                      color: bs.textPrimary)
                                  .copyWith(fontSize: 24),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Every sat counts. Keep building your future.',
                              style: AppTextStyles.caption(
                                  color: bs.textSecondary),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton.icon(
                        onPressed: () => _showGoalSheet(context, viewModel),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('Create Goal'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: accent,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          textStyle: GoogleFonts.redHatDisplay(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: _GoalsOverviewCard(viewModel: viewModel),
              ),
              if (viewModel.isBusy)
                const SliverPadding(
                  padding: EdgeInsets.fromLTRB(16, 12, 16, 110),
                  sliver: SliverToBoxAdapter(child: _GoalsLoadingSkeleton()),
                )
              else if (viewModel.errorMessage != null &&
                  viewModel.goals.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 90),
                    child: BitSaveStatePlaceholder(
                      icon: Icons.cloud_off_rounded,
                      iconColor: AppColors.warning,
                      title: 'Could not load goals',
                      subtitle: viewModel.errorMessage!,
                      actionLabel: 'Retry',
                      onAction: viewModel.refresh,
                    ),
                  ),
                )
              else if (viewModel.goals.isEmpty)
                SliverToBoxAdapter(
                  child: _EmptyState(
                    onCreate: () => _showGoalSheet(context, viewModel),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 115),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (ctx, i) => _GoalCard(
                        goal: viewModel.goals[i],
                        viewModel: viewModel,
                      ),
                      childCount: viewModel.goals.length,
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

// ── Savings Overview Card ────────────────────────────────────────────────────
class _GoalsOverviewCard extends StatelessWidget {
  final GoalsViewModel viewModel;
  const _GoalsOverviewCard({required this.viewModel});

  @override
  Widget build(BuildContext context) {
    final priceService = locator<BitcoinPriceService>();
    final hasRate = priceService.btcPriceNgn.value > 0;
    final totalAllocatedSats = viewModel.goals.fold<int>(
      0,
      (sum, g) =>
          sum +
          ((g.savedAmountDouble > 0 && hasRate)
              ? priceService.ngnToSats(g.savedAmountDouble)
              : 0),
    );
    final estNgn = hasRate ? priceService.satsToNgn(totalAllocatedSats) : null;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.primary, Color(0xFF28176C)],
          ),
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.25),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Total Allocated to Goals',
                  style: AppTextStyles.caption(color: Colors.white70),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _OverviewPill(
                      label: '${viewModel.goals.length} Active',
                      color: Colors.white,
                    ),
                    const SizedBox(width: 6),
                    const _OverviewPill(
                      label: '0 Locked',
                      color: Color(0xFFFFD166),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              BitSaveFormatters.formatBtcFromSats(totalAllocatedSats),
              style: GoogleFonts.redHatDisplay(
                color: Colors.white,
                fontSize: 26,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  BitSaveFormatters.formatSats(totalAllocatedSats),
                  style: GoogleFonts.redHatDisplay(
                    color: AppColors.bitcoinOrange,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  estNgn != null
                      ? 'Est. ${BitSaveFormatters.formatNgn(estNgn, estimated: true)}'
                      : 'NGN rate unavailable',
                  style: GoogleFonts.redHatDisplay(
                    color: Colors.white70,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _OverviewPill extends StatelessWidget {
  final String label;
  final Color color;
  const _OverviewPill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: GoogleFonts.redHatDisplay(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

// ── Empty State ──────────────────────────────────────────────────────────────
class _EmptyState extends StatelessWidget {
  final VoidCallback onCreate;
  const _EmptyState({required this.onCreate});

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    final accent = bs.isDark ? AppColors.primaryLight : AppColors.primary;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 110),
      child: BitSaveCard(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.savings_rounded, color: accent, size: 32),
            ),
            const SizedBox(height: 16),
            Text(
              'Your first savings goal starts here.',
              textAlign: TextAlign.center,
              style: AppTextStyles.heading2(color: bs.textPrimary)
                  .copyWith(fontSize: 19),
            ),
            const SizedBox(height: 8),
            Text(
              'Set a target, save Bitcoin consistently and watch your progress grow.',
              textAlign: TextAlign.center,
              style: AppTextStyles.body(color: bs.textSecondary),
            ),
            const SizedBox(height: 22),
            BitSavePrimaryButton(
              label: 'Create a Savings Goal',
              icon: Icons.add_rounded,
              onPressed: onCreate,
            ),
          ],
        ),
      ),
    );
  }
}

class _GoalsLoadingSkeleton extends StatelessWidget {
  const _GoalsLoadingSkeleton();

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    return Column(
      children: List.generate(
        2,
        (_) => Container(
          height: 140,
          margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(
            color: bs.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: bs.border),
          ),
        ),
      ),
    );
  }
}

// ── Goal Card ────────────────────────────────────────────────────────────────
class _GoalCard extends StatelessWidget {
  final BitSaveSavingsGoal goal;
  final GoalsViewModel viewModel;
  const _GoalCard({required this.goal, required this.viewModel});

  IconData _categoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'emergency':
        return Icons.health_and_safety_outlined;
      case 'education':
        return Icons.school_outlined;
      case 'car':
        return Icons.directions_car_outlined;
      case 'housing':
        return Icons.home_outlined;
      case 'business':
        return Icons.business_center_outlined;
      default:
        return Icons.savings_outlined;
    }
  }

  Color _categoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'emergency':
        return const Color(0xFFE57373);
      case 'education':
        return const Color(0xFF4FC3F7);
      case 'car':
        return const Color(0xFFFFB74D);
      case 'housing':
        return const Color(0xFF81C784);
      case 'business':
        return const Color(0xFFBA68C8);
      default:
        return AppColors.primaryLight;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    final accent = bs.isDark ? AppColors.primaryLight : AppColors.primary;
    final catColor = _categoryColor(goal.category);
    final days = viewModel.daysLeft(goal.deadline);
    final isExpired = days == 0 &&
        goal.deadline != null &&
        goal.deadline!.isBefore(DateTime.now());
    final priceService = locator<BitcoinPriceService>();
    final hasRate = priceService.btcPriceNgn.value > 0;
    final savedSats =
        hasRate ? priceService.ngnToSats(goal.savedAmountDouble) : 0;
    final targetSats =
        hasRate ? priceService.ngnToSats(goal.targetAmountDouble) : 0;
    final remainingSats =
        (targetSats - savedSats) > 0 ? (targetSats - savedSats) : 0;
    final displayProgress = goal.progressPercent.clamp(0.0, 1.0);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: bs.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isExpired
              ? AppColors.error.withValues(alpha: 0.45)
              : bs.border,
        ),
        boxShadow: bs.isDark
            ? null
            : [
                BoxShadow(
                  color: const Color(0xFF130E29).withValues(alpha: 0.04),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) =>
                GoalDetailView(goal: goal, goalsViewModel: viewModel),
          ),
        ),
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top badges: category + unlocked badge + menu
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: catColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(_categoryIcon(goal.category),
                        color: catColor, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          goal.name,
                          style: AppTextStyles.heading3(color: bs.textPrimary)
                              .copyWith(fontSize: 16),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Text(
                              goal.category,
                              style: AppTextStyles.caption(color: catColor)
                                  .copyWith(fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: bs.surfaceElevated,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.lock_open_rounded,
                                      size: 11, color: bs.textMuted),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Unlocked',
                                    style: AppTextStyles.label(
                                            color: bs.textSecondary)
                                        .copyWith(fontSize: 10),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    color: bs.surface,
                    icon: Icon(Icons.more_vert, color: bs.textMuted, size: 20),
                    onSelected: (val) async {
                      if (val == 'edit') {
                        viewModel.prefillForm(goal);
                        _showGoalSheet(context, viewModel, editId: goal.id);
                      } else if (val == 'delete') {
                        _confirmDelete(context, viewModel, goal);
                      } else if (val == 'details') {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => GoalDetailView(
                                goal: goal, goalsViewModel: viewModel),
                          ),
                        );
                      }
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: 'details',
                        child: Text('View Details',
                            style: AppTextStyles.body(color: bs.textPrimary)),
                      ),
                      PopupMenuItem(
                        value: 'edit',
                        child: Text('Edit Goal',
                            style: AppTextStyles.body(color: bs.textPrimary)),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text('Archive Goal',
                            style: AppTextStyles.body(color: AppColors.error)),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // BTC primary + NGN secondary
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        hasRate
                            ? BitSaveFormatters.formatBtcFromSats(savedSats)
                            : '₦${_fmt(goal.savedAmountDouble)}',
                        style: AppTextStyles.heading2(color: bs.textPrimary)
                            .copyWith(fontSize: 20),
                      ),
                      Text(
                        hasRate
                            ? '${BitSaveFormatters.formatSats(savedSats)} • Target ${BitSaveFormatters.formatBtcFromSats(targetSats)}'
                            : 'Target ₦${_fmt(goal.targetAmountDouble)}',
                        style: AppTextStyles.caption(color: bs.textSecondary),
                      ),
                    ],
                  ),
                  Text(
                    '${(displayProgress * 100).toStringAsFixed(0)}%',
                    style: AppTextStyles.heading3(color: accent),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: displayProgress,
                  backgroundColor: bs.surfaceElevated,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    isExpired ? AppColors.error : accent,
                  ),
                  minHeight: 8,
                ),
              ),
              const SizedBox(height: 12),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      hasRate
                          ? '${BitSaveFormatters.formatBtcFromSats(remainingSats)} left'
                          : 'Est. ₦${_fmt(goal.targetAmountDouble)}',
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.caption(color: bs.textSecondary),
                    ),
                  ),
                  Text(
                    goal.deadline != null
                        ? '${DateFormat('d MMM y').format(goal.deadline!.toLocal())} • ${isExpired ? 'Expired' : '${days}d left'}'
                        : 'No deadline',
                    style: AppTextStyles.caption(
                      color: isExpired ? AppColors.error : bs.textMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Divider(color: bs.border, height: 1),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => GoalDetailView(
                              goal: goal, goalsViewModel: viewModel),
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: bs.border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        'View Details',
                        style: AppTextStyles.caption(color: bs.textPrimary)
                            .copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => AllocateGoalView(goal: goal),
                        ),
                      ),
                      icon: const Icon(Icons.bolt_rounded, size: 16),
                      label: const Text('Add to Goal'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: accent,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        textStyle: GoogleFonts.redHatDisplay(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _fmt(double v) => NumberFormat('#,##0.00').format(v);
}

// ── Create / Edit Goal Sheet ─────────────────────────────────────────────────
void _showGoalSheet(BuildContext context, GoalsViewModel viewModel,
    {String? editId}) {
  if (editId == null) viewModel.clearForm();
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _GoalSheet(viewModel: viewModel, editId: editId),
  );
}

class _GoalSheet extends StatefulWidget {
  final GoalsViewModel viewModel;
  final String? editId;
  const _GoalSheet({required this.viewModel, this.editId});

  @override
  State<_GoalSheet> createState() => _GoalSheetState();
}

class _GoalSheetState extends State<_GoalSheet> {
  final _formKey = GlobalKey<FormState>();
  final _descriptionController = TextEditingController();
  bool _useSatsInput = false;
  bool _lockPreviewEnabled = false;
  int _lockDurationDays = 90;
  bool _confirmLockTerms = false;

  bool get _isEdit => widget.editId != null;

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  int _computedSats() {
    final raw = widget.viewModel.amountController.text.trim().replaceAll(',', '');
    if (_useSatsInput) {
      return int.tryParse(raw) ?? 0;
    }
    final btc = double.tryParse(raw) ?? 0.0;
    return (btc * 100000000).round();
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final bs = context.bsTheme;
    final accent = bs.isDark ? AppColors.primaryLight : AppColors.primary;
    final sats = _computedSats();
    final priceService = locator<BitcoinPriceService>();
    final hasRate = priceService.btcPriceNgn.value > 0;
    final estNgn = hasRate && sats > 0 ? priceService.satsToNgn(sats) : null;
    final unlockDate = DateTime.now().add(Duration(days: _lockDurationDays));

    return Container(
      padding: EdgeInsets.fromLTRB(
          20, 16, 20, 24 + MediaQuery.of(context).viewInsets.bottom),
      decoration: BoxDecoration(
        color: bs.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: bs.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                _isEdit ? 'Edit Savings Goal' : 'Create a Savings Goal',
                style: AppTextStyles.heading2(color: bs.textPrimary),
              ),
              const SizedBox(height: 4),
              Text(
                'Set your target in Bitcoin and choose an optional lock preview.',
                style: AppTextStyles.caption(color: bs.textSecondary),
              ),
              const SizedBox(height: 18),

              BitSaveInputField(
                controller: vm.nameController,
                label: 'Goal name',
                hint: 'e.g. New Laptop',
                validator: (v) =>
                    (v?.trim().isEmpty ?? true) ? 'Goal name is required' : null,
              ),
              const SizedBox(height: 14),

              // Unit Toggle (BTC / SATS)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _useSatsInput ? 'Target amount (sats)' : 'Target amount (BTC)',
                    style: AppTextStyles.caption(color: bs.textSecondary),
                  ),
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(value: false, label: Text('BTC')),
                      ButtonSegment(value: true, label: Text('SATS')),
                    ],
                    selected: {_useSatsInput},
                    onSelectionChanged: (sel) {
                      setState(() {
                        _useSatsInput = sel.first;
                        vm.amountController.clear();
                      });
                    },
                  ),
                ],
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: vm.amountController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(
                    _useSatsInput ? RegExp(r'\d') : RegExp(r'[\d.]'),
                  ),
                ],
                onChanged: (_) => setState(() {}),
                style: AppTextStyles.body(color: bs.textPrimary),
                decoration: InputDecoration(
                  hintText: _useSatsInput ? '500000' : '0.005',
                  hintStyle: AppTextStyles.body(color: bs.textMuted),
                  filled: true,
                  fillColor: bs.surfaceElevated,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: bs.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: bs.border),
                  ),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Target is required';
                  final parsed = _useSatsInput
                      ? (int.tryParse(v.trim()) ?? 0).toDouble()
                      : (double.tryParse(v.trim()) ?? 0.0);
                  if (parsed <= 0) return 'Enter a valid positive target';
                  return null;
                },
              ),
              if (sats > 0) ...[
                const SizedBox(height: 6),
                Text(
                  '${BitSaveFormatters.formatBtcFromSats(sats)} • ${BitSaveFormatters.formatSats(sats)}${estNgn != null ? ' • Est. ${BitSaveFormatters.formatNgn(estNgn, estimated: true)}' : ''}',
                  style: AppTextStyles.caption(color: AppColors.bitcoinOrange)
                      .copyWith(fontWeight: FontWeight.w600),
                ),
              ],
              const SizedBox(height: 14),

              BitSaveInputField(
                controller: _descriptionController,
                label: 'Description (optional)',
                hint: 'Why are you saving toward this goal?',
                maxLines: 2,
              ),
              const SizedBox(height: 14),

              Text('Category',
                  style: AppTextStyles.caption(color: bs.textSecondary)),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: vm.categories.map((cat) {
                    final isSel = vm.selectedCategory == cat;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(cat),
                        selected: isSel,
                        onSelected: (_) => setState(() => vm.setCategory(cat)),
                        selectedColor: accent,
                        backgroundColor: bs.chipBackground,
                        side: BorderSide(color: isSel ? accent : bs.border),
                        labelStyle: AppTextStyles.caption(
                          color: isSel ? Colors.white : bs.textSecondary,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 14),

              Text('Deadline',
                  style: AppTextStyles.caption(color: bs.textSecondary)),
              const SizedBox(height: 6),
              InkWell(
                onTap: () async {
                  final picked = await showBitSaveCalendar(
                    context: context,
                    initialDate: vm.selectedDeadline ??
                        DateTime.now().add(const Duration(days: 90)),
                    firstDate: DateTime.now().add(const Duration(days: 1)),
                    lastDate: DateTime.now().add(const Duration(days: 3650)),
                    title: 'Goal Deadline',
                  );
                  if (picked != null) {
                    setState(() => vm.setDeadline(picked));
                  }
                },
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  decoration: BoxDecoration(
                    color: bs.surfaceElevated,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: bs.border),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.calendar_today_outlined,
                          color: bs.textSecondary, size: 18),
                      const SizedBox(width: 10),
                      Text(
                        vm.selectedDeadline != null
                            ? DateFormat('d MMMM y')
                                .format(vm.selectedDeadline!)
                            : 'Select target date',
                        style: AppTextStyles.body(
                          color: vm.selectedDeadline != null
                              ? bs.textPrimary
                              : bs.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Savings Lock Option (Transparent Preview)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: bs.surfaceElevated,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: _lockPreviewEnabled ? accent : bs.border,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.lock_outline_rounded,
                                color: accent, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              'Savings Lock (Preview)',
                              style: AppTextStyles.bodyMedium(
                                      color: bs.textPrimary)
                                  .copyWith(fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                        Switch(
                          value: _lockPreviewEnabled,
                          onChanged: (v) => setState(() {
                            _lockPreviewEnabled = v;
                            _confirmLockTerms = false;
                          }),
                        ),
                      ],
                    ),
                    Text(
                      'Proposed lock duration preview. Bitcoin is NOT locked until backend & custody lock architecture is enabled.',
                      style: AppTextStyles.caption(color: AppColors.warning),
                    ),
                    if (_lockPreviewEnabled) ...[
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [30, 90, 180, 365].map((days) {
                          final sel = _lockDurationDays == days;
                          return ChoiceChip(
                            label: Text('$days days'),
                            selected: sel,
                            onSelected: (_) =>
                                setState(() => _lockDurationDays = days),
                            selectedColor: accent,
                            backgroundColor: bs.surface,
                            labelStyle: AppTextStyles.caption(
                              color: sel ? Colors.white : bs.textSecondary,
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 10),
                      BitSaveKeyValueRow(
                        label: 'Target to Lock',
                        value: sats > 0
                            ? BitSaveFormatters.formatBtcFromSats(sats)
                            : '0.00000000 BTC',
                      ),
                      BitSaveKeyValueRow(
                        label: 'Unlock Date (Preview)',
                        value: DateFormat('d MMM y').format(unlockDate),
                      ),
                      const BitSaveKeyValueRow(
                        label: 'Early Withdrawal & Fees',
                        value: 'Pending policy approval',
                      ),
                      CheckboxListTile(
                        value: _confirmLockTerms,
                        onChanged: (v) =>
                            setState(() => _confirmLockTerms = v ?? false),
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        title: Text(
                          'I understand this is a lock preview and funds remain unlocked until lock custody is live.',
                          style: AppTextStyles.caption(color: bs.textSecondary),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 20),

              BitSavePrimaryButton(
                label: _isEdit ? 'Save Changes' : 'Create Savings Goal',
                isLoading: vm.isBusy,
                onPressed: () async {
                  if (!_formKey.currentState!.validate()) return;
                  if (vm.selectedDeadline == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Please select a deadline')),
                    );
                    return;
                  }
                  if (_lockPreviewEnabled && !_confirmLockTerms) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content:
                            Text('Please confirm the lock preview notice.'),
                      ),
                    );
                    return;
                  }
                  // Convert sats input to BTC string if user entered sats
                  if (_useSatsInput) {
                    final btc = sats / 100000000.0;
                    vm.amountController.text = btc.toStringAsFixed(8);
                  }
                  // ignore: use_build_context_synchronously
                  final ok = _isEdit
                      ? await vm.updateGoal(widget.editId!)
                      : await vm.createGoal(context);
                  if (!mounted) return;
                  if (ok) {
                    Navigator.pop(context); // ignore: use_build_context_synchronously
                    ScaffoldMessenger.of(context).showSnackBar( // ignore: use_build_context_synchronously
                      SnackBar(
                        content: Text(
                          _isEdit
                              ? 'Savings goal updated.'
                              : 'Savings goal created!',
                        ),
                      ),
                    );
                  } else if (vm.errorMessage != null) {
                    ScaffoldMessenger.of(context).showSnackBar( // ignore: use_build_context_synchronously
                      SnackBar(content: Text(vm.errorMessage!)),
                    );
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

void _confirmDelete(
    BuildContext context, GoalsViewModel viewModel, BitSaveSavingsGoal goal) {
  final bs = context.bsTheme;
  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: bs.surface,
      title: Text('Archive Goal?',
          style: AppTextStyles.heading3(color: bs.textPrimary)),
      content: Text(
        'Are you sure you want to archive "${goal.name}"? Any Bitcoin balance remains safely in your wallet.',
        style: AppTextStyles.body(color: bs.textSecondary),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () async {
            Navigator.pop(ctx);
            await viewModel.deleteGoal(goal.id);
          },
          child: const Text('Archive', style: TextStyle(color: AppColors.error)),
        ),
      ],
    ),
  );
}

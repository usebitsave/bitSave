import 'package:bitSave/state.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:stacked/stacked.dart';
import '../../../app/app.locator.dart';
import '../../../core/data/models/api_models.dart';
import '../../../services/bitcoin_price_service.dart';
import '../../../services/breez_wallet_service.dart';
import '../../../services/goals_service.dart';
import '../../../services/notifications_service.dart';
import '../../common/app_theme.dart';
import '../../components/bitsave_components.dart';
import '../../components/profile_picture.dart';
import '../deposit/deposit_currency_view.dart';
import '../goals/goal_detail_view.dart';
import '../goals/goals_viewmodel.dart';
import '../notifications/notifications_view.dart';
import '../withdraw/withdraw_naira_view.dart';
import 'balance_overview_view.dart';
import 'dashboard_viewmodel.dart';

class DashboardView extends StackedView<DashboardViewModel> {
  final VoidCallback? onViewGoals;
  final VoidCallback? onOpenProfile;
  const DashboardView({super.key, this.onViewGoals, this.onOpenProfile});

  @override
  DashboardViewModel viewModelBuilder(BuildContext context) =>
      DashboardViewModel();

  @override
  Widget builder(
      BuildContext context, DashboardViewModel viewModel, Widget? child) {
    final bs = context.bsTheme;
    return Scaffold(
      backgroundColor: bs.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => viewModel.refreshData(),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
            // Cap content width so the layout stays balanced on large
            // screens/tablets instead of stretching edge to edge.
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildWelcomeHeader(context),
                    const SizedBox(height: 20),
                    _CurrencyBalanceCarousel(viewModel: viewModel),
                    const SizedBox(height: 20),
                    _buildQuickActionsSection(context),
                    const SizedBox(height: 24),
                    _buildSavingsGoalsSection(context),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _timeGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  Widget _buildWelcomeHeader(BuildContext context) {
    final bs = context.bsTheme;

    return ValueListenableBuilder(
      valueListenable: profile,
      builder: (context, currentUser, _) {
        String name = 'Saver';
        if (currentUser.firstName?.isNotEmpty == true) {
          name = currentUser.firstName!;
        } else if (currentUser.username?.isNotEmpty == true) {
          name = currentUser.username!;
        } else if (currentUser.email?.isNotEmpty == true) {
          name = currentUser.email!.split('@').first;
        }
        return Row(
          children: [
            GestureDetector(
              onTap: onOpenProfile,
              child: ProfilePicture(size: 46, fallbackLabel: name),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${_timeGreeting()}, $name',
                    style: AppTextStyles.heading3(color: bs.textPrimary)
                        .copyWith(fontSize: 17, fontWeight: FontWeight.w700),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            ValueListenableBuilder<List<AppNotificationItem>>(
              valueListenable: NotificationsService.instance.notifications,
              builder: (context, items, _) {
                final hasUnread = items.any((n) => !n.isRead);
                return IconButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const NotificationsView(),
                      ),
                    );
                  },
                  icon: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Icon(Icons.notifications_none_rounded,
                          color: bs.textPrimary, size: 22),
                      if (hasUnread)
                        Positioned(
                          right: 0,
                          top: 0,
                          child: Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: AppColors.primaryLight,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                    ],
                  ),
                  tooltip: 'Notifications',
                );
              },
            ),
          ],
        );
      },
    );
  }

  Widget _buildQuickActionsSection(BuildContext context) {
    final bs = context.bsTheme;
    final accent = bs.isDark ? AppColors.primaryLight : AppColors.primary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick Actions',
          style: AppTextStyles.heading3(color: bs.textPrimary),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _QuickActionTile(
              icon: Icons.add_rounded,
              label: 'Deposit',
              color: accent,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const DepositCurrencyView()),
              ),
            ),
            const SizedBox(width: 12),
            _QuickActionTile(
              icon: Icons.savings_rounded,
              label: 'Save',
              color: accent,
              onTap: onViewGoals ?? () {},
            ),
            const SizedBox(width: 12),
            _QuickActionTile(
              icon: Icons.account_balance_rounded,
              label: 'Withdraw',
              color: accent,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const WithdrawNairaView()),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSavingsGoalsSection(BuildContext context) {
    final bs = context.bsTheme;
    final accent = bs.isDark ? AppColors.primaryLight : AppColors.primary;
    final goalsService = locator<GoalsService>();
    final priceService = locator<BitcoinPriceService>();

    return ValueListenableBuilder<List<BitSaveSavingsGoal>>(
      valueListenable: goalsService.goals,
      builder: (context, goals, _) {
        final ngnRate = priceService.btcPriceNgn.value;
        final hasRate = ngnRate > 0;
        final totalAllocatedSats = goals.fold<int>(
          0,
          (sum, g) =>
              sum +
              ((g.savedAmountDouble > 0 && hasRate)
                  ? priceService.ngnToSats(g.savedAmountDouble)
                  : 0),
        );
        final estNgn =
            hasRate ? priceService.satsToNgn(totalAllocatedSats) : null;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Savings Goals',
                  style: AppTextStyles.heading3(color: bs.textPrimary),
                ),
                TextButton(
                  onPressed: onViewGoals,
                  style: TextButton.styleFrom(
                    foregroundColor: accent,
                    minimumSize: const Size(44, 36),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  child: Text(
                    'View All Goals',
                    style: AppTextStyles.caption(color: accent)
                        .copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (goals.isEmpty)
              BitSaveCard(
                onTap: onViewGoals,
                child: Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(Icons.flag_rounded, color: accent, size: 22),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Start your first Bitcoin goal',
                            style:
                                AppTextStyles.bodyMedium(color: bs.textPrimary)
                                    .copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Save steadily toward rent, emergencies, or long-term milestones.',
                            style:
                                AppTextStyles.caption(color: bs.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(Icons.arrow_forward_ios_rounded,
                        size: 16, color: bs.textMuted),
                  ],
                ),
              )
            else ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${goals.length} active ${goals.length == 1 ? 'goal' : 'goals'}',
                        style: AppTextStyles.caption(color: bs.textSecondary),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        BitSaveFormatters.formatBtcFromSats(totalAllocatedSats),
                        style: AppTextStyles.heading3(color: bs.textPrimary),
                      ),
                    ],
                  ),
                  if (estNgn != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: bs.surfaceElevated,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'Est. ${BitSaveFormatters.formatNgn(estNgn, estimated: true)}',
                        style: AppTextStyles.caption(
                                color: AppColors.bitcoinOrange)
                            .copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              ...goals.take(2).map(
                (goal) {
                  final targetSats = hasRate
                      ? priceService.ngnToSats(goal.targetAmountDouble)
                      : 0;
                  final savedSats = hasRate
                      ? priceService.ngnToSats(goal.savedAmountDouble)
                      : 0;
                  final progress = goal.progressPercent.clamp(0.0, 1.0);

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: BitSaveCard(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => GoalDetailView(
                            goal: goal,
                            goalsViewModel: GoalsViewModel()..init(),
                          ),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  goal.name,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.bodyMedium(
                                          color: bs.textPrimary)
                                      .copyWith(fontWeight: FontWeight.w700),
                                ),
                              ),
                              Text(
                                '${(progress * 100).toStringAsFixed(0)}%',
                                style: AppTextStyles.caption(color: accent)
                                    .copyWith(fontWeight: FontWeight.w700),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            hasRate
                                ? '${BitSaveFormatters.formatBtcFromSats(savedSats)} of ${BitSaveFormatters.formatBtcFromSats(targetSats)}'
                                : 'Target ${BitSaveFormatters.formatNgn(goal.targetAmountDouble)}',
                            style:
                                AppTextStyles.caption(color: bs.textSecondary),
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: progress,
                              minHeight: 6,
                              backgroundColor: bs.surfaceElevated,
                              color: accent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ],
        );
      },
    );
  }
}

class _CurrencyBalanceCarousel extends StatefulWidget {
  final DashboardViewModel viewModel;
  const _CurrencyBalanceCarousel({required this.viewModel});

  @override
  State<_CurrencyBalanceCarousel> createState() =>
      _CurrencyBalanceCarouselState();
}

class _CurrencyBalanceCarouselState extends State<_CurrencyBalanceCarousel> {
  late final PageController _pageController;
  int _currentPage = 0;
  bool _hideBalance = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 1.0);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _jumpToCurrency(BalanceCurrency currency) {
    final index = BalanceCurrency.values.indexOf(currency);
    if (index >= 0 && _pageController.hasClients) {
      _pageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    }
    setState(() => _currentPage = index);
  }

  Future<void> _openOverview() async {
    final selected = await Navigator.of(context).push<BalanceCurrency>(
      MaterialPageRoute(
        builder: (_) => BalanceOverviewView(
          initialCurrency: BalanceCurrency.values[_currentPage],
          initialHidden: _hideBalance,
          onToggleHidden: (val) {
            if (mounted) setState(() => _hideBalance = val);
          },
        ),
      ),
    );
    if (selected != null && mounted) {
      _jumpToCurrency(selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    final breez = locator<BreezWalletService>();
    final priceService = locator<BitcoinPriceService>();
    final confirmedSats = breez.confirmedSats;
    final ngnRate = priceService.btcPriceNgn.value;
    final usdRate = priceService.btcPriceUsd.value;
    final lastUpdated = priceService.lastUpdated.value;

    final btcVal = confirmedSats / 100000000.0;
    final estNgn = ngnRate > 0 ? btcVal * ngnRate : null;
    final estUsd = usdRate > 0 ? btcVal * usdRate : null;

    final rateTimeText = lastUpdated != null
        ? 'Rate updated ${lastUpdated.hour.toString().padLeft(2, '0')}:${lastUpdated.minute.toString().padLeft(2, '0')}'
        : 'Exchange rate awaiting sync';

    final cards = [
      _BalanceCarouselCardData(
        currency: BalanceCurrency.ngn,
        badge: 'NGN',
        symbol: '₦',
        title: 'Naira Equivalent',
        value: _hideBalance
            ? '••••••••'
            : (estNgn != null
                ? BitSaveFormatters.formatNgn(estNgn, estimated: true)
                : 'Rate unavailable'),
        subtitle: _hideBalance
            ? 'Balance hidden'
            : 'Est. from ${BitSaveFormatters.formatSats(confirmedSats)}',
        footer: rateTimeText,
      ),
      _BalanceCarouselCardData(
        currency: BalanceCurrency.usd,
        badge: 'USD',
        symbol: '\$',
        title: 'US Dollar Equivalent',
        value: _hideBalance
            ? '••••••••'
            : (estUsd != null
                ? BitSaveFormatters.formatUsd(estUsd, estimated: true)
                : 'Rate unavailable'),
        subtitle: _hideBalance
            ? 'Balance hidden'
            : (usdRate > 0
                ? '1 BTC ≈ ${BitSaveFormatters.formatUsd(usdRate)}'
                : 'USD exchange rate unavailable'),
        footer: rateTimeText,
      ),
      _BalanceCarouselCardData(
        currency: BalanceCurrency.btc,
        badge: 'BTC',
        symbol: '₿',
        title: 'Bitcoin Balance',
        value: _hideBalance
            ? '••••••••'
            : BitSaveFormatters.formatBtcFromSats(confirmedSats),
        subtitle: _hideBalance
            ? 'Balance hidden'
            : (estNgn != null
                ? 'Est. ${BitSaveFormatters.formatNgn(estNgn, estimated: true)}'
                : BitSaveFormatters.formatSats(confirmedSats)),
        footer: 'Tap card for all currencies',
      ),
      _BalanceCarouselCardData(
        currency: BalanceCurrency.sats,
        badge: 'SATS',
        symbol: '丰',
        title: 'Satoshi Balance',
        value: _hideBalance
            ? '••••••••'
            : BitSaveFormatters.formatSats(confirmedSats),
        subtitle: _hideBalance
            ? 'Balance hidden'
            : (estNgn != null
                ? 'Est. ${BitSaveFormatters.formatNgn(estNgn, estimated: true)}'
                : BitSaveFormatters.formatBtcFromSats(confirmedSats)),
        footer: '1 BTC = 100,000,000 sats',
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Your Savings Balance',
              style: AppTextStyles.caption(color: bs.textSecondary)
                  .copyWith(fontWeight: FontWeight.w600),
            ),
            TextButton.icon(
              onPressed: () => setState(() => _hideBalance = !_hideBalance),
              style: TextButton.styleFrom(
                foregroundColor: bs.textSecondary,
                minimumSize: const Size(64, 36),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                textStyle: AppTextStyles.caption(color: bs.textSecondary)
                    .copyWith(fontWeight: FontWeight.w600),
              ),
              icon: Icon(
                _hideBalance
                    ? Icons.visibility_off_rounded
                    : Icons.visibility_rounded,
                size: 16,
              ),
              label: Text(_hideBalance ? 'Show' : 'Hide'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            // Card height follows available width (clamped) instead of a
            // fixed height that overflows at large text scales.
            final cardHeight =
                (constraints.maxWidth * 0.47).clamp(164.0, 196.0);
            return SizedBox(
              height: cardHeight,
              child: PageView.builder(
                controller: _pageController,
                itemCount: cards.length,
                onPageChanged: (index) => setState(() => _currentPage = index),
                itemBuilder: (context, index) {
                  final card = cards[index];
                  return GestureDetector(
                    onTap: _openOverview,
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: bs.surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: bs.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: bs.surfaceElevated,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      card.symbol,
                                      style: GoogleFonts.redHatDisplay(
                                        color: bs.textPrimary,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      card.badge,
                                      style: GoogleFonts.redHatDisplay(
                                        color: bs.textPrimary,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Overview',
                                    style: GoogleFonts.redHatDisplay(
                                      color: bs.textMuted,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Icon(Icons.open_in_new_rounded,
                                      color: bs.textMuted, size: 14),
                                ],
                              ),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                card.title,
                                style: GoogleFonts.redHatDisplay(
                                  color: bs.textSecondary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 4),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  card.value,
                                  style: GoogleFonts.redHatDisplay(
                                    color: bs.textPrimary,
                                    fontSize: 28,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: Text(
                                  card.subtitle,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.redHatDisplay(
                                    color: bs.textSecondary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                card.footer,
                                style: GoogleFonts.redHatDisplay(
                                  color: bs.textMuted,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            );
          },
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(cards.length, (index) {
            final active = index == _currentPage;
            final activeColor =
                bs.isDark ? AppColors.primaryLight : AppColors.primary;
            return Semantics(
              button: true,
              label: 'Show ${cards[index].badge} balance',
              child: GestureDetector(
                onTap: () => _jumpToCurrency(cards[index].currency),
                child: SizedBox(
                  width: 28,
                  height: 28,
                  child: Center(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: active ? 20 : 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: active ? activeColor : bs.border,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}

class _BalanceCarouselCardData {
  final BalanceCurrency currency;
  final String badge;
  final String symbol;
  final String title;
  final String value;
  final String subtitle;
  final String footer;

  const _BalanceCarouselCardData({
    required this.currency,
    required this.badge,
    required this.symbol,
    required this.title,
    required this.value,
    required this.subtitle,
    required this.footer,
  });
}

class _QuickActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
            decoration: BoxDecoration(
              color: bs.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: bs.border),
              // Flat in both themes — no shadow.
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: color, size: 21),
                ),
                const SizedBox(height: 8),
                Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption(color: bs.textPrimary)
                      .copyWith(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../app/app.locator.dart';
import '../../../services/bitcoin_price_service.dart';
import '../../../services/breez_wallet_service.dart';
import '../../common/app_theme.dart';
import '../../components/bitsave_components.dart';

enum BalanceCurrency { ngn, usd, btc, sats }

/// Detailed Balance Overview showing all 4 currencies (NGN, USD, BTC, SATS),
/// live exchange-rate context, hide/reveal toggle, and currency selection.
class BalanceOverviewView extends StatefulWidget {
  final BalanceCurrency initialCurrency;
  final bool initialHidden;
  final ValueChanged<BalanceCurrency>? onSelectCurrency;
  final ValueChanged<bool>? onToggleHidden;

  const BalanceOverviewView({
    super.key,
    required this.initialCurrency,
    this.initialHidden = false,
    this.onSelectCurrency,
    this.onToggleHidden,
  });

  @override
  State<BalanceOverviewView> createState() => _BalanceOverviewViewState();
}

class _BalanceOverviewViewState extends State<BalanceOverviewView> {
  late BalanceCurrency _selected;
  late bool _hidden;

  @override
  void initState() {
    super.initState();
    _selected = widget.initialCurrency;
    _hidden = widget.initialHidden;
  }

  void _select(BalanceCurrency currency) {
    setState(() => _selected = currency);
    widget.onSelectCurrency?.call(currency);
    Navigator.of(context).pop(currency);
  }

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    final breez = locator<BreezWalletService>();
    final priceService = locator<BitcoinPriceService>();
    final confirmedSats = breez.confirmedSats;
    final btcVal = confirmedSats / 100000000.0;
    final ngnRate = priceService.btcPriceNgn.value;
    final usdRate = priceService.btcPriceUsd.value;
    final lastUpdated = priceService.lastUpdated.value;

    final estNgn = ngnRate > 0 ? btcVal * ngnRate : null;
    final estUsd = usdRate > 0 ? btcVal * usdRate : null;

    final rateTimestamp = lastUpdated != null
        ? 'Updated ${lastUpdated.hour.toString().padLeft(2, '0')}:${lastUpdated.minute.toString().padLeft(2, '0')}'
        : 'Exchange rate unavailable';

    return Scaffold(
      backgroundColor: bs.background,
      appBar: BitSaveAppBar(
        title: 'Balance Overview',
        actions: [
          IconButton(
            onPressed: () {
              setState(() => _hidden = !_hidden);
              widget.onToggleHidden?.call(_hidden);
            },
            icon: Icon(
              _hidden
                  ? Icons.visibility_off_rounded
                  : Icons.visibility_rounded,
              color: bs.textPrimary,
            ),
            tooltip: _hidden ? 'Show balances' : 'Hide balances',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.base),
        children: [
          Text(
            'Your total Bitcoin savings expressed across supported display units. Tap any currency to feature it on your Home dashboard.',
            style: AppTextStyles.caption(color: bs.textSecondary),
          ),
          const SizedBox(height: AppSpacing.base),
          _CurrencyOverviewTile(
            code: 'NGN',
            name: 'Nigerian Naira (Estimated)',
            symbol: '₦',
            value: _hidden
                ? '••••••••'
                : (estNgn != null
                    ? BitSaveFormatters.formatNgn(estNgn, estimated: true)
                    : 'Rate unavailable'),
            contextNote: ngnRate > 0
                ? '1 BTC ≈ ${BitSaveFormatters.formatNgn(ngnRate)} • $rateTimestamp'
                : 'Live NGN/BTC rate unavailable',
            accentColor: AppColors.primaryLight,
            selected: _selected == BalanceCurrency.ngn,
            onTap: () => _select(BalanceCurrency.ngn),
          ),
          const SizedBox(height: AppSpacing.md),
          _CurrencyOverviewTile(
            code: 'USD',
            name: 'US Dollar (Estimated)',
            symbol: '\$',
            value: _hidden
                ? '••••••••'
                : (estUsd != null
                    ? BitSaveFormatters.formatUsd(estUsd, estimated: true)
                    : 'Rate unavailable'),
            contextNote: usdRate > 0
                ? '1 BTC ≈ ${BitSaveFormatters.formatUsd(usdRate)} • $rateTimestamp'
                : 'Live USD/BTC rate unavailable',
            accentColor: AppColors.success,
            selected: _selected == BalanceCurrency.usd,
            onTap: () => _select(BalanceCurrency.usd),
          ),
          const SizedBox(height: AppSpacing.md),
          _CurrencyOverviewTile(
            code: 'BTC',
            name: 'Bitcoin',
            symbol: '₿',
            value: _hidden
                ? '••••••••'
                : BitSaveFormatters.formatBtcFromSats(confirmedSats),
            contextNote: estNgn != null
                ? 'Estimated value: ${BitSaveFormatters.formatNgn(estNgn, estimated: true)}'
                : 'Underlying Bitcoin balance',
            accentColor: AppColors.bitcoinOrange,
            selected: _selected == BalanceCurrency.btc,
            onTap: () => _select(BalanceCurrency.btc),
          ),
          const SizedBox(height: AppSpacing.md),
          _CurrencyOverviewTile(
            code: 'SATS',
            name: 'Satoshis',
            symbol: '丰',
            value: _hidden
                ? '••••••••'
                : BitSaveFormatters.formatSats(confirmedSats),
            contextNote: '1 BTC = 100,000,000 sats',
            accentColor: AppColors.info,
            selected: _selected == BalanceCurrency.sats,
            onTap: () => _select(BalanceCurrency.sats),
          ),
          const SizedBox(height: AppSpacing.lg),
          BitSaveInfoBanner(
            message:
                'All four cards reflect your single Bitcoin savings balance (${_hidden ? 'hidden' : BitSaveFormatters.formatSats(confirmedSats)}). NGN and USD figures are estimates based on current market rates.',
            icon: Icons.info_outline_rounded,
            color: AppColors.info,
          ),
        ],
      ),
    );
  }
}

class _CurrencyOverviewTile extends StatelessWidget {
  final String code;
  final String name;
  final String symbol;
  final String value;
  final String contextNote;
  final Color accentColor;
  final bool selected;
  final VoidCallback onTap;

  const _CurrencyOverviewTile({
    required this.code,
    required this.name,
    required this.symbol,
    required this.value,
    required this.contextNote,
    required this.accentColor,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    final activeBorder = bs.isDark ? AppColors.primaryLight : AppColors.primary;

    return BitSaveCard(
      onTap: onTap,
      border: Border.all(
        color: selected ? activeBorder : bs.border,
        width: selected ? 1.6 : 1,
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(
              child: Text(
                symbol,
                style: GoogleFonts.redHatDisplay(
                  color: accentColor,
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
                Row(
                  children: [
                    Text(
                      code,
                      style: AppTextStyles.label(color: accentColor),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        name,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.caption(color: bs.textSecondary),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: AppTextStyles.heading2(color: bs.textPrimary)
                      .copyWith(fontSize: 19),
                ),
                const SizedBox(height: 2),
                Text(
                  contextNote,
                  style: AppTextStyles.caption(color: bs.textMuted)
                      .copyWith(fontSize: 11),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            selected
                ? Icons.check_circle_rounded
                : Icons.chevron_right_rounded,
            color: selected ? activeBorder : bs.textMuted,
            size: 22,
          ),
        ],
      ),
    );
  }
}

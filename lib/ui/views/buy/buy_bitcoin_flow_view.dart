import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../app/app.locator.dart';
import '../../../core/data/models/api_models.dart';
import '../../../services/bitcoin_price_service.dart';
import '../../../services/goals_service.dart';
import '../../../services/wallet_service.dart';
import '../../common/app_theme.dart';
import '../../components/bitsave_components.dart';

enum _BuyStep {
  amount,
  quote,
  depositMethod,
  bankInstructions,
  pending,
  receipt,
}

class BuyBitcoinFlowView extends StatefulWidget {
  final String? preselectedGoalId;
  const BuyBitcoinFlowView({super.key, this.preselectedGoalId});

  @override
  State<BuyBitcoinFlowView> createState() => _BuyBitcoinFlowViewState();
}

class _BuyBitcoinFlowViewState extends State<BuyBitcoinFlowView> {
  final _walletService = locator<WalletService>();
  final _priceService = locator<BitcoinPriceService>();
  final _goalsService = locator<GoalsService>();

  final _amountController = TextEditingController();
  _BuyStep _step = _BuyStep.amount;
  String? _selectedGoalId;
  String _selectedMethod = 'bank_transfer';

  bool _isLoading = false;
  BitSaveQuote? _quote;
  BitSaveTransaction? _transaction;
  int _countdown = 0;
  Timer? _timer;

  static const double _minNgn = 1000;
  static const double _maxNgn = 5000000;

  @override
  void initState() {
    super.initState();
    _selectedGoalId = widget.preselectedGoalId;
    _priceService.fetchPrice();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _amountController.dispose();
    super.dispose();
  }

  double get _enteredAmount =>
      double.tryParse(_amountController.text.replaceAll(',', '').trim()) ?? 0.0;

  Future<void> _fetchQuote() async {
    final amt = _enteredAmount;
    if (amt < _minNgn || amt > _maxNgn) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Enter an amount between ₦${NumberFormat('#,##0').format(_minNgn)} and ₦${NumberFormat('#,##0').format(_maxNgn)}.',
          ),
        ),
      );
      return;
    }

    setState(() => _isLoading = true);
    final quote = await _walletService.getQuote(amountNgn: amt);
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (quote == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not fetch conversion quote. Please try again.'),
        ),
      );
      return;
    }

    _startCountdown(quote);
    setState(() {
      _quote = quote;
      _step = _BuyStep.quote;
    });
  }

  void _startCountdown(BitSaveQuote quote) {
    _timer?.cancel();
    int secs = 60;
    if (quote.expiresAt != null) {
      final diff = quote.expiresAt!.difference(DateTime.now()).inSeconds;
      if (diff > 0) secs = diff;
    }
    _countdown = secs;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_countdown <= 1) {
        t.cancel();
        setState(() => _countdown = 0);
      } else {
        setState(() => _countdown--);
      }
    });
  }

  Future<void> _initiateDeposit() async {
    if (_quote == null) return;
    setState(() => _isLoading = true);
    final tx = await _walletService.initiateDeposit(
      amountNgn: _enteredAmount,
      quoteId: _quote!.id,
      goalId: _selectedGoalId,
    );
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (tx == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not create deposit order. Please try again.'),
        ),
      );
      return;
    }

    setState(() {
      _transaction = tx;
      _step = _BuyStep.bankInstructions;
    });
  }

  Future<void> _refreshStatus() async {
    setState(() => _isLoading = true);
    await _walletService.fetchTransactions();
    if (!mounted) return;
    if (_transaction != null) {
      final updated = _walletService.transactions
          .where((t) => t.id == _transaction!.id)
          .firstOrNull;
      if (updated != null) {
        _transaction = updated;
      }
    }
    setState(() {
      _isLoading = false;
      if (_transaction?.status.toLowerCase() == 'completed') {
        _step = _BuyStep.receipt;
      }
    });
  }

  void _handleBack() {
    switch (_step) {
      case _BuyStep.amount:
        Navigator.of(context).pop();
        break;
      case _BuyStep.quote:
        setState(() => _step = _BuyStep.amount);
        break;
      case _BuyStep.depositMethod:
        setState(() => _step = _BuyStep.quote);
        break;
      case _BuyStep.bankInstructions:
        setState(() => _step = _BuyStep.depositMethod);
        break;
      case _BuyStep.pending:
      case _BuyStep.receipt:
        Navigator.of(context).pop();
        break;
    }
  }

  String get _stepTitle => switch (_step) {
        _BuyStep.amount => 'Deposit Naira',
        _BuyStep.quote => 'Review Conversion Quote',
        _BuyStep.depositMethod => 'Select Deposit Method',
        _BuyStep.bankInstructions => 'Naira Deposit Instructions',
        _BuyStep.pending => 'Deposit Status',
        _BuyStep.receipt => 'Deposit Receipt',
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.bsTheme.background,
      appBar: BitSaveAppBar(title: _stepTitle, onBack: _handleBack),
      body: switch (_step) {
        _BuyStep.amount => _buildAmountStep(),
        _BuyStep.quote => _buildQuoteStep(),
        _BuyStep.depositMethod => _buildDepositMethodStep(),
        _BuyStep.bankInstructions => _buildBankInstructionsStep(),
        _BuyStep.pending => _buildPendingStep(),
        _BuyStep.receipt => _buildReceiptStep(),
      },
    );
  }

  Widget _buildAmountStep() {
    final goals = _goalsService.goals.value;
    final hasRate = _priceService.btcPriceNgn.value > 0;
    final estSats = hasRate ? _priceService.ngnToSats(_enteredAmount) : null;

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.base),
      children: [
        const BitSaveInfoBanner(
          message:
              'Development Preview: Backend quote and deposit endpoints currently return simulated MavaPay responses.',
          icon: Icons.science_outlined,
          color: AppColors.info,
        ),
        const SizedBox(height: AppSpacing.base),
        BitSaveInputField(
          controller: _amountController,
          label: 'Amount in Naira (NGN)',
          hint: 'e.g. 25000',
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Minimum: ₦1,000 • Maximum: ₦5,000,000',
          style: AppTextStyles.caption(),
        ),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [5000, 10000, 25000, 50000, 100000].map((amt) {
            return ChoiceChip(
              label: Text('₦${NumberFormat('#,##0').format(amt)}'),
              selected: _enteredAmount == amt.toDouble(),
              onSelected: (_) {
                _amountController.text = amt.toString();
                setState(() {});
              },
              backgroundColor: AppColors.surfaceElevated,
              selectedColor: AppColors.primaryLight,
              labelStyle: AppTextStyles.caption(color: Colors.white),
            );
          }).toList(),
        ),
        const SizedBox(height: AppSpacing.base),
        BitSaveCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Estimated Bitcoin', style: AppTextStyles.caption()),
              const SizedBox(height: 4),
              Text(
                estSats != null
                    ? BitSaveFormatters.formatSats(estSats)
                    : 'Exchange rate unavailable',
                style: AppTextStyles.heading2(color: AppColors.bitcoinOrange),
              ),
              if (estSats != null)
                Text(
                  '${BitSaveFormatters.formatBtcFromSats(estSats)} (Estimated)',
                  style: AppTextStyles.caption(),
                ),
            ],
          ),
        ),
        if (goals.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.base),
          BitSaveCard(
            child: DropdownButtonFormField<String?>(
              value: _selectedGoalId,
              dropdownColor: AppColors.surfaceElevated,
              decoration: const InputDecoration(
                labelText: 'Link to Savings Goal (Optional)',
                labelStyle: TextStyle(color: Colors.white70),
                border: InputBorder.none,
              ),
              style: AppTextStyles.body(),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('General Bitcoin Wallet'),
                ),
                ...goals.map((g) => DropdownMenuItem<String?>(
                      value: g.id,
                      child: Text(g.name),
                    )),
              ],
              onChanged: (v) => setState(() => _selectedGoalId = v),
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.xl),
        BitSavePrimaryButton(
          label: 'Continue to Quote',
          isLoading: _isLoading,
          onPressed: _fetchQuote,
        ),
      ],
    );
  }

  Widget _buildQuoteStep() {
    final q = _quote!;
    final expired = _countdown <= 0;
    final fiatAmt = double.tryParse(q.fiatAmount) ?? 0.0;
    final feeAmt = double.tryParse(q.fee) ?? 0.0;
    final totalPayable = fiatAmt + feeAmt;

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.base),
      children: [
        BitSaveCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Conversion Quote', style: AppTextStyles.heading3()),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: (expired ? AppColors.error : AppColors.warning)
                          .withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      expired ? 'Quote Expired' : 'Expires in ${_countdown}s',
                      style: AppTextStyles.label(
                        color: expired ? AppColors.error : AppColors.warning,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              BitSaveKeyValueRow(
                label: 'Naira Amount',
                value: BitSaveFormatters.formatNgn(fiatAmt),
              ),
              BitSaveKeyValueRow(
                label: 'Expected BTC',
                value: BitSaveFormatters.formatBtcFromSats(q.btcAmountSats),
              ),
              BitSaveKeyValueRow(
                label: 'Expected Sats',
                value: BitSaveFormatters.formatSats(q.btcAmountSats),
                valueColor: AppColors.bitcoinOrange,
              ),
              BitSaveKeyValueRow(
                label: 'Exchange Rate (Est.)',
                value: '₦${q.exchangeRate}/BTC',
              ),
              BitSaveKeyValueRow(
                label: 'Provider / Rate Source',
                value: q.provider,
              ),
              BitSaveKeyValueRow(
                label: 'Provider & Conversion Fee',
                value: BitSaveFormatters.formatNgn(feeAmt),
              ),
              const BitSaveKeyValueRow(
                label: 'Network Fee',
                value: 'Included / per provider',
              ),
              const Divider(color: AppColors.borderDark, height: 24),
              BitSaveKeyValueRow(
                label: 'Total Payable',
                value: BitSaveFormatters.formatNgn(totalPayable),
                bold: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        if (expired)
          BitSavePrimaryButton(
            label: 'Refresh Quote',
            isLoading: _isLoading,
            onPressed: _fetchQuote,
          )
        else
          BitSavePrimaryButton(
            label: 'Continue',
            onPressed: () => setState(() => _step = _BuyStep.depositMethod),
          ),
      ],
    );
  }

  Widget _buildDepositMethodStep() {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.base),
      children: [
        const BitSaveInfoBanner(
          message:
              'Payment methods are supplied by the backend provider (MavaPay integration).',
          icon: Icons.account_balance_rounded,
          color: AppColors.info,
        ),
        const SizedBox(height: AppSpacing.base),
        BitSaveCard(
          border: Border.all(
            color: _selectedMethod == 'bank_transfer'
                ? AppColors.primaryLight
                : AppColors.borderDark,
            width: 1.5,
          ),
          onTap: () => setState(() => _selectedMethod = 'bank_transfer'),
          child: Row(
            children: [
              const Icon(Icons.account_balance_rounded,
                  color: AppColors.primaryLight, size: 28),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Nigerian Bank Transfer', style: AppTextStyles.heading3()),
                    Text(
                      'Transfer exact Naira amount via bank app or USSD',
                      style: AppTextStyles.caption(),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.check_circle_rounded, color: AppColors.primaryLight),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        BitSavePrimaryButton(
          label: 'Get Transfer Instructions',
          isLoading: _isLoading,
          onPressed: _initiateDeposit,
        ),
      ],
    );
  }

  Widget _buildBankInstructionsStep() {
    final tx = _transaction!;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.base),
      children: [
        const BitSaveInfoBanner(
          message:
              'Assigned virtual account details must come from the backend/MavaPay provider. Do not transfer funds until live provider details are supplied.',
          icon: Icons.warning_amber_rounded,
          color: AppColors.warning,
        ),
        const SizedBox(height: AppSpacing.base),
        BitSaveCopyRow(
          label: 'Bank Name',
          value: 'Awaiting backend provider assignment',
        ),
        const SizedBox(height: AppSpacing.sm),
        BitSaveCopyRow(
          label: 'Account Name',
          value: 'Awaiting backend provider assignment',
        ),
        const SizedBox(height: AppSpacing.sm),
        BitSaveCopyRow(
          label: 'Account Number',
          value: tx.providerTransactionId.isNotEmpty
              ? tx.providerTransactionId
              : 'Awaiting virtual account assignment',
        ),
        const SizedBox(height: AppSpacing.sm),
        BitSaveCopyRow(
          label: 'Exact Amount to Transfer',
          value: BitSaveFormatters.formatNgn(double.tryParse(tx.fiatAmount) ?? 0.0),
        ),
        const SizedBox(height: AppSpacing.sm),
        BitSaveCopyRow(
          label: 'Payment Reference',
          value: (tx.idempotencyKey != null && tx.idempotencyKey!.isNotEmpty)
              ? tx.idempotencyKey!
              : tx.id,
        ),
        const SizedBox(height: AppSpacing.base),
        Text(
          'After completing the bank transfer in your banking app, return to BitSave and tap "I Have Made the Transfer" to check settlement status.',
          style: AppTextStyles.caption(),
        ),
        const SizedBox(height: AppSpacing.lg),
        BitSavePrimaryButton(
          label: 'I Have Made the Transfer',
          onPressed: () => setState(() => _step = _BuyStep.pending),
        ),
      ],
    );
  }

  Widget _buildPendingStep() {
    final tx = _transaction!;
    final updatedStr = tx.updatedAt != null
        ? DateFormat('MMM d, y • HH:mm:ss').format(tx.updatedAt!.toLocal())
        : 'Just now';

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.base),
      children: [
        BitSaveCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Order Status', style: AppTextStyles.heading3()),
                  BitSaveStatusBadge(status: tx.status),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              _StageTile(title: '1. Awaiting payment', active: true),
              _StageTile(
                title: '2. Payment received',
                active: tx.status.toLowerCase() != 'awaiting_payment' &&
                    tx.status.toLowerCase() != 'pending',
              ),
              _StageTile(
                title: '3. Buying Bitcoin',
                active: tx.status.toLowerCase() == 'buying_bitcoin' ||
                    tx.status.toLowerCase() == 'completed',
              ),
              _StageTile(
                title: '4. Delivering Bitcoin',
                active: tx.status.toLowerCase() == 'completed',
              ),
              const Divider(color: AppColors.borderDark, height: 24),
              BitSaveKeyValueRow(label: 'Reference', value: tx.id),
              BitSaveKeyValueRow(label: 'Last Updated', value: updatedStr),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        BitSavePrimaryButton(
          label: 'Refresh Status',
          icon: Icons.refresh_rounded,
          isLoading: _isLoading,
          onPressed: _refreshStatus,
        ),
        const SizedBox(height: AppSpacing.md),
        BitSaveSecondaryButton(
          label: 'View Receipt Summary',
          onPressed: () => setState(() => _step = _BuyStep.receipt),
        ),
      ],
    );
  }

  Widget _buildReceiptStep() {
    final tx = _transaction!;
    final q = _quote;
    final timeStr = tx.createdAt != null
        ? DateFormat('MMM d, y • HH:mm').format(tx.createdAt!.toLocal())
        : DateFormat('MMM d, y • HH:mm').format(DateTime.now());

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.base),
      children: [
        BitSaveCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Order Receipt', style: AppTextStyles.heading2()),
                  BitSaveStatusBadge(status: tx.status),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              BitSaveKeyValueRow(
                label: 'Naira Paid',
                value: BitSaveFormatters.formatNgn(double.tryParse(tx.fiatAmount) ?? 0.0),
              ),
              BitSaveKeyValueRow(
                label: 'Bitcoin Amount',
                value: BitSaveFormatters.formatBtcFromSats(tx.btcAmountSats),
              ),
              BitSaveKeyValueRow(
                label: 'Sats Amount',
                value: BitSaveFormatters.formatSats(tx.btcAmountSats),
                valueColor: AppColors.bitcoinOrange,
              ),
              if (q != null) ...[
                BitSaveKeyValueRow(
                  label: 'Effective Rate',
                  value: '₦${q.exchangeRate}/BTC',
                ),
                BitSaveKeyValueRow(
                  label: 'Fees',
                  value: BitSaveFormatters.formatNgn(double.tryParse(q.fee) ?? 0.0),
                ),
              ],
              BitSaveKeyValueRow(label: 'Date & Time', value: timeStr),
              BitSaveKeyValueRow(label: 'Reference', value: tx.id),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        BitSavePrimaryButton(
          label: 'Done',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}

class _StageTile extends StatelessWidget {
  final String title;
  final bool active;
  const _StageTile({required this.title, required this.active});

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(
            active ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
            size: 18,
            color: active ? AppColors.success : bs.textMuted,
          ),
          const SizedBox(width: 10),
          Text(
            title,
            style: AppTextStyles.body(
              color: active ? bs.textPrimary : bs.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

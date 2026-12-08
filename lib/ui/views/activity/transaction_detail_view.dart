import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../../core/data/models/api_models.dart';
import '../../common/app_theme.dart';
import '../../components/bitsave_components.dart';
import 'report_problem_view.dart';

class TransactionDetailView extends StatelessWidget {
  final BitSaveTransaction transaction;

  const TransactionDetailView({super.key, required this.transaction});

  void _shareSafeReceipt(BuildContext context) {
    final tx = transaction;
    final dateStr = tx.createdAt != null
        ? DateFormat('MMM d, y • HH:mm').format(tx.createdAt!.toLocal())
        : '—';
    // Safe receipt: never includes private keys, JWT, or raw bank credentials
    final receiptText = '''
BitSave Transaction Receipt
---------------------------
Type: ${tx.type}
Status: ${tx.status}
Bitcoin: ${BitSaveFormatters.formatBtcFromSats(tx.btcAmountSats)} (${BitSaveFormatters.formatSats(tx.btcAmountSats)})
Naira Amount: ${BitSaveFormatters.formatNgn(double.tryParse(tx.fiatAmount) ?? 0.0)}
Reference: ${tx.id}
Date: $dateStr
''';
    Clipboard.setData(ClipboardData(text: receiptText.trim()));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Safe receipt copied to clipboard')),
    );
  }

  String _typeLabel(String raw) {
    switch (raw.toUpperCase()) {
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
        final h = raw.replaceAll('_', ' ').toLowerCase();
        return h.isEmpty ? 'Transaction' : h[0].toUpperCase() + h.substring(1);
    }
  }

  String _statusLabel(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
      case 'successful':
      case 'success':
        return 'Successful';
      case 'pending':
      case 'processing':
        return 'Pending';
      case 'failed':
        return 'Failed';
      case 'reversed':
        return 'Reversed';
      default:
        return status.isEmpty
            ? '—'
            : status[0].toUpperCase() + status.substring(1);
    }
  }

  Color _statusColor(BitSaveThemeColors bs, String status) {
    switch (status.toLowerCase()) {
      case 'completed':
      case 'successful':
      case 'success':
        return AppColors.success;
      case 'pending':
      case 'processing':
        return AppColors.warning;
      case 'failed':
      case 'reversed':
      case 'error':
        return AppColors.error;
      default:
        return bs.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    final tx = transaction;
    final dateStr = tx.createdAt != null
        ? DateFormat('MMM d, y • HH:mm:ss').format(tx.createdAt!.toLocal())
        : 'Pending';

    return Scaffold(
      backgroundColor: bs.background,
      appBar: const BitSaveAppBar(title: 'Transaction Details'),
      body: Center(
          child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.base),
                children: [
                  BitSaveCard(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Image.asset(
                              'assets/images/bitsave_logo_mark.png',
                              width: 28,
                              height: 28,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'bitSave',
                              style: AppTextStyles.bodyMedium(
                                      color: bs.textPrimary)
                                  .copyWith(fontWeight: FontWeight.w700),
                            ),
                            const Spacer(),
                            Text(
                              'Transaction Receipt',
                              style: AppTextStyles.caption(
                                  color: bs.textSecondary),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            tx.btcAmountSats > 0
                                ? BitSaveFormatters.formatSats(tx.btcAmountSats)
                                : BitSaveFormatters.formatNgn(
                                    double.tryParse(tx.fiatAmount) ?? 0.0),
                            style: AppTextStyles.heading1(color: bs.textPrimary)
                                .copyWith(fontSize: 30),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _statusLabel(tx.status),
                          style: AppTextStyles.bodyMedium(
                                  color: _statusColor(bs, tx.status))
                              .copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          dateStr,
                          style: AppTextStyles.caption(color: bs.textMuted),
                        ),
                        const SizedBox(height: 16),
                        Divider(
                            color: bs.border.withValues(alpha: 0.6), height: 1),
                        const SizedBox(height: 8),
                        BitSaveKeyValueRow(
                          label: 'Type',
                          value: _typeLabel(tx.type),
                        ),
                        BitSaveKeyValueRow(
                          label: 'Provider / Network',
                          value: tx.provider.isEmpty ? 'BitSave' : tx.provider,
                        ),
                        BitSaveKeyValueRow(
                          label: 'Bitcoin Amount',
                          value: tx.btcAmountSats > 0
                              ? '${BitSaveFormatters.formatSats(tx.btcAmountSats)} (${BitSaveFormatters.formatBtcFromSats(tx.btcAmountSats)})'
                              : '—',
                        ),
                        BitSaveKeyValueRow(
                          label: 'Naira Amount',
                          value: BitSaveFormatters.formatNgn(
                              double.tryParse(tx.fiatAmount) ?? 0.0),
                        ),
                        BitSaveKeyValueRow(
                          label: 'Reference',
                          value: tx.id.length > 24
                              ? '${tx.id.substring(0, 24)}...'
                              : tx.id,
                        ),
                        if (tx.goalId != null && tx.goalId!.isNotEmpty)
                          BitSaveKeyValueRow(label: 'Goal', value: tx.goalId!),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Details',
                          style: AppTextStyles.heading3(color: bs.textPrimary)),
                      const SizedBox(height: AppSpacing.md),
                      BitSaveKeyValueRow(
                        label: 'Transaction Type',
                        value: tx.type.toUpperCase(),
                      ),
                      BitSaveKeyValueRow(
                        label: 'Provider / Network',
                        value: tx.provider.isEmpty ? 'BitSave' : tx.provider,
                      ),
                      BitSaveKeyValueRow(
                        label: 'Naira Amount',
                        value: BitSaveFormatters.formatNgn(
                            double.tryParse(tx.fiatAmount) ?? 0.0),
                      ),
                      BitSaveKeyValueRow(
                        label: 'Reference',
                        value: tx.id.length > 18
                            ? '${tx.id.substring(0, 18)}...'
                            : tx.id,
                      ),
                      if (tx.goalId != null && tx.goalId!.isNotEmpty)
                        BitSaveKeyValueRow(label: 'Goal ID', value: tx.goalId!),
                      BitSaveKeyValueRow(label: 'Timestamp', value: dateStr),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  BitSavePrimaryButton(
                    label: 'Share Receipt',
                    icon: Icons.share_rounded,
                    onPressed: () => _shareSafeReceipt(context),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  BitSaveSecondaryButton(
                    label: 'Report a Problem',
                    icon: Icons.flag_outlined,
                    borderColor: AppColors.error.withValues(alpha: 0.45),
                    textColor: AppColors.error,
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ReportProblemView(transaction: tx),
                      ),
                    ),
                  ),
                ],
              ))),
    );
  }
}

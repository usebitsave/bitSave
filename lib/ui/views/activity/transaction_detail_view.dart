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
                  Column(
                    children: [
                      BitSaveStatusBadge(status: tx.status),
                      const SizedBox(height: AppSpacing.md),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          BitSaveFormatters.formatSats(tx.btcAmountSats),
                          style: AppTextStyles.heading1(color: bs.textPrimary)
                              .copyWith(fontSize: 28),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        BitSaveFormatters.formatBtcFromSats(tx.btcAmountSats),
                        style: AppTextStyles.caption(color: bs.textSecondary),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Value: ${BitSaveFormatters.formatNgn(double.tryParse(tx.fiatAmount) ?? 0.0)}',
                        style:
                            AppTextStyles.bodyMedium(color: bs.textSecondary),
                      ),
                    ],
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

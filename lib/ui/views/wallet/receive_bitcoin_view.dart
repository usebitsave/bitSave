import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../app/app.locator.dart';
import '../../../services/breez_wallet_service.dart';
import '../../common/app_theme.dart';
import '../../components/bitsave_components.dart';

class ReceiveBitcoinView extends StatefulWidget {
  final bool initialSatsMode;
  const ReceiveBitcoinView({super.key, this.initialSatsMode = false});

  @override
  State<ReceiveBitcoinView> createState() => _ReceiveBitcoinViewState();
}

class _ReceiveBitcoinViewState extends State<ReceiveBitcoinView> {
  final _breezService = locator<BreezWalletService>();
  final _amountController = TextEditingController();

  bool _isLightning = true;
  late bool _useSats;
  bool _isGenerating = false;
  String? _generatedInvoice;
  String? _onChainAddress;
  String _incomingStatus = 'idle'; // idle | pending | settled | expired

  @override
  void initState() {
    super.initState();
    _useSats = widget.initialSatsMode;
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _generateLightningInvoice() async {
    if (!_breezService.isSdkLinked) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Breez SDK is not linked in this build. Real Lightning invoices cannot be generated yet.',
          ),
        ),
      );
      return;
    }
    setState(() => _isGenerating = true);
    await Future.delayed(const Duration(milliseconds: 300));
    if (mounted) {
      setState(() {
        _isGenerating = false;
        _incomingStatus = 'pending';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    return Scaffold(
      backgroundColor: bs.background,
      appBar: const BitSaveAppBar(title: 'Receive Bitcoin'),
      // Cap width so the layout stays balanced on large screens.
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.base),
            children: [
              Text('Choose Network',
                  style: AppTextStyles.heading3(color: bs.textPrimary)),
              const SizedBox(height: AppSpacing.sm),
              BitSaveNetworkSelector(
                isLightning: _isLightning,
                onChanged: (val) => setState(() => _isLightning = val),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                _isLightning
                    ? 'Lightning Network is best for fast, low-fee Bitcoin payments using an invoice.'
                    : 'Bitcoin On-chain sends directly to a Bitcoin address and settles on the Bitcoin blockchain.',
                style: AppTextStyles.caption(color: bs.textSecondary),
              ),
              const SizedBox(height: AppSpacing.base),
              if (!_breezService.isSdkLinked) ...[
                const BitSaveInfoBanner(
                  message:
                      'Breez SDK is awaiting integration in this build. Live invoice and deposit address generation are disabled so no unverified address is shown.',
                  icon: Icons.warning_amber_rounded,
                  color: AppColors.warning,
                ),
                const SizedBox(height: AppSpacing.base),
              ],
              if (_isLightning)
                _buildLightningSection()
              else
                _buildOnChainSection(),
              const SizedBox(height: AppSpacing.base),
              _buildIncomingStatusCard(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLightningSection() {
    final bs = context.bsTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Receive via Lightning',
                style: AppTextStyles.heading3(color: bs.textPrimary)),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('BTC')),
                ButtonSegment(value: true, label: Text('SATS')),
              ],
              selected: {_useSats},
              onSelectionChanged: (sel) {
                setState(() {
                  _useSats = sel.first;
                  _amountController.clear();
                });
              },
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        BitSaveInputField(
          controller: _amountController,
          label: _useSats ? 'Optional Amount (sats)' : 'Optional Amount (BTC)',
          hint: _useSats ? 'e.g. 10000' : 'e.g. 0.0001',
          keyboardType: TextInputType.numberWithOptions(decimal: !_useSats),
          onChanged: (_) => setState(() {}),
        ),
        Builder(builder: (_) {
          final raw = _amountController.text.trim();
          if (raw.isEmpty) return const SizedBox.shrink();
          final sats = _useSats
              ? (int.tryParse(raw) ?? 0)
              : ((double.tryParse(raw) ?? 0.0) * 100000000).round();
          if (sats <= 0) return const SizedBox.shrink();
          return Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              _useSats
                  ? 'Equivalent: ${BitSaveFormatters.formatBtcFromSats(sats)}'
                  : 'Equivalent: ${BitSaveFormatters.formatSats(sats)}',
              style: AppTextStyles.caption(color: bs.textSecondary)
                  .copyWith(fontWeight: FontWeight.w600),
            ),
          );
        }),
        const SizedBox(height: AppSpacing.base),
        if (_generatedInvoice != null) ...[
          Center(
            child: BitSaveQrCard(
              data: _generatedInvoice!,
              caption: 'Expires in 60 minutes',
            ),
          ),
          const SizedBox(height: AppSpacing.base),
          BitSaveCopyRow(label: 'Lightning Invoice', value: _generatedInvoice!),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: BitSaveSecondaryButton(
                  label: 'Copy Invoice',
                  icon: Icons.copy_rounded,
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: _generatedInvoice!));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Invoice copied')),
                    );
                  },
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: BitSaveSecondaryButton(
                  label: 'Regenerate',
                  icon: Icons.refresh_rounded,
                  onPressed: _generateLightningInvoice,
                ),
              ),
            ],
          ),
        ] else
          BitSavePrimaryButton(
            label: 'Generate Lightning Invoice',
            icon: Icons.bolt_rounded,
            isLoading: _isGenerating,
            onPressed: _generateLightningInvoice,
          ),
      ],
    );
  }

  Widget _buildOnChainSection() {
    final bs = context.bsTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('On-Chain Deposit Address',
                style: AppTextStyles.heading3(color: bs.textPrimary)),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: bs.surfaceElevated,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'Bitcoin Mainnet',
                style: AppTextStyles.label(color: bs.textSecondary),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        if (_onChainAddress != null) ...[
          Center(child: BitSaveQrCard(data: _onChainAddress!)),
          const SizedBox(height: AppSpacing.base),
          BitSaveCopyRow(label: 'Bitcoin Address', value: _onChainAddress!),
        ] else
          BitSaveStatePlaceholder(
            icon: Icons.currency_bitcoin_rounded,
            iconColor: bs.textMuted,
            title: 'Address Unavailable',
            subtitle:
                'On-chain deposit addresses will appear here once the Breez SDK is connected.',
          ),
        const SizedBox(height: AppSpacing.md),
        const BitSaveInfoBanner(
          message:
              'Only send Bitcoin (BTC) on the Bitcoin network to this address. Sending other assets may result in permanent loss.',
          icon: Icons.warning_amber_rounded,
          color: AppColors.warning,
        ),
      ],
    );
  }

  Widget _buildIncomingStatusCard() {
    final bs = context.bsTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Incoming Payment Status',
                style: AppTextStyles.heading3(color: bs.textPrimary)),
            if (_incomingStatus == 'idle')
              Text(
                'Waiting',
                style: AppTextStyles.caption(color: bs.textMuted)
                    .copyWith(fontWeight: FontWeight.w600),
              )
            else
              BitSaveStatusBadge(status: _incomingStatus),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          _incomingStatus == 'idle'
              ? 'Waiting for an invoice or deposit address to be funded. Payment status updates automatically once confirmed by the network.'
              : 'Monitoring network for incoming payment...',
          style: AppTextStyles.caption(color: bs.textSecondary),
        ),
      ],
    );
  }
}

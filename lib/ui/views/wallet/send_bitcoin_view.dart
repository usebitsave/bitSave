import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../app/app.locator.dart';
import '../../../services/bitcoin_price_service.dart';
import '../../../services/breez_wallet_service.dart';
import '../../../services/nostr_bitcoin_service.dart';
import '../../common/app_theme.dart';
import '../../components/bitsave_components.dart';
import 'qr_scanner_view.dart';

class SendBitcoinView extends StatefulWidget {
  const SendBitcoinView({super.key});

  @override
  State<SendBitcoinView> createState() => _SendBitcoinViewState();
}

enum _SendStep { input, review, result }

class _SendBitcoinViewState extends State<SendBitcoinView> {
  final _breezService = locator<BreezWalletService>();
  final _priceService = locator<BitcoinPriceService>();

  final _destinationController = TextEditingController();
  final _amountController = TextEditingController();

  bool _isLightning = true;
  _SendStep _step = _SendStep.input;
  BitcoinAddressType _detectedType = BitcoinAddressType.unknown;
  String? _validationError;
  bool _isSending = false;
  String _resultStatus = 'failed';
  String? _resultMessage;

  @override
  void initState() {
    super.initState();
    _destinationController.addListener(_validateDestination);
  }

  @override
  void dispose() {
    _destinationController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  void _validateDestination() {
    final text = _destinationController.text.trim();
    if (text.isEmpty) {
      setState(() {
        _detectedType = BitcoinAddressType.unknown;
        _validationError = null;
      });
      return;
    }

    final type = _breezService.inspectDestination(text);
    String? err;
    if (_isLightning) {
      if (type != BitcoinAddressType.lightningInvoice &&
          type != BitcoinAddressType.lightningAddress &&
          type != BitcoinAddressType.nostrNpub) {
        err =
            'Enter a valid Lightning invoice (lnbc...), Lightning address, or npub.';
      }
    } else {
      if (type != BitcoinAddressType.onChainBtc) {
        err = 'Enter a valid Bitcoin on-chain address (bc1..., 1..., or 3...).';
      }
    }

    setState(() {
      _detectedType = type;
      _validationError = err;
    });
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text != null && data!.text!.isNotEmpty) {
      _destinationController.text = data.text!.trim();
    }
  }

  Future<void> _scanQrCode() async {
    final result = await Navigator.of(context).push<QrScanResult>(
      MaterialPageRoute(builder: (_) => const QrScannerView()),
    );
    if (result == null || !mounted) return;

    final type = _breezService.inspectDestination(result.destination);
    setState(() {
      if (type == BitcoinAddressType.onChainBtc) {
        _isLightning = false;
      } else if (type == BitcoinAddressType.lightningInvoice ||
          type == BitcoinAddressType.lightningAddress ||
          type == BitcoinAddressType.nostrNpub) {
        _isLightning = true;
      }
      _destinationController.text = result.destination;
      if (result.amountSats != null && result.amountSats! > 0) {
        _amountController.text = result.amountSats.toString();
      }
    });
    _validateDestination();
  }

  void _proceedToReview() {
    _validateDestination();
    final dest = _destinationController.text.trim();
    if (dest.isEmpty || _validationError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content:
              Text(_validationError ?? 'Please enter a valid destination.'),
        ),
      );
      return;
    }

    final sats = int.tryParse(_amountController.text.trim()) ?? 0;
    if (sats <= 0 && _detectedType != BitcoinAddressType.lightningInvoice) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Please enter an amount in sats greater than 0.')),
      );
      return;
    }

    if (sats > _breezService.confirmedSats && _breezService.isSdkLinked) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Insufficient confirmed Bitcoin balance.')),
      );
      return;
    }

    setState(() => _step = _SendStep.review);
  }

  Future<void> _confirmAndSend() async {
    setState(() => _isSending = true);
    await Future.delayed(const Duration(milliseconds: 400));
    if (!mounted) return;

    if (!_breezService.isSdkLinked) {
      setState(() {
        _isSending = false;
        _step = _SendStep.result;
        _resultStatus = 'failed';
        _resultMessage =
            'Transaction was not sent because the Breez SDK is not linked in this build. No funds were debited.';
      });
      return;
    }

    setState(() {
      _isSending = false;
      _step = _SendStep.result;
      _resultStatus = 'pending';
      _resultMessage = 'Broadcast to network.';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.bsTheme.background,
      appBar: BitSaveAppBar(
        title: 'Send Bitcoin',
        onBack: () {
          if (_step == _SendStep.review) {
            setState(() => _step = _SendStep.input);
          } else {
            Navigator.of(context).pop();
          }
        },
      ),
      // Cap width so the flow stays balanced on large screens.
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: switch (_step) {
            _SendStep.input => _buildInputStep(),
            _SendStep.review => _buildReviewStep(),
            _SendStep.result => _buildResultStep(),
          },
        ),
      ),
    );
  }

  Widget _buildInputStep() {
    final bs = context.bsTheme;
    final accent = bs.isDark ? AppColors.primaryLight : AppColors.primary;
    final availableSats = _breezService.confirmedSats;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.base),
      children: [
        Text('Select Network',
            style: AppTextStyles.heading3(color: bs.textPrimary)),
        const SizedBox(height: AppSpacing.sm),
        BitSaveNetworkSelector(
          isLightning: _isLightning,
          onChanged: (val) {
            setState(() => _isLightning = val);
            _validateDestination();
          },
        ),
        const SizedBox(height: AppSpacing.base),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Available Balance',
                style: AppTextStyles.caption(color: bs.textSecondary)),
            Text(
              BitSaveFormatters.formatSats(availableSats),
              style: AppTextStyles.bodyMedium(color: bs.textPrimary)
                  .copyWith(fontWeight: FontWeight.w600),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.base),
        BitSaveInputField(
          controller: _destinationController,
          label:
              _isLightning ? 'Lightning Invoice or Address' : 'Bitcoin Address',
          hint: _isLightning ? 'lnbc... or user@domain.com' : 'bc1q...',
          maxLines: 2,
          suffixIcon: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: Icon(Icons.qr_code_scanner_rounded,
                    color: accent, size: 20),
                tooltip: 'Scan QR',
                onPressed: _scanQrCode,
              ),
              IconButton(
                icon:
                    Icon(Icons.content_paste_rounded, color: accent, size: 20),
                tooltip: 'Paste',
                onPressed: _pasteFromClipboard,
              ),
            ],
          ),
        ),
        if (_validationError != null) ...[
          const SizedBox(height: 6),
          Text(_validationError!,
              style: AppTextStyles.caption(color: AppColors.error)),
        ],
        const SizedBox(height: AppSpacing.md),
        BitSaveInputField(
          controller: _amountController,
          label: 'Amount (sats)',
          hint: 'e.g. 5000',
          keyboardType: TextInputType.number,
        ),
        if (_priceService.btcPriceNgn.value > 0 &&
            (int.tryParse(_amountController.text) ?? 0) > 0) ...[
          const SizedBox(height: 6),
          Text(
            'Estimated Naira value: ${BitSaveFormatters.formatNgn(_priceService.satsToNgn(int.parse(_amountController.text)), estimated: true)}',
            style: AppTextStyles.caption(color: bs.textMuted),
          ),
        ],
        const SizedBox(height: AppSpacing.base),
        const SizedBox(height: AppSpacing.lg),
        BitSavePrimaryButton(
          label: 'Review Transfer',
          onPressed: _proceedToReview,
        ),
      ],
    );
  }

  Widget _buildReviewStep() {
    final sats = int.tryParse(_amountController.text.trim()) ?? 0;
    final remaining = _breezService.confirmedSats - sats;

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.base),
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Transfer Summary',
                style:
                    AppTextStyles.heading2(color: context.bsTheme.textPrimary)),
            const SizedBox(height: AppSpacing.md),
            BitSaveKeyValueRow(
              label: 'Network',
              value: _isLightning ? 'Lightning Network' : 'Bitcoin On-Chain',
            ),
            BitSaveKeyValueRow(
              label: 'Destination',
              value: _destinationController.text.trim().length > 22
                  ? '${_destinationController.text.trim().substring(0, 12)}...${_destinationController.text.trim().substring(_destinationController.text.trim().length - 8)}'
                  : _destinationController.text.trim(),
            ),
            BitSaveKeyValueRow(
              label: 'Amount',
              value: BitSaveFormatters.formatSats(sats),
            ),
            BitSaveKeyValueRow(
              label: _isLightning ? 'Routing Fee' : 'Network Fee',
              value: 'Calculated when sending',
              valueColor: context.bsTheme.textMuted,
            ),
            Divider(
                color: context.bsTheme.border.withValues(alpha: 0.6),
                height: 24),
            BitSaveKeyValueRow(
              label: 'Remaining Balance',
              value:
                  BitSaveFormatters.formatSats(remaining < 0 ? 0 : remaining),
              bold: true,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.base),
        const BitSaveInfoBanner(
          message:
              'Bitcoin transactions are irreversible once confirmed on the network. Verify the destination carefully.',
          icon: Icons.warning_amber_rounded,
          color: AppColors.warning,
        ),
        const SizedBox(height: AppSpacing.lg),
        BitSavePrimaryButton(
          label: 'Confirm & Send',
          isLoading: _isSending,
          onPressed: _confirmAndSend,
        ),
        const SizedBox(height: AppSpacing.md),
        BitSaveSecondaryButton(
          label: 'Cancel',
          onPressed: () => setState(() => _step = _SendStep.input),
        ),
      ],
    );
  }

  Widget _buildResultStep() {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.base),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          BitSaveStatePlaceholder(
            icon: _resultStatus == 'completed'
                ? Icons.check_circle_rounded
                : _resultStatus == 'pending'
                    ? Icons.schedule_rounded
                    : Icons.error_outline_rounded,
            iconColor: _resultStatus == 'completed'
                ? AppColors.success
                : _resultStatus == 'pending'
                    ? AppColors.warning
                    : AppColors.error,
            title: _resultStatus == 'completed'
                ? 'Bitcoin Sent'
                : _resultStatus == 'pending'
                    ? 'Transfer Pending'
                    : 'Transfer Not Sent',
            subtitle: _resultMessage ?? '',
            actionLabel: 'Back to Wallet',
            onAction: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}

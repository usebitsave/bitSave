import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../common/app_theme.dart';
import '../../components/bitsave_components.dart';

class QrScanResult {
  final String destination;
  final int? amountSats;

  const QrScanResult({required this.destination, this.amountSats});
}

/// Live camera QR scanner for Bitcoin addresses and Lightning invoices (SCR-027 / SCR-028).
class QrScannerView extends StatefulWidget {
  const QrScannerView({super.key});

  @override
  State<QrScannerView> createState() => _QrScannerViewState();
}

class _QrScannerViewState extends State<QrScannerView> {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  bool _handled = false;
  bool _torchOn = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled) return;
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue?.trim();
      if (raw != null && raw.isNotEmpty) {
        _handled = true;
        final parsed = _parseBitcoinUri(raw);
        Navigator.of(context).pop(parsed);
        return;
      }
    }
  }

  QrScanResult _parseBitcoinUri(String raw) {
    final lower = raw.toLowerCase();
    if (lower.startsWith('lightning:')) {
      return QrScanResult(
          destination: raw.substring('lightning:'.length).trim());
    }

    if (lower.startsWith('bitcoin:')) {
      final uri = Uri.tryParse(raw);
      if (uri != null) {
        final address = uri.path.trim();
        final amountStr = uri.queryParameters['amount'];
        int? sats;
        if (amountStr != null) {
          final btc = double.tryParse(amountStr);
          if (btc != null && btc > 0) {
            sats = (btc * 100000000).round();
          }
        }
        return QrScanResult(
          destination: address.isNotEmpty
              ? address
              : raw.substring('bitcoin:'.length).split('?').first.trim(),
          amountSats: sats,
        );
      }
    }

    return QrScanResult(destination: raw);
  }

  @override
  Widget build(BuildContext context) {
    // Frame scales with screen width (clamped) instead of a fixed size.
    final frameSize =
        (MediaQuery.sizeOf(context).width * 0.72).clamp(200.0, 300.0);
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: BitSaveAppBar(
        title: 'Scan QR Code',
        actions: [
          IconButton(
            tooltip: 'Toggle flash',
            onPressed: () async {
              await _controller.toggleTorch();
              if (mounted) setState(() => _torchOn = !_torchOn);
            },
            icon: Icon(
              _torchOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
              color: Colors.white,
            ),
          ),
          IconButton(
            tooltip: 'Switch camera',
            onPressed: () => _controller.switchCamera(),
            icon: const Icon(Icons.cameraswitch_rounded, color: Colors.white),
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
            errorBuilder: (context, error) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: BitSaveStatePlaceholder(
                    icon: Icons.videocam_off_rounded,
                    iconColor: AppColors.warning,
                    title: 'Camera Unavailable',
                    subtitle:
                        'Unable to access the camera on this device. You can paste the invoice or address manually.',
                    actionLabel: 'Enter Manually',
                    onAction: () => Navigator.of(context).pop(),
                  ),
                ),
              );
            },
          ),
          IgnorePointer(
            child: Center(
              child: Container(
                width: frameSize,
                height: frameSize,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: Colors.white70, width: 2),
                ),
              ),
            ),
          ),
          Positioned(
            left: AppSpacing.lg,
            right: AppSpacing.lg,
            bottom: AppSpacing.xl,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                'Point your camera at a Lightning invoice or Bitcoin address QR code.',
                textAlign: TextAlign.center,
                style: AppTextStyles.caption(color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

import '../app/app.locator.dart';
import 'nostr_bitcoin_service.dart';
import 'wallet_service.dart';

enum WalletConnectionStatus {
  notSetup,
  connecting,
  ready,
  sdkUnavailable,
  error,
}

/// Clean abstraction over Breez SDK & backend wallet state.
///
/// NOTE: `flutter_breez_liquid` is currently disabled in pubspec.yaml because
/// upstream Breez Liquid XCFramework release artifacts were deprecated.
/// Therefore, [isSdkLinked] is false and live Lightning/on-chain SDK calls
/// surface an honest `sdkUnavailable` state rather than faking settlements.
class BreezWalletService {
  final WalletService _walletService = locator<WalletService>();
  final NostrBitcoinService _nostrService = locator<NostrBitcoinService>();

  bool get isSdkLinked => false;

  WalletConnectionStatus _status = WalletConnectionStatus.sdkUnavailable;
  WalletConnectionStatus get status => _status;

  bool _isBackedUp = false;
  bool get isBackedUp => _isBackedUp;

  String? get publicWalletId => _walletService.wallet?.walletIdentifier ?? _walletService.wallet?.id;

  int get confirmedSats => _walletService.transactions
      .where((tx) => tx.status.toLowerCase() == 'completed')
      .fold<int>(0, (sum, tx) => sum + tx.btcAmountSats);

  void markBackupReviewed() {
    _isBackedUp = true;
  }

  /// Validates an address or invoice using the real detector in NostrBitcoinService.
  BitcoinAddressType inspectDestination(String input) {
    return _nostrService.detectAddressType(input.trim());
  }

  /// Attempts to initialize or connect the wallet SDK.
  /// Returns false when the native SDK is not linked.
  Future<bool> initializeWallet() async {
    _status = WalletConnectionStatus.connecting;
    await Future.delayed(const Duration(milliseconds: 450));
    if (!isSdkLinked) {
      _status = WalletConnectionStatus.sdkUnavailable;
      return false;
    }
    _status = WalletConnectionStatus.ready;
    return true;
  }
}

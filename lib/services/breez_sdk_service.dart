import 'package:breez_sdk_spark_flutter/breez_sdk_spark.dart';
import 'package:path_provider/path_provider.dart';

/// Dedicated Breez SDK Spark initialization service (P1).
///
/// Owns the single SDK instance for the app: the FFI library is initialized
/// exactly once, then [connectRegtest] connects a wallet on Regtest (no API
/// key required — see `BreezConfig`). Mainnet/signet connection and any
/// user-wallet creation flows are later phases.
///
/// Security: seeds and API keys are never logged. The Regtest connector
/// accepts a caller-supplied mnemonic; production wallet creation (P2) must
/// supply the user's own securely-stored mnemonic here.
class BreezSdkService {
  bool _libraryInitialized = false;
  BreezSdk? _sdk;

  bool get isLibraryInitialized => _libraryInitialized;
  bool get isConnected => _sdk != null;

  /// Initializes the underlying Rust library exactly once (idempotent).
  Future<void> ensureLibraryInitialized() async {
    if (_libraryInitialized) return;
    await BreezSdkSparkLib.init();
    _libraryInitialized = true;
  }

  /// Connects (or returns the existing connection) to a Regtest wallet.
  ///
  /// [storageDir] defaults to `<app support>/breez-sdk-spark` inside the
  /// application sandbox, as required by the SDK on Android/iOS.
  Future<BreezSdk> connectRegtest({
    required String mnemonic,
    String? passphrase,
    String? storageDir,
  }) async {
    final existing = _sdk;
    if (existing != null) return existing;

    await ensureLibraryInitialized();
    final dir = storageDir ?? await _defaultStorageDir();
    final config = defaultConfig(network: Network.regtest);
    final seed = Seed.mnemonic(mnemonic: mnemonic, passphrase: passphrase);
    _sdk = await connect(
      request: ConnectRequest(config: config, seed: seed, storageDir: dir),
    );
    return _sdk!;
  }

  /// Wallet information (identity pubkey, balances) from the connected SDK.
  /// Throws [StateError] when not connected.
  Future<GetInfoResponse> walletInfo() async {
    final sdk = _sdk;
    if (sdk == null) {
      throw StateError('Breez SDK is not connected');
    }
    return sdk.getInfo(request: const GetInfoRequest());
  }

  Future<void> disconnect() async {
    await _sdk?.disconnect();
    _sdk = null;
  }

  Future<String> _defaultStorageDir() async {
    final support = await getApplicationSupportDirectory();
    return '${support.path}/breez-sdk-spark';
  }
}

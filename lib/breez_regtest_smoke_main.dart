// TEMPORARY P1 smoke entrypoint — NOT part of the app UI.
//
// Run explicitly with:
//   flutter run -t lib/breez_regtest_smoke_main.dart -d <android-device>
//
// Generates a disposable in-memory Regtest mnemonic (never printed, never
// persisted outside this install's SDK storage dir), connects to Regtest,
// fetches wallet info, prints only numeric balances, then disconnects.
// Delete the app's data afterwards to discard the disposable wallet.
import 'dart:io';

import 'package:bip39/bip39.dart' as bip39;
import 'package:flutter/widgets.dart';

import 'services/breez_sdk_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final service = BreezSdkService();
  final mnemonic = bip39.generateMnemonic();

  var exitCode = 0;
  try {
    await service.connectRegtest(mnemonic: mnemonic);
    final info = await service.walletInfo();
    debugPrint(
      'BREEZ_REGTEST_SMOKE_OK '
      'balanceSats=${info.balanceSats} '
      'recoverableSats=${info.recoverableFundsSats} '
      'tokenCount=${info.tokenBalances.length}',
    );
  } catch (e) {
    exitCode = 1;
    debugPrint('BREEZ_REGTEST_SMOKE_FAIL type=${e.runtimeType}');
  } finally {
    await service.disconnect();
  }
  exit(exitCode);
}

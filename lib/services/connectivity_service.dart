import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

/// Tracks live device network connectivity across the app and exposes
/// [isOffline] for the global offline banner.
class ConnectivityService {
  ConnectivityService._();

  static final ConnectivityService instance = ConnectivityService._();

  final ValueNotifier<bool> isOffline = ValueNotifier<bool>(false);
  StreamSubscription<List<ConnectivityResult>>? _subscription;
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    await refresh();

    try {
      _subscription = Connectivity().onConnectivityChanged.listen(
        _updateFromResults,
        onError: (_) {},
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[ConnectivityService] stream unavailable: $e');
      }
    }
  }

  Future<void> refresh() async {
    try {
      final results = await Connectivity().checkConnectivity();
      _updateFromResults(results);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[ConnectivityService] check failed: $e');
      }
    }
  }

  void _updateFromResults(List<ConnectivityResult> results) {
    final offline =
        results.isEmpty || results.every((r) => r == ConnectivityResult.none);
    if (isOffline.value != offline) {
      isOffline.value = offline;
    }
  }

  void dispose() {
    _subscription?.cancel();
    _subscription = null;
  }
}

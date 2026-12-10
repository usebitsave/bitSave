/// Breez SDK Spark configuration (P0 credential mechanism — the SDK is not
/// yet integrated; see `docs/BREEZ_SDK.md`).
///
/// The API key is injected at build time with `--dart-define`, never
/// committed to source control and never hardcoded:
///
/// ```bash
/// flutter run --dart-define=BREEZ_API_KEY=<your-key>
/// flutter build apk --dart-define=BREEZ_API_KEY=<your-key>
/// ```
///
/// Regtest development requires **no** API key, so local/test builds can
/// omit the define entirely.
class BreezConfig {
  const BreezConfig._();

  /// Breez API key from `--dart-define=BREEZ_API_KEY=...`.
  /// Empty when not provided (Regtest builds).
  static const String apiKey = String.fromEnvironment(
    'BREEZ_API_KEY',
    defaultValue: '',
  );

  static bool get hasApiKey => apiKey.isNotEmpty;
}

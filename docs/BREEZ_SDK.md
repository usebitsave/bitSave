# Breez SDK Spark — configuration & security guide

Status: **P0 credential cleanup complete.** The Breez Spark SDK is not yet
integrated into BitSave (that is P1+). This document covers how the API key
is supplied safely when integration begins.

## ⚠️ Leaked credential (historical)

A Breez credential was previously committed to this repository in
`lib/core/utils/constant.dart` (commit `caa126a`, reachable from `main`,
`dev`, and `feat/ui-splash-onboarding`, and pushed to origin).

- The file and constant have been **removed from the working tree**.
- Deleting the current file does **not** remove it from Git history.
- The credential must be treated as **compromised until Breez confirms
  revocation/rotation**. Request a replacement key from Breez and revoke the
  old one — rotation is the primary mitigation.
- Optional follow-up (requires team approval, **not** done in P0): purge the
  secret from history with `git filter-repo` across all branches, followed
  by a coordinated force-push. Do not rewrite shared history unilaterally.

Never print, log, screenshot, or paste the credential (old or new) into
issues, chats, or documentation.

## How the API key is supplied (build-time injection)

The key is read from a compile-time `--dart-define`, centralized in
`lib/core/config/breez_config.dart`:

```dart
static const String apiKey = String.fromEnvironment('BREEZ_API_KEY');
```

### Local development

Regtest (default for development) requires **no API key**:

```bash
flutter run
```

Signet/mainnet builds pass the key explicitly:

```bash
flutter run   --dart-define=BREEZ_API_KEY=<your-key>
flutter build apk     --dart-define=BREEZ_API_KEY=<your-key>
flutter build ios     --dart-define=BREEZ_API_KEY=<your-key>
```

Get the key into your shell without committing it, e.g. exported from your
password manager/CI secret store:

```bash
export BREEZ_API_KEY="$(pass show breez/api-key)"   # or equivalent
flutter run --dart-define=BREEZ_API_KEY="$BREEZ_API_KEY"
```

### What not to do

- Never hardcode the key in Dart source, `constant.dart`-style files,
  xcconfig, `gradle.properties`, or CI yaml in plain text.
- Never commit `.env` (any real `.env.*` is gitignored; only the
  placeholder `.env.example` is tracked).
- Never ship a real key in screenshots, logs, or test fixtures. Tests must
  use the key being empty (Regtest) or a fake placeholder value.

Note: the app does not read a `.env` file at runtime (BitSave has no
dotenv dependency). `.env.example` is documentation for shell/CI variable
names only.

## Requesting a key

Request a Breez SDK API key from <https://breez.technology/request-api-key/>
(or `POST https://breez.technology/contact/apikey`). Store the issued key in
your team password manager / CI secret store only.

## See also

- Official docs: <https://sdk-doc-spark.breez.technology/guide/getting_started.html>
- Flutter install guide: <https://sdk-doc-spark.breez.technology/guide/install_flutter.html>

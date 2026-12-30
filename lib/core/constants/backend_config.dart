/// Configuration for the authorized Firebase Admin SDK backend (Cloud Functions).
/// Can be overridden during local emulator testing via:
/// `--dart-define=AUTH_BACKEND_BASE_URL=http://127.0.0.1:5001/crawford-2169c/us-central1`
class BackendConfig {
  BackendConfig._();

  static const String authBackendBaseUrl = String.fromEnvironment(
    'AUTH_BACKEND_BASE_URL',
    defaultValue: 'https://us-central1-crawford-2169c.cloudfunctions.net',
  );
}

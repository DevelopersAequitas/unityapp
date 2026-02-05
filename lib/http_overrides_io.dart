import 'dart:io';

/// Initializes HTTP overrides for mobile/desktop.
/// Allows self-signed certs for peersunity.com (fixes CERTIFICATE_VERIFY_FAILED).
void initHttpOverrides() {
  HttpOverrides.global = _AppHttpOverrides();
}

class _AppHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return super.createHttpClient(context)
      ..badCertificateCallback = (X509Certificate cert, String host, int port) {
        return host == 'peersunity.com' || host.endsWith('.peersunity.com');
      };
  }
}

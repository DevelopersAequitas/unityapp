import 'package:flutter/foundation.dart';
import '../../app/app_config.dart';

enum Flavor { dev, prod }

enum Product { peers }

class AppEnvironment {
  static Product get product => Product.peers;

  /// TEMPORARY: when true, every verified Debug build (debug APK / `flutter run`)
  /// talks to the DEV backend regardless of the email / phone used.
  /// Release & profile builds are never affected and always use PROD.
  /// Set to `false` to go back to allowlist-only dev switching.
  static const bool devBaseUrlForAllDebugBuilds = true;

  static Flavor flavor = (devBaseUrlForAllDebugBuilds && isStrictDebugRuntime)
      ? Flavor.dev
      : Flavor.prod;
  static String? _activeEmail;
  static String? _activePhone;

  static const String defaultProdBaseUrl = 'https://unity.peersglobal.com/api/v1';
  static const String defaultDevBaseUrl =
      'https://dev.peersunity.com/api/v1';
  static const String defaultProdDomain = 'unity.peersglobal.com';
  static const String defaultDevDomain = 'dev.peersunity.com';
  static const String deepLinkHost = 'peersglobal.com';
  static const String deepLinkPathPrefix = '/app';
  static const String deepLinkBaseUrl = 'https://peersglobal.com/app';
  static const String defaultProdPackageName = 'com.peers.peersunity';
  static const String defaultProdAppStoreUrl =
      'https://apps.apple.com/in/app/peers-global-unity/id6739198477';
  static const String defaultProdAppStoreId = '6739198477';
  static const String defaultProdAppName = 'Peers Global Unity';
  static const String defaultProdAppScheme = 'peersunity';

  /// Multi-layer verification that the app is running in a genuine local Debug build.
  /// Does not rely solely on Flutter's `kDebugMode` constant: verifies release/profile flags,
  /// VM product/profile dart-defines, and runtime Dart `assert` execution.
  /// Defaults to `false` (Production) on any unexpected check error.
  static bool get isStrictDebugRuntime {
    try {
      if (kReleaseMode || kProfileMode || !kDebugMode) {
        return false;
      }
      const bool isVmProduct = bool.fromEnvironment(
        'dart.vm.product',
        defaultValue: false,
      );
      const bool isVmProfile = bool.fromEnvironment(
        'dart.vm.profile',
        defaultValue: false,
      );
      if (isVmProduct || isVmProfile) {
        return false;
      }
      bool assertsEnabled = false;
      assert(() {
        assertsEnabled = true;
        return true;
      }());
      return assertsEnabled;
    } catch (_) {
      return false;
    }
  }

  static const List<String> devEmails = [
    'usera125@gmail.com',
    'hardik@gmail.com',
    'harsh@gmail.com',
    'urvashi@gmail.com',
    'dhruvil@gmail.com',
    'jay@gmail.com',
    'chirag@gmail.com',
    'mohit@gmail.com',
    'rahul@gmail.com',
    'vinit@gmail.com',
    'vinitchavda222@gmail.com',
    'malichirag1369@gmail.com',
    'malichirag9248@gmail.com',
    'malichirag@gmail.com',
    'dipak.aequitas@gmail.com',
    'harshchauhanwork26@gmail.com',
    'worktrushalijambukiya@gmail.com',
    'rp913018@gmail.com',
  ];

  static const List<String> devPasswordEmails = [
    'usera125@gmail.com',
    'hardik@gmail.com',
    'harsh@gmail.com',
    'urvashi@gmail.com',
    'dhruvil@gmail.com',
    'jay@gmail.com',
    'trushali@gmail.com',
    'chirag@gmail.com',
    'mohit@gmail.com',
    'rahul@gmail.com',
    'vinit@gmail.com',
    'dev1@gmail.com',
    'dev2@gmail.com',
    'dev3@gmail.com',
    'test@gmail.com',
    'test1@gmail.com',
    'tester@gmail.com',
    'tester1@gmail.com',
  ];

  static const List<String> devPhones = [
    '916353025164',
    '6353025164',
    '919904978744',
    '9904978744',
    '9724636800',
    '9537639248',
    '919537639248',
    '919724636800',
    '919265898194',
    '9265898194',
    '9824811401',
    '919824811401',
    '919537639248',
    '7043893431',
  ];

  static bool isDevEmail(String? email) {
    try {
      if (!isStrictDebugRuntime || email == null) return false;
      final normalized = email.trim().toLowerCase();
      if (normalized.isEmpty) return false;
      return devEmails.any((e) => e.trim().toLowerCase() == normalized) ||
          devPasswordEmails.any((e) => e.trim().toLowerCase() == normalized);
    } catch (_) {
      return false;
    }
  }

  /// Returns true for accounts allowed to sign in with email + password
  /// (e.g. store review/testing accounts like `usera125@gmail.com`) in both
  /// Production and Debug builds. Does NOT switch the base URL by itself.
  static bool isDevPasswordEmail(String? email) {
    try {
      if (email == null) return false;
      final normalized = email.trim().toLowerCase();
      if (normalized.isEmpty) return false;
      return devPasswordEmails.any((e) => e.trim().toLowerCase() == normalized);
    } catch (_) {
      return false;
    }
  }

  static bool isDevPhone(String? phone) {
    try {
      if (!isStrictDebugRuntime || phone == null) return false;
      final digits = phone.replaceAll(RegExp(r'[^\d]'), '');
      if (digits.isEmpty || digits.length < 10) return false;
      final phoneLast10 = digits.substring(digits.length - 10);
      return devPhones.any((p) {
        final pDigits = p.replaceAll(RegExp(r'[^\d]'), '');
        if (pDigits.isEmpty) return false;
        final pLast10 = pDigits.length >= 10
            ? pDigits.substring(pDigits.length - 10)
            : pDigits;
        return digits == pDigits || phoneLast10 == pLast10;
      });
    } catch (_) {
      return false;
    }
  }

  /// Checks whether [email] or [phone] explicitly belongs to the allowlisted dev accounts
  /// AND the app is running in a strict Debug runtime.
  /// Defaults to `false` (Production) on any error.
  static bool matchesAllowlistedDevAccount({String? email, String? phone}) {
    try {
      if (!isStrictDebugRuntime) return false;
      return isDevEmail(email) ||
          isDevPhone(email) ||
          isDevEmail(phone) ||
          isDevPhone(phone);
    } catch (_) {
      return false;
    }
  }

  /// True ONLY when running in a verified Debug runtime AND flavor is `Flavor.dev`
  /// AND the active authenticated/login account is explicitly allowlisted.
  /// Defaults to `false` (Production) on any error.
  static bool get isDevEnvironmentActive {
    try {
      return isStrictDebugRuntime &&
          flavor == Flavor.dev &&
          (devBaseUrlForAllDebugBuilds ||
              matchesAllowlistedDevAccount(
                email: _activeEmail,
                phone: _activePhone,
              ));
    } catch (_) {
      return false;
    }
  }

  /// Strictly checks if a user identifier (email or phone) or active environment belongs to a verified dev account.
  /// Only active in verified Debug runtime; defaults to `false` (Production) on any error.
  static bool isDevAccount({String? email, String? phone}) {
    try {
      final hasEmail = email != null && email.trim().isNotEmpty;
      final hasPhone = phone != null && phone.trim().isNotEmpty;
      if (hasEmail || hasPhone) {
        return matchesAllowlistedDevAccount(email: email, phone: phone);
      }
      return isDevEnvironmentActive;
    } catch (_) {
      return false;
    }
  }

  /// Strictly adjusts AppEnvironment flavor based on user identifier (email or phone).
  /// Dev base URL is ONLY enabled in verified Debug runtime for listed dev emails/phones.
  /// Non-dev accounts in Debug mode, any verification failure/glitch, and all Release/Profile
  /// builds strictly revert to Production base URL.
  static void adjustEnvironmentForIdentifier(
    String? identifier, {
    String? phone,
  }) {
    try {
      if (!isStrictDebugRuntime) {
        _activeEmail = null;
        _activePhone = null;
        flavor = Flavor.prod;
        return;
      }

      final cleanIdentifier = identifier?.trim() ?? '';
      final cleanPhone = phone?.trim() ?? '';

      if (devBaseUrlForAllDebugBuilds) {
        _activeEmail = cleanIdentifier.isNotEmpty ? cleanIdentifier : null;
        _activePhone = cleanPhone.isNotEmpty ? cleanPhone : null;
        flavor = Flavor.dev;
        debugPrint(
          '[AppEnvironment] ⚡ Debug build -> forced DEV base URL: $baseUrl',
        );
        return;
      }

      if (cleanIdentifier.isEmpty && cleanPhone.isEmpty) {
        _activeEmail = null;
        _activePhone = null;
        flavor = Flavor.prod;
        return;
      }

      final matchesDev = matchesAllowlistedDevAccount(
        email: cleanIdentifier,
        phone: cleanPhone,
      );

      final label = cleanIdentifier.isNotEmpty ? cleanIdentifier : cleanPhone;
      if (matchesDev) {
        _activeEmail = cleanIdentifier.isNotEmpty ? cleanIdentifier : null;
        _activePhone = cleanPhone.isNotEmpty ? cleanPhone : null;
        flavor = Flavor.dev;
        debugPrint(
          '[AppEnvironment] ⚡ Dev account detected in Debug Mode ($label) -> Switched to DEV base URL: $baseUrl',
        );
      } else {
        _activeEmail = null;
        _activePhone = null;
        flavor = Flavor.prod;
        debugPrint(
          '[AppEnvironment] 🌐 Production account ($label) -> Using PROD base URL: $baseUrl',
        );
      }
    } catch (_) {
      _activeEmail = null;
      _activePhone = null;
      flavor = Flavor.prod;
    }
  }

  /// Resets environment back to default Production base URL.
  static void resetToDefault() {
    try {
      _activeEmail = null;
      _activePhone = null;
      flavor = (devBaseUrlForAllDebugBuilds && isStrictDebugRuntime)
          ? Flavor.dev
          : Flavor.prod;
      debugPrint(
        '[AppEnvironment] 🔄 Environment reset to default base URL: $baseUrl',
      );
    } catch (_) {
      _activeEmail = null;
      _activePhone = null;
      flavor = Flavor.prod;
    }
  }

  static bool _isValidHttpUrl(String? raw) {
    if (raw == null) return false;
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return false;
    final uri = Uri.tryParse(trimmed);
    return uri != null &&
        (uri.scheme == 'https' || uri.scheme == 'http') &&
        uri.host.isNotEmpty;
  }

  static String get prodBaseUrl {
    try {
      if (AppConfig.isInitialized) {
        final candidate = AppConfig.current.prodBaseUrl.trim();
        if (_isValidHttpUrl(candidate) &&
            !candidate.contains(defaultDevDomain)) {
          return candidate;
        }
      }
    } catch (_) {}
    return defaultProdBaseUrl;
  }

  static String get devBaseUrl {
    try {
      if (AppConfig.isInitialized) {
        final candidate = AppConfig.current.devBaseUrl.trim();
        if (_isValidHttpUrl(candidate)) {
          return candidate;
        }
      }
    } catch (_) {}
    return defaultDevBaseUrl;
  }

  static String get baseUrl {
    try {
      if (isDevEnvironmentActive) {
        final devUrl = devBaseUrl;
        if (_isValidHttpUrl(devUrl)) {
          return devUrl;
        }
      }
      final prodUrl = prodBaseUrl;
      if (_isValidHttpUrl(prodUrl) && !prodUrl.contains(defaultDevDomain)) {
        return prodUrl;
      }
    } catch (_) {}
    return defaultProdBaseUrl;
  }

  static String get packageName {
    try {
      if (AppConfig.isInitialized) {
        final candidate = AppConfig.current.androidPackageName.trim();
        if (candidate.isNotEmpty) return candidate;
      }
    } catch (_) {}
    return defaultProdPackageName;
  }

  static String get playStoreUrl =>
      'https://play.google.com/store/apps/details?id=$packageName';

  static String get appStoreUrl {
    try {
      if (AppConfig.isInitialized) {
        final candidate = AppConfig.current.appStoreUrl.trim();
        if (_isValidHttpUrl(candidate)) return candidate;
      }
    } catch (_) {}
    return defaultProdAppStoreUrl;
  }

  static String get appStoreId {
    try {
      if (AppConfig.isInitialized) {
        final candidate = AppConfig.current.appStoreId.trim();
        if (candidate.isNotEmpty) return candidate;
      }
    } catch (_) {}
    return defaultProdAppStoreId;
  }

  static String get appName {
    try {
      if (AppConfig.isInitialized) {
        final candidate = AppConfig.current.appName.trim();
        if (candidate.isNotEmpty) return candidate;
      }
    } catch (_) {}
    return defaultProdAppName;
  }

  static String get appScheme {
    try {
      if (AppConfig.isInitialized) {
        final candidate = AppConfig.current.appScheme.trim();
        if (candidate.isNotEmpty) return candidate;
      }
    } catch (_) {}
    return defaultProdAppScheme;
  }

  static String get appDomain {
    try {
      if (isDevEnvironmentActive) {
        if (AppConfig.isInitialized) {
          final candidate = AppConfig.current.appDomain.trim();
          if (candidate.isNotEmpty &&
              candidate != defaultProdDomain &&
              !candidate.contains('://') &&
              !candidate.contains(RegExp(r'\s'))) {
            return candidate;
          }
        }
        return defaultDevDomain;
      }
      if (AppConfig.isInitialized) {
        final candidate = AppConfig.current.appDomain.trim();
        if (candidate.isNotEmpty &&
            !candidate.contains(defaultDevDomain) &&
            !candidate.contains('://') &&
            !candidate.contains(RegExp(r'\s'))) {
          return candidate;
        }
      }
    } catch (_) {}
    return defaultProdDomain;
  }

  static String _buildDeepLinkUrl(
    String subPath, [
    Map<String, String>? queryParameters,
  ]) {
    final normalizedSubPath = subPath.startsWith('/') ? subPath : '/$subPath';
    final fullPath = '$deepLinkPathPrefix$normalizedSubPath';
    return Uri.https(
      deepLinkHost,
      fullPath,
      (queryParameters != null && queryParameters.isNotEmpty)
          ? queryParameters
          : null,
    ).toString();
  }

  /// 1. Peer Profile Deep Link
  static String getPeerProfileDeepLink(String peerId) {
    return _buildDeepLinkUrl('/share', {
      'type': 'peer_profile',
      'id': peerId,
    });
  }

  /// 2. Post / Recognition Deep Link
  static String getPostDeepLink(String postId) {
    return _buildDeepLinkUrl('/share', {
      'type': 'post',
      'id': postId,
    });
  }

  /// Business card link, the address inside a card's QR code. The web page
  /// shows the card and opens the app when it is installed.
  static String getCardDeepLink(String slug) {
    return _buildDeepLinkUrl('/share', {'type': 'card', 'id': slug});
  }

  /// 3. Circle Deep Link
  static String getCircleDeepLink(String circleId) {
    return _buildDeepLinkUrl('/share', {
      'type': 'circle',
      'id': circleId,
    });
  }

  /// 4. Join Circle Deep Link
  static String get joinCircleDeepLink =>
      _buildDeepLinkUrl('/share', {'type': 'join_circle'});

  /// 5. Connections Deep Link
  static String get connectionsDeepLink =>
      _buildDeepLinkUrl('/share', {'type': 'connections'});

  /// 6. Requests Deep Link
  static String get requestsDeepLink =>
      _buildDeepLinkUrl('/share', {'type': 'requests'});

  /// 7. Referral / Register Deep Link
  static String getRegisterDeepLink(String refCode, {String? peerId}) {
    final cleanCode = refCode.trim();
    if (cleanCode.isNotEmpty) {
      return _buildDeepLinkUrl('/register', {'ref': cleanCode});
    }
    if (peerId != null && peerId.trim().isNotEmpty) {
      return _buildDeepLinkUrl('/register', {'ref': peerId.trim()});
    }
    return _buildDeepLinkUrl('/register');
  }

  /// 8. Unified Invite Deep Link
  static String getInviteDeepLink({required String refCode, String? peerId}) {
    return getRegisterDeepLink(refCode, peerId: peerId);
  }

  /// 8. Custom Scheme deep link to navigate directly to the Join Circle/Chapter tab
  static String get joinCircleSchemeLink => '$appScheme://join_circle';

  /// 9. Universal deep link URL to navigate directly to an event pass / QR screen
  static String getEventQrDeepLink(
    String eventId, {
    String? occurrenceId,
    String? registrationId,
  }) {
    final queryParams = <String, String>{'type': 'event_qr', 'id': eventId};
    if (occurrenceId != null && occurrenceId.isNotEmpty) {
      queryParams['occurrence_id'] = occurrenceId;
    }
    if (registrationId != null && registrationId.isNotEmpty) {
      queryParams['registration_id'] = registrationId;
    }
    return _buildDeepLinkUrl('/share', queryParams);
  }

  /// Custom Scheme deep link to navigate directly to an event pass / QR screen
  static String getEventQrSchemeLink(
    String eventId, {
    String? occurrenceId,
    String? registrationId,
  }) {
    final query = <String, String>{
      'id': eventId,
      if (occurrenceId != null && occurrenceId.isNotEmpty)
        'occurrence_id': occurrenceId,
      if (registrationId != null && registrationId.isNotEmpty)
        'registration_id': registrationId,
    };
    return Uri(
      scheme: appScheme,
      host: 'event_qr',
      queryParameters: query,
    ).toString();
  }

  /// 10. Testimonial Deep Link
  static String getTestimonialDeepLink({
    String? testimonialId,
    String? peerId,
    String? tab,
  }) {
    final queryParams = <String, String>{
      'type': 'testimonial',
      if (testimonialId != null && testimonialId.isNotEmpty)
        'id': testimonialId,
      if (peerId != null && peerId.isNotEmpty) 'peer_id': peerId,
      if (tab != null && tab.isNotEmpty) 'tab': tab,
    };
    return _buildDeepLinkUrl('/share', queryParams);
  }

  /// 11. Business Deal Deep Link
  static String getBusinessDealDeepLink({
    String? dealId,
    String? peerId,
    String? tab,
  }) {
    final queryParams = <String, String>{
      'type': 'business_deal',
      if (dealId != null && dealId.isNotEmpty) 'id': dealId,
      if (peerId != null && peerId.isNotEmpty) 'peer_id': peerId,
      if (tab != null && tab.isNotEmpty) 'tab': tab,
    };
    return _buildDeepLinkUrl('/share', queryParams);
  }

  /// 12. Referral Deep Link
  static String getReferralDeepLink({
    String? referralId,
    String? peerId,
    String? tab,
  }) {
    final queryParams = <String, String>{
      'type': 'referral',
      if (referralId != null && referralId.isNotEmpty) 'id': referralId,
      if (peerId != null && peerId.isNotEmpty) 'peer_id': peerId,
      if (tab != null && tab.isNotEmpty) 'tab': tab,
    };
    return _buildDeepLinkUrl('/share', queryParams);
  }

  /// 13. Requirement Deep Link
  static String getRequirementDeepLink(String requirementId) {
    return _buildDeepLinkUrl('/share', {
      'type': 'requirement',
      'id': requirementId,
    });
  }

  /// 14. Event Deep Link
  static String getEventDeepLink(
    String eventId, {
    String? occurrenceId,
    String? refCode,
  }) {
    final cleanEventId = eventId.trim();
    final cleanOccId = occurrenceId?.trim();
    final cleanRefCode = refCode?.trim();
    final effectiveId = cleanEventId.isNotEmpty
        ? cleanEventId
        : (cleanOccId != null && cleanOccId.isNotEmpty ? cleanOccId : '');

    final queryParams = <String, String>{
      'type': 'event',
      if (effectiveId.isNotEmpty) 'id': effectiveId,
      if (cleanOccId != null &&
          cleanOccId.isNotEmpty &&
          cleanOccId != effectiveId)
        'occurrence_id': cleanOccId,
      if (cleanRefCode != null && cleanRefCode.isNotEmpty) 'ref': cleanRefCode,
    };
    return _buildDeepLinkUrl('/share', queryParams);
  }

  /// 15. Ask / Open Asks Deep Link
  static String getAskDeepLink(String askId, {String? tab}) {
    final queryParams = <String, String>{
      'type': 'ask',
      'id': askId,
      if (tab != null && tab.isNotEmpty) 'tab': tab,
    };
    return _buildDeepLinkUrl('/share', queryParams);
  }

  /// 16. Shorts / Peer Intro Video Deep Link
  static String getShortsDeepLink({String? videoId, String? peerId}) {
    final queryParams = <String, String>{
      'type': 'intro',
      if (videoId != null && videoId.isNotEmpty) 'id': videoId,
      if (peerId != null && peerId.isNotEmpty) 'peer_id': peerId,
    };
    return _buildDeepLinkUrl('/share', queryParams);
  }

  /// 18. Become a Leader / Leadership Role Deep Link
  static String get becomeLeaderDeepLink =>
      _buildDeepLinkUrl('/share', {'type': 'become_leader'});

  /// Custom Scheme deep link to navigate directly to the Become a Leader screen
  static String get becomeLeaderSchemeLink => '$appScheme://become_leader';
}

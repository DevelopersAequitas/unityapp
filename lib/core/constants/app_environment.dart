import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

enum Flavor { dev, prod }

enum Product { peers, greenpreneur, fampreneur }

class AppEnvironment {
  static Product get product {
    if (appFlavor != null) {
      final flavorLower = appFlavor!.toLowerCase();
      if (flavorLower.contains('peers')) {
        return Product.peers;
      }
      if (flavorLower.contains('fampreneur') || flavorLower.contains('fempreneur')) {
        return Product.fampreneur;
      }
      if (flavorLower.contains('greenpreneur')) {
        return Product.greenpreneur;
      }
    }
    return Product.peers;
  }

  static Flavor flavor = kDebugMode ? Flavor.dev : Flavor.prod;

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
    'krushali@gmail.com',
    'dev1@gmail.com',
    'dev2@gmail.com',
    'dev3@gmail.com',
    'test@gmail.com',
    'test1@gmail.com',
    'tester@gmail.com',
    'tester1@gmail.com',
  ];

  static const List<String> devPasswordEmails = [
    'usera125@gmail.com',
    'hardik@gmail.com',
    'harsh@gmail.com',
    'urvashi@gmail.com',
    'dhruvil@gmail.com',
    'jay@gmail.com',
    'krushali@gmail.com',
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
    '9537639248',
    '919537639248',
  ];

  static String get baseUrl {
    if (product == Product.fampreneur) {
      switch (flavor) {
        case Flavor.prod:
          return 'https://unity.fempreneur.club/api/v1';
        case Flavor.dev:
          return 'https://dev.fempreneur.club/api/v1';
      }
    } else if (product == Product.greenpreneur) {
      switch (flavor) {
        case Flavor.prod:
          return 'https://unity.greenpreneur.in/api/v1';
        case Flavor.dev:
          return 'https://unity.greenpreneur.in/api/v1';
      }
    } else {
      switch (flavor) {
        case Flavor.prod:
          return 'https://peersunity.com/api/v1';
        case Flavor.dev:
          return 'https://dev.peersunity.com/api/v1';
      }
    }
  }

  static String get packageName {
    if (product == Product.fampreneur) {
      return 'com.unity.fempreneur';
    }
    return product == Product.greenpreneur
        ? 'com.unity.greenpreneur'
        : 'com.peers.peersunity';
  }

  static String get playStoreUrl {
    return 'https://play.google.com/store/apps/details?id=$packageName';
  }

  static String get appStoreUrl {
    if (product == Product.fampreneur) {
      return 'https://apps.apple.com/in/app/fempreneur-unity/id6799073359';
    }
    return product == Product.greenpreneur
        ? 'https://apps.apple.com/in/app/greenpreneur-unity/id6782311572'
        : 'https://apps.apple.com/in/app/peers-global-unity/id6739198477';
  }

  static String get appStoreId {
    if (product == Product.fampreneur) {
      return '6799073359';
    }
    return product == Product.greenpreneur ? '6782311572' : '6739198477';
  }

  static String get appName {
    if (product == Product.fampreneur) {
      return 'Fempreneur Unity';
    }
    return product == Product.greenpreneur
        ? 'Greenpreneur'
        : 'Peers Global Unity';
  }

  static String get appScheme {
    if (product == Product.fampreneur) {
      return 'fempreneur';
    }
    return product == Product.greenpreneur ? 'greenpreneur' : 'peersunity';
  }

  static String get appDomain {
    if (product == Product.fampreneur) {
      return flavor == Flavor.dev
          ? 'dev.fempreneur.club'
          : 'unity.fempreneur.club';
    }
    if (flavor == Flavor.dev) {
      return product == Product.greenpreneur
          ? 'unity.greenpreneur.in'
          : 'dev.peersunity.com';
    }
    return product == Product.greenpreneur
        ? 'unity.greenpreneur.in'
        : 'peersunity.com';
  }

  /// Universal deep link URL to navigate directly to the Join Circle/Chapter tab
  static String get joinCircleDeepLink {
    return 'https://$appDomain/share?type=join_circle';
  }

  /// Custom Scheme deep link to navigate directly to the Join Circle/Chapter tab
  static String get joinCircleSchemeLink {
    return '$appScheme://join_circle';
  }

  /// Universal deep link URL to navigate directly to an event pass / QR screen
  static String getEventQrDeepLink(
    String eventId, {
    String? occurrenceId,
    String? registrationId,
  }) {
    final queryParams = <String, String>{
      'type': 'event_qr',
      'id': eventId,
    };
    if (occurrenceId != null && occurrenceId.isNotEmpty) {
      queryParams['occurrence_id'] = occurrenceId;
    }
    if (registrationId != null && registrationId.isNotEmpty) {
      queryParams['registration_id'] = registrationId;
    }
    return Uri.https(appDomain, '/share', queryParams).toString();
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
}

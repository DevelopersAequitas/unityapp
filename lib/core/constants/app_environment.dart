import 'package:flutter/services.dart';

enum Flavor { dev, prod }

enum Product { peers, greenpreneur }

class AppEnvironment {
  static Product get product {
    if (appFlavor != null && appFlavor!.toLowerCase().contains('peers')) {
      return Product.peers;
    }
    return Product.greenpreneur;
  }

  static Flavor flavor = Flavor.prod;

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
    if (product == Product.greenpreneur) {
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
    return product == Product.greenpreneur
        ? 'com.unity.greenpreneur'
        : 'com.peers.peersunity';
  }

  static String get playStoreUrl {
    return 'https://play.google.com/store/apps/details?id=$packageName';
  }

  static String get appName {
    return product == Product.greenpreneur
        ? 'Greenpreneur'
        : 'Peers Global Unity';
  }

  static String get appScheme {
    return product == Product.greenpreneur ? 'greenpreneur' : 'peersunity';
  }

  static String get appDomain {
    if (flavor == Flavor.dev) {
      return product == Product.greenpreneur
          ? 'unity.greenpreneur.in'
          : 'dev.peersunity.com';
    }
    return product == Product.greenpreneur
        ? 'unity.greenpreneur.in'
        : 'peersunity.com';
  }
}

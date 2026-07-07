enum Flavor {
  dev,
  prod,
}

class AppEnvironment {
  static Flavor flavor = Flavor.dev;

  static String get baseUrl {
    switch (flavor) {
      case Flavor.prod:
        return 'https://peersunity.com/api/v1';
      case Flavor.dev:
      default:
        return 'https://dev.peersunity.com/api/v1';
    }
  }
}

enum Flavor { dev, prod }

class AppEnvironment {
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
    'dev1@gmail.com',
    'dev2@gmail.com',
    'dev3@gmail.com',
  ];

  static String get baseUrl {
    switch (flavor) {
      case Flavor.prod:
        return 'https://peersunity.com/api/v1';
      case Flavor.dev:
        return 'https://dev.peersunity.com/api/v1';
    }
  }
}

import 'package:unity/core/constants/app_environment.dart';

/// Central asset paths for the app. Use these so the Peers Global logo
/// and other brand assets are consistent everywhere (app icon, splash, login, etc.).
class AppAssets {
  AppAssets._();

  /// Logo (symbol + brand text) used for: app launcher icon, splash, welcome, login, OTP screens.
  static String get peersGlobalLogo {
    if (AppEnvironment.product == Product.fampreneur) {
      return 'assets/greenpreneur_logo.png';
    }
    return AppEnvironment.product == Product.greenpreneur
        ? 'assets/greenpreneur_logo.png'
        : 'assets/Peers Global Unity Logo.png';
  }

  /// Small circular unity icon.
  static String get unityLogo {
    if (AppEnvironment.product == Product.fampreneur) {
      return 'assets/greenpreneur unity.png';
    }
    return AppEnvironment.product == Product.greenpreneur
        ? 'assets/greenpreneur unity.png'
        : 'assets/unity.png';
  }

  /// Central collaboration floating action button image.
  static String get collaborationImage {
    if (AppEnvironment.product == Product.fampreneur) {
      return 'assets/greenpreneur colaboration.png';
    }
    return AppEnvironment.product == Product.greenpreneur
        ? 'assets/greenpreneur colaboration.png'
        : 'assets/colaboration.png';
  }
}

import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:unity/services/app_config_service.dart';
import 'package:unity/core/constants/app_environment.dart';

/// Central asset paths for the app. Use these so the Peers Global logo
/// and other brand assets are consistent everywhere (app icon, splash, login, etc.).
class AppAssets {
  AppAssets._();

  /// Logo (symbol + brand text) used for: app launcher icon, splash, welcome, login, OTP screens.
  static String get peersGlobalLogo {
    if (AppEnvironment.product == Product.fampreneur) {
      return 'assets/fempreneur_logo.png';
    }
    return AppEnvironment.product == Product.greenpreneur
        ? 'assets/greenpreneur_logo.png'
        : 'assets/Peers Global Unity Logo.png';
  }

  /// Small circular unity icon.
  static String get unityLogo {
    if (AppEnvironment.product == Product.fampreneur) {
      return 'assets/fempreneur_unity.png';
    }
    return AppEnvironment.product == Product.greenpreneur
        ? 'assets/greenpreneur unity.png'
        : 'assets/unity.png';
  }

  /// Central collaboration floating action button image.
  static String get collaborationImage {
    if (AppEnvironment.product == Product.fampreneur) {
      return 'assets/colaboration.png';
    }
    return AppEnvironment.product == Product.greenpreneur
        ? 'assets/greenpreneur colaboration.png'
        : 'assets/colaboration.png';
  }

  /// Returns a widget for the app logo. Loads dynamically from the API config
  /// if configured with a valid HTTP URL; otherwise falls back to local assets.
  static Widget getDynamicLogo({
    double? width,
    double? height,
    BoxFit fit = BoxFit.contain,
    Color? color,
    Alignment alignment = Alignment.center,
  }) {
    final String? logoUrl = AppConfigService.instance.getAppInfo('app_logo_url')
        ?? AppConfigService.instance.getAppInfo('logo_url_light');

    if (logoUrl != null && logoUrl.startsWith('http')) {
      return Image.network(
        logoUrl,
        width: width,
        height: height,
        fit: fit,
        color: color,
        alignment: alignment,
        errorBuilder: (context, error, stackTrace) {
          debugPrint('[DynamicLogo] Error loading network logo: $error. Falling back to asset.');
          return Image.asset(
            peersGlobalLogo,
            width: width,
            height: height,
            fit: fit,
            color: color,
            alignment: alignment,
          );
        },
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return SizedBox(
            width: width,
            height: height,
            child: Center(
              child: CircularProgressIndicator(
                value: loadingProgress.expectedTotalBytes != null
                    ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!
                    : null,
                strokeWidth: 2,
              ),
            ),
          );
        },
      );
    }

    if (AppEnvironment.product == Product.fampreneur) {
      return Image.asset(
        'assets/fempreneur_logo.png',
        width: width,
        height: height,
        fit: fit,
        color: color,
        alignment: alignment,
      );
    }

    return Image.asset(
      peersGlobalLogo,
      width: width,
      height: height,
      fit: fit,
      color: color,
      alignment: alignment,
    );
  }

  /// Returns a widget for the splash screen logo. Loads dynamically from the API config
  /// if configured with a valid HTTP URL; otherwise falls back to local assets.
  static Widget getDynamicSplashLogo({
    double? width,
    double? height,
    BoxFit fit = BoxFit.contain,
    Color? color,
    Alignment alignment = Alignment.center,
  }) {
    final String? logoUrl = AppConfigService.instance.getAppInfo('splash_logo_url')
        ?? AppConfigService.instance.getAppInfo('logo_url_splash')
        ?? AppConfigService.instance.getAppInfo('app_logo_url')
        ?? AppConfigService.instance.getAppInfo('logo_url_light');

    if (logoUrl != null && logoUrl.startsWith('http')) {
      return Image.network(
        logoUrl,
        width: width,
        height: height,
        fit: fit,
        color: color,
        alignment: alignment,
        errorBuilder: (context, error, stackTrace) {
          debugPrint('[DynamicLogo] Error loading network splash logo: $error. Falling back to asset.');
          return Image.asset(
            peersGlobalLogo,
            width: width,
            height: height,
            fit: fit,
            color: color,
            alignment: alignment,
          );
        },
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return SizedBox(
            width: width,
            height: height,
            child: Center(
              child: CircularProgressIndicator(
                value: loadingProgress.expectedTotalBytes != null
                    ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!
                    : null,
                strokeWidth: 2,
              ),
            ),
          );
        },
      );
    }

    if (AppEnvironment.product == Product.fampreneur) {
      return Image.asset(
        'assets/fempreneur_logo.png',
        width: width,
        height: height,
        fit: fit,
        color: color,
        alignment: alignment,
      );
    }

    return Image.asset(
      peersGlobalLogo,
      width: width,
      height: height,
      fit: fit,
      color: color,
      alignment: alignment,
    );
  }

  /// Asynchronously fetches logo bytes. If a network URL is configured dynamically,
  /// downloads them; otherwise loads the fallback local asset bytes.
  static Future<Uint8List> getLogoBytes() async {
    if (AppEnvironment.product == Product.fampreneur) {
      final data = await rootBundle.load('assets/fempreneur_logo.png');
      return data.buffer.asUint8List();
    }

    final String? logoUrl = AppConfigService.instance.getAppInfo('app_logo_url')
        ?? AppConfigService.instance.getAppInfo('logo_url_light');

    if (logoUrl != null && logoUrl.startsWith('http')) {
      try {
        final client = HttpClient();
        final request = await client.getUrl(Uri.parse(logoUrl));
        final response = await request.close();
        if (response.statusCode == 200) {
          return await consolidateHttpClientResponseBytes(response);
        }
      } catch (e) {
        debugPrint('[AppAssets] Error loading dynamic logo bytes: $e');
      }
    }
    final data = await rootBundle.load(peersGlobalLogo);
    return data.buffer.asUint8List();
  }
}

import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import 'app_flavor.dart';

/// Strongly typed application configuration model.
/// Supports dev and prod flavors for Peers Global.
class AppConfig {
  final AppFlavor flavor;
  final String appName;
  final String androidPackageName;
  final String iosBundleId;
  final String logoPath;
  final String appScheme;
  final String appDomain;
  final String devBaseUrl;
  final String prodBaseUrl;
  final String appStoreUrl;
  final String appStoreId;
  final ThemeData? themeData;
  final ThemeData? darkThemeData;

  const AppConfig({
    required this.flavor,
    required this.appName,
    required this.androidPackageName,
    required this.iosBundleId,
    required this.logoPath,
    required this.appScheme,
    required this.appDomain,
    required this.devBaseUrl,
    required this.prodBaseUrl,
    required this.appStoreUrl,
    required this.appStoreId,
    this.themeData,
    this.darkThemeData,
  });

  ThemeData get activeTheme => themeData ?? AppTheme.lightTheme;
  ThemeData get activeDarkTheme => darkThemeData ?? AppTheme.darkTheme;

  static const AppConfig defaultProdConfig = AppConfig(
    flavor: AppFlavor.prod,
    appName: 'Peers Global Unity',
    androidPackageName: 'com.peers.peersunity',
    iosBundleId: 'com.brapps.pgu',
    logoPath: 'assets/logo/peers_global_logo.png',
    appScheme: 'peersunity',
    appDomain: 'unity.peersglobal.com',
    devBaseUrl: 'https://dev.peersunity.com/api/v1',
    prodBaseUrl: 'https://unity.peersglobal.com/api/v1',
    appStoreUrl:
        'https://apps.apple.com/in/app/peers-global-unity/id6739198477',
    appStoreId: '6739198477',
  );

  static AppConfig? _current;

  /// Returns the current active configuration, safely defaulting to
  /// [defaultProdConfig] if not yet initialized.
  static AppConfig get current => _current ?? defaultProdConfig;

  /// Sets the active configuration.
  static void set(AppConfig config) {
    _current = config;
  }

  /// Helper to check if config is initialized
  static bool get isInitialized => _current != null;
}

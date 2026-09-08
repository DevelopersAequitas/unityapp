import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/services.dart';
import 'package:unity/services/app_config_service.dart';

import 'package:unity/core/constants/app_environment.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/services/deep_link_service.dart';
import 'package:unity/services/crashlytics_service.dart';
import 'package:unity/services/firebase_analytics_service.dart';
import 'package:unity/services/auth_storage.dart';

import 'package:unity/services/maintenance_service.dart';
import 'package:unity/firebase_options.dart';
import 'package:unity/http_overrides_stub.dart'
    if (dart.library.io) 'package:unity/http_overrides_io.dart'
    as http_overrides;
import 'package:unity/screen/splash_screen.dart';
import 'package:unity/app_bloc_providers.dart';

/// Global navigator key so we can show in‑app notfication banners and
/// navigate to screens from anywhere (including FCM listeners).
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

/// Top-level background message handler for Firebase Cloud Messaging (FCM).
/// This MUST be a top-level function for iOS background notification handling.
///
/// Called by iOS when a notification arrives while app is in background or terminated.
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  if (kReleaseMode) {
    debugPrint = (String? message, {int? wrapWidth}) {};
  }
  // Ensure Firebase is initialized in the background isolate (iOS requirement)
  if (Firebase.apps.isNotEmpty) {
    debugPrint('[FCM-BG] Firebase already initialized in background isolate');
  } else {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  }
  debugPrint(
    '[FCM-BG] Background message received in isolate: ${message.messageId}',
  );
}

void main() async {
  // Completely silence all debugPrint logs in production / release builds
  if (kReleaseMode) {
    debugPrint = (String? message, {int? wrapWidth}) {};
  }

  runZonedGuarded(
    () async {
      WidgetsFlutterBinding.ensureInitialized();
      if (kReleaseMode) {
        debugPrint = (String? message, {int? wrapWidth}) {};
      }
      http_overrides.initHttpOverrides();

      // Log resolved product flavor and compiled flavor info
      debugPrint('[AppConfig] Running product flavor: ${AppEnvironment.product.name} (appFlavor: $appFlavor)');

      // Load dynamic app configuration cache/defaults early
      await AppConfigService.instance.loadFromStorage();
      AppConfigService.instance.startBackgroundPolling();

      // Initialize maintenance state monitoring early
      MaintenanceService.instance.initialize();

      // Initialize flavor based on logged-in email
      try {
        final initialFlavor = AppEnvironment.flavor;
        final authStorage = AuthStorage();
        if (await authStorage.isLoggedIn()) {
          final email = await authStorage.getUserEmail();
          if (email != null && AppEnvironment.devEmails.contains(email.trim().toLowerCase())) {
            AppEnvironment.flavor = Flavor.dev;
          } else {
            AppEnvironment.flavor = kDebugMode ? Flavor.dev : initialFlavor;
          }
        } else {
          AppEnvironment.flavor = kDebugMode ? Flavor.dev : initialFlavor;
        }
      } catch (e) {
        debugPrint('Failed to load flavor configuration: $e');
        AppEnvironment.flavor = kDebugMode ? Flavor.dev : Flavor.prod;
      }

      // Initialize Firebase FIRST - required before registering background handler
      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

      // CRITICAL: Register background message handler IMMEDIATELY after Firebase init
      // This must happen before runApp() so iOS can properly route background notifications
      FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

      // Initialize Firebase Analytics
      await FirebaseAnalyticsService.initialize();

      // Set user ID for analytics if user is already logged in
      try {
        final authStorage = AuthStorage();
        final userId = await authStorage.getUserId();
        if (userId != null && userId.isNotEmpty) {
          await FirebaseAnalyticsService.setUserId(userId);
        }
      } catch (e) {
        debugPrint('Failed to restore analytics user ID on startup: $e');
      }

      // Initialize Crashlytics error handlers
      CrashlyticsService.initialize();

      // Set default System UI Overlay (Status Bar)
      SystemChrome.setSystemUIOverlayStyle(
        const SystemUiOverlayStyle(
          statusBarColor: Colors.white,
          statusBarIconBrightness: Brightness.dark,
          statusBarBrightness: Brightness.light,
        ),
      );

      // DeepLinkService is a singleton — initialise once here, before runApp.
      DeepLinkService.instance.init();

      runApp(const MyApp());
    },
    (error, stackTrace) {
      if (kReleaseMode) {
        CrashlyticsService.recordError(error, stackTrace);
      } else {
        debugPrint('[UncaughtError] $error\n$stackTrace');
      }
    },
    zoneSpecification: kReleaseMode
        ? ZoneSpecification(
            print: (Zone self, ZoneDelegate parent, Zone zone, String line) {
              // Completely silence all standard print() output in release / production builds
            },
          )
        : null,
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: appBlocProviders,
      child: AnimatedBuilder(
        animation: AppConfigService.instance,
        builder: (context, _) {
          return MaterialApp(
            key: ValueKey('app_config_v_${AppConfigService.instance.configVersion}'),
            debugShowCheckedModeBanner: false,
            title: AppConfigService.instance.getAppInfo('app_name') ?? AppEnvironment.appName,
            theme: ThemeData(
              useMaterial3: true,
              fontFamily: 'Libre_Franklin',
              primaryColor: AppColor.primary,
              colorScheme: ColorScheme.fromSeed(
                seedColor: AppColor.primary,
                primary: AppColor.primary,
              ),
              appBarTheme: const AppBarTheme(
                systemOverlayStyle: SystemUiOverlayStyle(
                  statusBarColor: Colors.white,
                  statusBarIconBrightness: Brightness.dark,
                   statusBarBrightness: Brightness.light,
                ),
              ),
            ),
            navigatorKey: rootNavigatorKey,
            navigatorObservers: [FirebaseAnalyticsService.observer],
            // Enforce consistent app font sizing across all devices by disabling system text/font scaling.
            builder: (context, child) {
              return MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.noScaling),
                child: child!,
              );
            },
            home: const SplashScreen(),
          );
        },
      ),
    );
  }
}

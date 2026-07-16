import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:unity/services/app_config_service.dart';

import 'package:unity/core/constants/app_environment.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/services/deep_link_service.dart';
import 'package:unity/services/crashlytics_service.dart';
import 'package:unity/services/firebase_analytics_service.dart';
import 'package:unity/services/auth_storage.dart';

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
  WidgetsFlutterBinding.ensureInitialized();
  http_overrides.initHttpOverrides();

  // Load package name and set product
  try {
    final packageInfo = await PackageInfo.fromPlatform();
    final packageName = packageInfo.packageName.toLowerCase();
    if (packageName.contains('greenpreneur')) {
      AppEnvironment.product = Product.greenpreneur;
    } else if (packageName.contains('peers')) {
      AppEnvironment.product = Product.peers;
    }
  } catch (e) {
    debugPrint('Failed to load package info: $e');
  }

  // Load dynamic app configuration cache/defaults early
  await AppConfigService.instance.loadFromStorage();
  AppConfigService.instance.startBackgroundPolling();

  // Initialize flavor based on logged-in email
  bool isAlreadyDev = AppEnvironment.flavor == Flavor.dev;
  try {
    final authStorage = AuthStorage();
    if (await authStorage.isLoggedIn()) {
      final email = await authStorage.getUserEmail();
      if (email != null && AppEnvironment.devEmails.contains(email.trim().toLowerCase())) {
        AppEnvironment.flavor = Flavor.dev;
      } else if (!isAlreadyDev) {
        AppEnvironment.flavor = Flavor.prod;
      }
    } else if (!isAlreadyDev) {
      AppEnvironment.flavor = Flavor.prod;
    }
  } catch (e) {
    debugPrint('Failed to load flavor configuration: $e');
    if (!isAlreadyDev) {
      AppEnvironment.flavor = Flavor.prod;
    }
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
            debugShowCheckedModeBanner: false,
            title: 'Unity App',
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

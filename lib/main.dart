import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:unity/firebase_options.dart';
import 'package:unity/bloc/auth/auth_bloc.dart';
import 'package:unity/bloc/login/login_bloc.dart';
import 'package:unity/bloc/register/register_bloc.dart';
import 'package:unity/bloc/post_feed/post_feed_bloc.dart';
import 'package:unity/bloc/coin/coin_bloc.dart';
import 'package:unity/services/auth_api_service.dart';
import 'package:unity/services/auth_service.dart';
import 'package:unity/services/push_notification_service.dart';
import 'package:unity/services/storage_service.dart';
import 'package:unity/screen/splash_screen.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:sizer/sizer.dart';
import 'package:unity/http_overrides_stub.dart'
    if (dart.library.io) 'package:unity/http_overrides_io.dart' as http_overrides;

/// Top-level background message handler for Firebase Cloud Messaging (FCM).
///
/// This is invoked when a push notification is received while the app is in
/// the background or terminated. It runs in its own isolate, so we must
/// re-initialize Firebase here.
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(
    options:
    DefaultFirebaseOptions.currentPlatform,
  );

  debugPrint(
    '[FCM] Background message: '
    'id=${message.messageId}, '
    'title=${message.notification?.title}, '
    'body=${message.notification?.body}, '
    'data=${message.data}',
  );
}

void main() async {
  // Ensure Flutter bindings are initialized before Firebase or any plugins.
  WidgetsFlutterBinding.ensureInitialized();

  // Allow self-signed certs for peersunity.com API (fixes CERTIFICATE_VERIFY_FAILED)
  http_overrides.initHttpOverrides();

  // Initialize Firebase (core SDK).
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Register the background message handler before any other messaging usage.
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  // Initialize FCM permissions, token handling, and foreground listeners.
  await PushNotificationService.instance.init();

  runApp(
    Sizer(
      builder: (context, orientation, deviceType) {
        return const MyApp();
      },
    ),
  );
}

/// MyApp - Root widget of the application
/// 
/// Provides BLoCs for state management:
/// - AuthBloc: Manages authentication state
/// - LoginBloc: Handles login business logic
/// - RegisterBloc: Handles registration business logic
/// 
/// Uses SplashScreen as the initial route, which checks authentication
/// and navigates to appropriate screen (HomeScreen or WelcomeScreen)
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Initialize services
    final authApiService = AuthApiService();
    final authService = AuthService();
    final storageService = StorageService();

    return MultiBlocProvider(
      providers: [
        // Auth BLoC for managing authentication state
        BlocProvider<AuthBloc>(
          create: (context) => AuthBloc(storageService: storageService),
        ),
        // Login BLoC for login functionality
        BlocProvider<LoginBloc>(
          create: (context) => LoginBloc(authApiService: authApiService),
        ),
        // Register BLoC for registration functionality
        BlocProvider<RegisterBloc>(
          create: (context) => RegisterBloc(authService: authService),
        ),
        // Post Feed BLoC for managing posts feed
        BlocProvider<PostFeedBloc>(
          create: (context) => PostFeedBloc(),
        ),
        // Coin BLoC for managing coins
        BlocProvider<CoinBloc>(
          create: (context) => CoinBloc(),
        ),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Unity App',
        builder: (context, child) {
          // Clamp text scaling to prevent extreme sizes while maintaining accessibility
          // Minimum: 0.85 (slightly smaller than default)
          // Maximum: 1.3 (allows larger text for accessibility, but prevents UI breaking)
          final mediaQuery = MediaQuery.of(context);
          final clampedTextScaler = mediaQuery.textScaler.clamp(
            minScaleFactor: 0.85,
            maxScaleFactor: 1.3,
          );
          
          return MediaQuery(
            data: mediaQuery.copyWith(textScaler: clampedTextScaler),
            child: child!,
          );
        },
        theme: ThemeData(
          primaryColor: AppColor.primary,
          useMaterial3: true,
          fontFamily: null, // Uses system font for better accessibility
          
          // Color Scheme
          colorScheme: ColorScheme.fromSeed(
            seedColor: AppColor.primary,
            primary: AppColor.primary,
            secondary: AppColor.secondary,
            surface: AppColor.background,
            error: AppColor.error,
          ),
          
          // Scaffold Background
          scaffoldBackgroundColor: AppColor.background,
          
          // AppBar Theme
          appBarTheme: AppBarTheme(
            titleTextStyle: AppTypography.appBarTitle,
            elevation: 0,
            scrolledUnderElevation: 0.5,
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            iconTheme: const IconThemeData(color: AppColor.textHeading),
            actionsIconTheme: const IconThemeData(color: AppColor.textHeading),
          ),
          
          // Text Theme - Maps to Material 3 text styles
          textTheme: TextTheme(
            // Display styles (for large headlines)
            displayLarge: AppTypography.headingLarge,
            displayMedium: AppTypography.headingMedium,
            displaySmall: AppTypography.title,
            
            // Headline styles
            headlineLarge: AppTypography.headingLarge,
            headlineMedium: AppTypography.headingMedium,
            headlineSmall: AppTypography.title,
            
            // Title styles
            titleLarge: AppTypography.title,
            titleMedium: AppTypography.titleSmall,
            titleSmall: AppTypography.cardTitle,
            
            // Body styles
            bodyLarge: AppTypography.body,
            bodyMedium: AppTypography.bodyMedium,
            bodySmall: AppTypography.bodySmall,
            
            // Label styles
            labelLarge: AppTypography.label,
            labelMedium: AppTypography.labelMedium,
            labelSmall: AppTypography.labelSmall,
          ),
          
          // Elevated Button Theme
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              textStyle: AppTypography.button,
              backgroundColor: AppColor.buttonPrimary,
              foregroundColor: AppColor.textOnPrimary,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
          
          // Outlined Button Theme
          outlinedButtonTheme: OutlinedButtonThemeData(
            style: OutlinedButton.styleFrom(
              textStyle: AppTypography.button,
              foregroundColor: AppColor.primary,
              side: const BorderSide(color: AppColor.primary),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
          
          // Text Button Theme
          textButtonTheme: TextButtonThemeData(
            style: TextButton.styleFrom(
              textStyle: AppTypography.button,
              foregroundColor: AppColor.primary,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            ),
          ),
          
          // Input Decoration Theme
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: AppColor.inputBackground,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            hintStyle: AppTypography.inputHint,
            labelStyle: AppTypography.inputLabel,
            errorStyle: AppTypography.caption.withColor(AppColor.error),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColor.inputBorder),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColor.inputBorder),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColor.inputBorderFocused, width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColor.error),
            ),
          ),
          
          // Card Theme
          cardTheme: CardThemeData(
            color: AppColor.cardBackground,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: AppColor.cardBorder, width: 1),
            ),
          ),
          
          // Divider Theme
          dividerTheme: const DividerThemeData(
            color: AppColor.divider,
            thickness: 1,
            space: 1,
          ),
          
          // Tab Bar Theme
          tabBarTheme: TabBarThemeData(
            labelStyle: AppTypography.tabLabelSelected,
            unselectedLabelStyle: AppTypography.tabLabel,
            labelColor: AppColor.primary,
            unselectedLabelColor: AppColor.textSecondary,
            indicatorColor: AppColor.primary,
            indicatorSize: TabBarIndicatorSize.tab,
          ),
          
          // Bottom Navigation Theme
          bottomNavigationBarTheme: BottomNavigationBarThemeData(
            backgroundColor: Colors.white,
            selectedItemColor: AppColor.primary,
            unselectedItemColor: AppColor.textSecondary,
            selectedLabelStyle: AppTypography.bottomNavLabel.withColor(AppColor.primary),
            unselectedLabelStyle: AppTypography.bottomNavLabel,
            type: BottomNavigationBarType.fixed,
            elevation: 8,
          ),
          
          // Dialog Theme
          dialogTheme: DialogThemeData(
            titleTextStyle: AppTypography.dialogTitle,
            contentTextStyle: AppTypography.dialogBody,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          
          // Snackbar Theme
          snackBarTheme: SnackBarThemeData(
            backgroundColor: AppColor.textHeading,
            contentTextStyle: AppTypography.body.withColor(Colors.white),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          
          // Chip Theme
          chipTheme: ChipThemeData(
            labelStyle: AppTypography.labelSmall,
            backgroundColor: AppColor.backgroundSecondary,
            selectedColor: AppColor.primaryUltraLight,
            side: BorderSide.none,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
        // SplashScreen checks token and navigates accordingly
        home: const SplashScreen(),
      ),
    );
  }
}

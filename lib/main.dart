import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/bloc/auth/auth_bloc.dart';
import 'package:unity/bloc/login/login_bloc.dart';
import 'package:unity/bloc/register/register_bloc.dart';
import 'package:unity/bloc/post_feed/post_feed_bloc.dart';
import 'package:unity/bloc/coin/coin_bloc.dart';
import 'package:unity/services/auth_api_service.dart';
import 'package:unity/services/auth_service.dart';
import 'package:unity/services/storage_service.dart';
import 'package:unity/screen/splash_screen.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:sizer/sizer.dart';
import 'package:unity/http_overrides_stub.dart'
    if (dart.library.io) 'package:unity/http_overrides_io.dart' as http_overrides;

void main() {
  // Allow self-signed certs for peersunity.com API (fixes CERTIFICATE_VERIFY_FAILED)
  http_overrides.initHttpOverrides();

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
          // Disable text scaling but keep Sizer-based responsiveness
          return MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaleFactor: 1.0),
            child: child!,
          );
        },
          theme: ThemeData(
            primaryColor: AppColor.primary,
            useMaterial3: true,
            // Typography Theme
            textTheme: const TextTheme(
              displayLarge: AppTypography.h1,
              displayMedium: AppTypography.h2,
              displaySmall: AppTypography.h3,
              headlineMedium: AppTypography.h4,
              headlineSmall: AppTypography.h5,
              titleLarge: AppTypography.h5,
              titleMedium: AppTypography.bodyLarge,
              titleSmall: AppTypography.bodyMedium,
              bodyLarge: AppTypography.bodyLarge,
              bodyMedium: AppTypography.bodyMedium,
              bodySmall: AppTypography.bodySmall,
              labelLarge: AppTypography.label,
              labelMedium: AppTypography.labelMedium,
              labelSmall: AppTypography.labelSmall,
            ),
            // AppBar Theme
            appBarTheme: const AppBarTheme(
              titleTextStyle: AppTypography.appBarTitle,
              elevation: 0,
              backgroundColor: Colors.white,
              iconTheme: IconThemeData(color: AppColor.textHeading),
            ),
          ),
          // SplashScreen checks token and navigates accordingly
          home: const SplashScreen(),
        ),

    );
        }
}

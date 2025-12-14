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

void main() {
  runApp(const MyApp());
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
        theme: ThemeData(
          primaryColor: const Color(0xFF0047AB),
          useMaterial3: true,
        ),
        // SplashScreen checks token and navigates accordingly
        home: const SplashScreen(),
      ),
    );
  }
}

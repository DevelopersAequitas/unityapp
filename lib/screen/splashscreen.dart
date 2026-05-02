import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/constants/app_assets.dart';
import 'package:unity/bloc/auth/auth_bloc.dart';
import 'package:unity/bloc/auth/auth_event.dart';
import 'package:unity/bloc/auth/auth_state.dart';
import 'package:unity/features/home/presentation/screens/home_screen.dart';
import 'package:unity/screen/main_layout_screen.dart';
import 'package:unity/screen/welcomescreen.dart';

class Splashscreen extends StatefulWidget {
  const Splashscreen({super.key});

  @override
  State<Splashscreen> createState() => _SplashscreenState();
}

class _SplashscreenState extends State<Splashscreen> {
  @override
  void initState() {
    super.initState();
    
    // Check authentication state
    context.read<AuthBloc>().add(const AuthCheckRequested());
  }

  void _navigateBasedOnAuth(AuthState state) {
    if (state is AuthAuthenticated) {
      // User is logged in, go to HomeScreen
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const MainLayoutScreen()),
      );
    } else if (state is AuthUnauthenticated) {
      // User is not logged in, go to WelcomeScreen
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const WelcomeScreen()),
      );
    }
    // If AuthLoading or AuthInitial, wait
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state is AuthAuthenticated || state is AuthUnauthenticated) {
          _navigateBasedOnAuth(state);
        }
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: Container(
            constraints: const BoxConstraints(
              maxHeight: 250,
              maxWidth: 300,
            ),
            padding: const EdgeInsets.all(16),
            alignment: Alignment.center,
            child: Image.asset(
              AppAssets.peersGlobalLogo,
              fit: BoxFit.contain,
              alignment: Alignment.center,
            ),
          ),
        ),
      ),
    );
  }
}

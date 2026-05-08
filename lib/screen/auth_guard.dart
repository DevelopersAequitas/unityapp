import 'package:flutter/material.dart';
import 'package:unity/screen/main_layout_screen.dart';
import 'package:unity/screen/welcomescreen.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/screen/login_screen.dart';

/// AuthGuard - Route guard that checks authentication before showing a screen
///
/// This widget ensures that:
/// 1. If user is logged in → Shows the protected screen (HomeScreen)
/// 2. If user is not logged in → Redirects to WelcomeScreen (login or sign up)
///
/// Usage: Wrap any protected screen with AuthGuard
class AuthGuard extends StatefulWidget {
  final Widget child;

  const AuthGuard({super.key, required this.child});

  @override
  State<AuthGuard> createState() => _AuthGuardState();
}

class _AuthGuardState extends State<AuthGuard> {
  final AuthStorage _authStorage = AuthStorage();
  bool _isChecking = true;
  bool _isAuthenticated = false;

  @override
  void initState() {
    super.initState();
    _checkAuthentication();
  }

  /// Checks if user is authenticated
  ///
  /// If no token is found, user is redirected to WelcomeScreen
  Future<void> _checkAuthentication() async {
    try {
      final isLoggedIn = await _authStorage.isLoggedIn();

      if (mounted) {
        setState(() {
          _isAuthenticated = isLoggedIn;
          _isChecking = false;
        });

        // If not authenticated, navigate to welcome (choose login or sign up)
        if (!isLoggedIn) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (context) => const WelcomeScreen()),
          );
        }
      }
    } catch (e) {
      // On error, redirect to welcome
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => const WelcomeScreen()),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Show loading while checking authentication
    if (_isChecking) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    // Show protected screen only if authenticated
    if (_isAuthenticated) {
      return widget.child;
    }

    // This should not be reached, but return welcome as fallback
    return const WelcomeScreen();
  }
}

/// GuestGuard - Route guard that redirects logged-in users away from guest screens
///
/// This widget ensures that:
/// 1. If user is logged in → Redirects to HomeScreen
/// 2. If user is not logged in → Shows the guest screen (Login/Register)
///
/// Usage: Wrap login/register screens with GuestGuard
class GuestGuard extends StatefulWidget {
  final Widget child;

  const GuestGuard({super.key, required this.child});

  @override
  State<GuestGuard> createState() => _GuestGuardState();
}

class _GuestGuardState extends State<GuestGuard> {
  final AuthStorage _authStorage = AuthStorage();

  @override
  void initState() {
    super.initState();
    // After first frame: if a session exists, leave guest routes. Never block
    // Welcome / Login / Register behind a loading screen — that hid the UI when
    // storage reads were slow or users expected to choose login vs sign up.
    WidgetsBinding.instance.addPostFrameCallback((_) => _redirectIfLoggedIn());
  }

  Future<void> _redirectIfLoggedIn() async {
    try {
      if (!mounted) return;
      final isLoggedIn = await _authStorage.isLoggedIn();
      if (!mounted) return;
      if (isLoggedIn) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (context) => const MainLayoutScreen(),
          ),
        );
      }
    } catch (_) {
      // Allow guest screen on any read error
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

import 'package:flutter/material.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/screen/home_screen.dart';
import 'package:unity/screen/login_screen.dart';

/// AuthGuard - Route guard that checks authentication before showing a screen
/// 
/// This widget ensures that:
/// 1. If user is logged in → Shows the protected screen (HomeScreen)
/// 2. If user is not logged in → Redirects to LoginScreen
/// 
/// Usage: Wrap any protected screen with AuthGuard
class AuthGuard extends StatefulWidget {
  final Widget child;

  const AuthGuard({
    super.key,
    required this.child,
  });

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
  /// If no token is found, user is redirected to LoginScreen
  Future<void> _checkAuthentication() async {
    try {
      final isLoggedIn = await _authStorage.isLoggedIn();
      
      if (mounted) {
        setState(() {
          _isAuthenticated = isLoggedIn;
          _isChecking = false;
        });

        // If not authenticated, navigate to login
        if (!isLoggedIn) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (context) => const LoginScreen()),
          );
        }
      }
    } catch (e) {
      // On error, redirect to login
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => const LoginScreen()),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Show loading while checking authentication
    if (_isChecking) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    // Show protected screen only if authenticated
    if (_isAuthenticated) {
      return widget.child;
    }

    // This should not be reached, but return login screen as fallback
    return const LoginScreen();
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

  const GuestGuard({
    super.key,
    required this.child,
  });

  @override
  State<GuestGuard> createState() => _GuestGuardState();
}

class _GuestGuardState extends State<GuestGuard> {
  final AuthStorage _authStorage = AuthStorage();
  bool _isChecking = true;

  @override
  void initState() {
    super.initState();
    _checkAuthentication();
  }

  /// Checks if user is authenticated
  /// 
  /// If user is logged in, redirect to HomeScreen
  Future<void> _checkAuthentication() async {
    try {
      final isLoggedIn = await _authStorage.isLoggedIn();
      
      if (mounted) {
        setState(() {
          _isChecking = false;
        });

        // If authenticated, redirect to home screen
        if (isLoggedIn) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (context) => const HomeScreen()),
          );
        }
      }
    } catch (e) {
      // On error, allow access to guest screen
      if (mounted) {
        setState(() {
          _isChecking = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Show loading while checking authentication
    if (_isChecking) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    // Show guest screen (login/register)
    return widget.child;
  }
}


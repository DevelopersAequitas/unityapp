import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/bloc/auth/auth_bloc.dart';
import 'package:unity/bloc/auth/auth_event.dart';
import 'package:unity/constants/app_assets.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/screen/home_screen.dart';
import 'package:unity/screen/welcomescreen.dart';

/// SplashScreen - Initial screen that checks authentication state
///
/// Navigation Flow:
/// 1. App starts → SplashScreen is shown
/// 2. Check if token exists in AuthStorage (persists across app updates)
/// 3. If token exists → Sync AuthBloc, navigate to HomeScreen
/// 4. If no token → Navigate to WelcomeScreen (user needs to login)
///
/// Token Persistence:
/// - Uses dual storage (secure storage + SharedPreferences)
/// - Survives app updates - user stays logged in when new version is installed
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  final AuthStorage _authStorage = AuthStorage();

  @override
  void initState() {
    super.initState();
    _checkAuthAndNavigate();
  }

  /// Checks authentication state and navigates accordingly
  /// 
  /// This method:
  /// 1. Checks if user is logged in via AuthStorage (immediately, no delay)
  /// 2. If logged in → Navigate directly to HomeScreen
  /// 3. If not logged in → Navigate to WelcomeScreen
  /// 
  /// IMPORTANT: This ensures logged-in users go directly to HomeScreen
  /// without seeing login/register screens when they reopen the app.
  Future<void> _checkAuthAndNavigate() async {
    // Small delay to show splash screen (optional - can be removed for instant navigation)
    await Future.delayed(const Duration(milliseconds: 500));
    
    if (!mounted) return;
    
    try {
      // Check if user is logged in by checking token
      // This check persists across app restarts
      // Priority: Check token directly first (most reliable method)
      final token = await _authStorage.getToken();
      final hasValidToken = token != null && token.isNotEmpty && token.trim().isNotEmpty;

      if (!mounted) return;

      // User is logged in if token exists and is valid
      if (hasValidToken) {
        // Load cached membership_status so premium gates work immediately,
        // before HomeScreen's profile API call finishes.
        await AccessControlService.loadFromStorage();

        // Sync AuthBloc so state is consistent across the app
        context.read<AuthBloc>().add(AuthLoggedIn(token!));
        // ✅ USER IS LOGGED IN → Navigate directly to HomeScreen
        // Token persists across app updates - no re-login needed
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => const HomeScreen()),
          (Route<dynamic> route) => false, // Remove all previous routes
        );
      } else {
        // ❌ USER IS NOT LOGGED IN → Navigate to WelcomeScreen (login/register)
        // Using pushAndRemoveUntil to clear entire navigation stack
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => const WelcomeScreen()),
          (Route<dynamic> route) => false, // Remove all previous routes
        );
      }
    } catch (e) {
      // On error, navigate to WelcomeScreen (safe default)
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => const WelcomeScreen()),
          (Route<dynamic> route) => false, // Remove all previous routes
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // App Logo
            Container(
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
            const SizedBox(height: 20),
            // Loading indicator (optional - shows app is checking auth)
            const CircularProgressIndicator(
              strokeWidth: 2,
            ),
          ],
        ),
      ),
    );
  }
}


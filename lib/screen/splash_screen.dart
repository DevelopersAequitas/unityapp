import 'package:flutter/material.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/screen/home_screen.dart';
import 'package:unity/screen/welcomescreen.dart';

/// SplashScreen - Initial screen that checks authentication state
/// 
/// Navigation Flow:
/// 1. App starts → SplashScreen is shown
/// 2. Check if token exists in AuthStorage
/// 3. If token exists → Navigate to HomeScreen (user is logged in)
/// 4. If no token → Navigate to WelcomeScreen (user needs to login)
/// 
/// Token Check:
/// - Uses AuthStorage.isLoggedIn() to check if user has valid token
/// - Token is stored in SharedPreferences and persists across app restarts
/// - This ensures users stay logged in even after closing the app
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
      // This is the primary check - if token exists, user is logged in
      // Token persistence ensures user stays logged in across app restarts
      if (hasValidToken) {
        // ✅ USER IS LOGGED IN → Navigate directly to HomeScreen
        // This is the key functionality: logged-in users skip login screen
        // Using pushAndRemoveUntil to clear entire navigation stack
        // This ensures user cannot go back to splash/login screens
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
                'assets/Peers Global Unity Logo.png',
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


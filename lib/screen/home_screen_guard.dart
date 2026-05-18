// import 'package:flutter/material.dart';
// import 'package:unity/screen/main_layout_screen.dart';
// import 'package:unity/screen/welcomescreen.dart';
// import 'package:unity/services/auth_storage.dart';
// import 'package:unity/screen/login_screen.dart';

// /// HomeScreenGuard - Wrapper widget that checks authentication before showing HomeScreen
// /// 
// /// This widget ensures that only authenticated users can access the HomeScreen.
// /// 
// /// Flow:
// /// 1. Checks if token exists in AuthStorage
// /// 2. If token exists → Shows HomeScreen
// /// 3. If no token → Redirects to WelcomeScreen
// /// 
// /// This provides an additional layer of security for protected routes.
// class HomeScreenGuard extends StatefulWidget {
//   const HomeScreenGuard({super.key});

//   @override
//   State<HomeScreenGuard> createState() => _HomeScreenGuardState();
// }

// class _HomeScreenGuardState extends State<HomeScreenGuard> {
//   final AuthStorage _authStorage = AuthStorage();
//   bool _isChecking = true;
//   bool _isAuthenticated = false;

//   @override
//   void initState() {
//     super.initState();
//     _checkAuthentication();
//   }

//   /// Checks if user is authenticated
//   /// 
//   /// If no token is found, user is redirected to WelcomeScreen
//   Future<void> _checkAuthentication() async {
//     try {
//       final isLoggedIn = await _authStorage.isLoggedIn();
      
//       if (mounted) {
//         setState(() {
//           _isAuthenticated = isLoggedIn;
//           _isChecking = false;
//         });

//         // If not authenticated, navigate to welcome (login or sign up)
//         if (!isLoggedIn) {
//           Navigator.of(context).pushReplacement(
//             MaterialPageRoute(builder: (context) => const WelcomeScreen()),
//           );
//         }
//       }
//     } catch (e) {
//       // On error, redirect to welcome
//       if (mounted) {
//         Navigator.of(context).pushReplacement(
//           MaterialPageRoute(builder: (context) => const WelcomeScreen()),
//         );
//       }
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     // Show loading while checking authentication
//     if (_isChecking) {
//       return const Scaffold(
//         body: Center(
//           child: CircularProgressIndicator(),
//         ),
//       );
//     }

//     // Show HomeScreen only if authenticated
//     if (_isAuthenticated) {
//       return const MainLayoutScreen();
//     }

//     // This should not be reached, but return welcome as fallback
//     return const WelcomeScreen();
//   }
// }


// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
// import 'package:unity/screen/login_screen.dart';
// import 'package:unity/services/api_service.dart';
// import 'package:unity/theme/color/app_color.dart';
// import 'package:unity/theme/typography/app_typography.dart';
// import 'package:unity/shared_widgets/shared_app_bar.dart';

// class ResetPasswordScreen extends StatefulWidget {
//   final String email;
//   final String otp;

//   const ResetPasswordScreen({
//     super.key,
//     required this.email,
//     required this.otp,
//   });

//   @override
//   State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
// }

// class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
//   // Form Controllers
//   final _formKey = GlobalKey<FormState>();
//   final _newPasswordController = TextEditingController();
//   final _confirmPasswordController = TextEditingController();

//   // Focus Nodes
//   final _newPasswordFocus = FocusNode();
//   final _confirmPasswordFocus = FocusNode();

//   // State
//   bool _isLoading = false;
//   bool _obscureNewPassword = true;
//   bool _obscureConfirmPassword = true;
//   final ApiService _apiService = ApiService();

//   @override
//   void dispose() {
//     _newPasswordController.dispose();
//     _confirmPasswordController.dispose();
//     _newPasswordFocus.dispose();
//     _confirmPasswordFocus.dispose();
//     super.dispose();
//   }

//   // Adaptive breakpoints
//   bool _isSmallPhone(double width) => width < 360;
//   bool _isPhone(double width) => width >= 360 && width < 600;
//   bool _isTablet(double width) => width >= 600 && width < 900;
//   bool _isDesktop(double width) => width >= 900;
//   bool _isLandscape(double width, double height) => width > height;

//   // Validate new password
//   String? _validateNewPassword(String? value) {
//     if (value == null || value.isEmpty) {
//       return 'Please enter a new password';
//     }
//     if (value.length < 6) {
//       return 'Password must be at least 6 characters';
//     }
//     return null;
//   }

//   // Validate confirm password
//   String? _validateConfirmPassword(String? value) {
//     if (value == null || value.isEmpty) {
//       return 'Please confirm your password';
//     }
//     if (value != _newPasswordController.text) {
//       return 'Passwords do not match';
//     }
//     return null;
//   }

//   Future<void> _handleResetPassword() async {
//     if (_formKey.currentState!.validate()) {
//       setState(() {
//         _isLoading = true;
//       });

//       // Unfocus keyboard
//       FocusScope.of(context).unfocus();

//       try {
//         // Call reset password API
//         final response = await _apiService.post(
//           '/auth/reset-password',
//           body: {
//             'email': widget.email,
//             'otp': widget.otp,
//             'password': _newPasswordController.text.trim(),
//             'password_confirmation': _confirmPasswordController.text.trim(),
//           },
//           requiresAuth: false,
//         );

//         if (mounted) {
//           setState(() {
//             _isLoading = false;
//           });

//           if (response.statusCode == 200 || response.statusCode == 201) {
//             // Password reset successful
//             ScaffoldMessenger.of(context).showSnackBar(
//               SnackBar(
//                 content: const Text('Password reset successfully!'),
//                 backgroundColor: Colors.green,
//                 behavior: SnackBarBehavior.floating,
//               ),
//             );

//             // Navigate to login screen
//             Navigator.pushAndRemoveUntil(
//               context,
//               MaterialPageRoute(builder: (context) => const LoginScreen()),
//               (Route<dynamic> route) => false,
//             );
//           } else {
//             // Handle error response
//             final errorMessage = _apiService.extractErrorMessage(response);
//             String displayMessage = errorMessage.isNotEmpty
//                 ? errorMessage
//                 : 'Failed to reset password. Please check your OTP and try again.';

//             // Check if OTP is invalid
//             if (response.statusCode == 422) {
//               displayMessage =
//                   'Invalid OTP or email. Please verify and try again.';
//             }

//             ScaffoldMessenger.of(context).showSnackBar(
//               SnackBar(
//                 content: Text(displayMessage),
//                 backgroundColor: Colors.red,
//                 behavior: SnackBarBehavior.floating,
//               ),
//             );
//           }
//         }
//       } catch (e) {
//         if (mounted) {
//           setState(() {
//             _isLoading = false;
//           });

//           ScaffoldMessenger.of(context).showSnackBar(
//             SnackBar(
//               content: const Text(
//                 'Network error. Please check your connection.',
//               ),
//               backgroundColor: Colors.red,
//               behavior: SnackBarBehavior.floating,
//             ),
//           );
//         }
//       }
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     final MediaQueryData mediaQuery = MediaQuery.of(context);
//     final double h = mediaQuery.size.height;
//     final double w = mediaQuery.size.width;
//     final double textScaleFactor = mediaQuery.textScaleFactor.clamp(0.8, 1.2);
//     final bool isLandscape = _isLandscape(w, h);
//     final bool isSmallPhone = _isSmallPhone(w);
//     final bool isTablet = _isTablet(w);
//     final bool isDesktop = _isDesktop(w);
//     final double viewInsets = mediaQuery.viewInsets.bottom;
//     final bool keyboardVisible = viewInsets > 0;

//     // Adaptive spacing
//     double getAdaptiveSpacing(double baseSpacing) {
//       if (isLandscape && !isDesktop) {
//         return baseSpacing * 0.6;
//       }
//       if (isSmallPhone) {
//         return baseSpacing * 0.8;
//       }
//       if (isDesktop) {
//         return baseSpacing * 1.2;
//       }
//       return baseSpacing;
//     }

//     // Adaptive padding
//     double getHorizontalPadding() {
//       if (isDesktop) return 32.0;
//       if (isTablet) return isLandscape ? 24.0 : 28.0;
//       if (isSmallPhone) return 12.0;
//       return 16.0;
//     }

//     double getVerticalPadding() {
//       if (keyboardVisible && isLandscape) return h * 0.01;
//       if (isLandscape && !isDesktop) return h * 0.015;
//       if (isSmallPhone) return h * 0.015;
//       if (isDesktop) return h * 0.03;
//       return h * 0.02;
//     }

//     return Scaffold(
//       backgroundColor: AppColor.white,
//       appBar: SharedAppBar(backgroundColor: AppColor.white, elevation: 0),
//       body: SafeArea(
//         minimum: EdgeInsets.only(bottom: keyboardVisible ? 8 : 0),
//         child: SingleChildScrollView(
//           physics: const BouncingScrollPhysics(),
//           keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
//           child: LayoutBuilder(
//             builder: (context, constraints) {
//               // Adaptive content width
//               double contentWidth;
//               if (isDesktop) {
//                 contentWidth = isLandscape ? 500 : 450;
//               } else if (isTablet) {
//                 contentWidth = isLandscape
//                     ? constraints.maxWidth * 0.75
//                     : constraints.maxWidth * 0.70;
//               } else {
//                 contentWidth = constraints.maxWidth * 0.92;
//               }

//               return Align(
//                 alignment: Alignment.topCenter,
//                 child: Container(
//                   width: contentWidth,
//                   padding: EdgeInsets.symmetric(
//                     horizontal: getHorizontalPadding(),
//                     vertical: getVerticalPadding(),
//                   ),
//                   child: Form(
//                     key: _formKey,
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.center,
//                       children: [
//                         // Heading
//                         _buildHeader(
//                           w,
//                           h,
//                           isTablet,
//                           isDesktop,
//                           isLandscape,
//                           isSmallPhone,
//                           textScaleFactor,
//                         ),
//                         SizedBox(height: getAdaptiveSpacing(h * 0.04)),

//                         // New Password Label
//                         _buildFieldLabel(
//                           "New Password",
//                           w,
//                           isTablet,
//                           isDesktop,
//                           isSmallPhone,
//                           textScaleFactor,
//                         ),
//                         SizedBox(height: getAdaptiveSpacing(h * 0.012)),

//                         // New Password Input Field
//                         _buildPasswordField(
//                           controller: _newPasswordController,
//                           focusNode: _newPasswordFocus,
//                           hint: "Enter new password",
//                           obscureText: _obscureNewPassword,
//                           onToggleVisibility: () {
//                             setState(() {
//                               _obscureNewPassword = !_obscureNewPassword;
//                             });
//                           },
//                           validator: _validateNewPassword,
//                           onFieldSubmitted: (value) {
//                             FocusScope.of(
//                               context,
//                             ).requestFocus(_confirmPasswordFocus);
//                           },
//                           w: w,
//                           isTablet: isTablet,
//                           isDesktop: isDesktop,
//                           isSmallPhone: isSmallPhone,
//                           textScaleFactor: textScaleFactor,
//                         ),
//                         SizedBox(height: getAdaptiveSpacing(h * 0.025)),

//                         // Confirm Password Label
//                         _buildFieldLabel(
//                           "Confirm Password",
//                           w,
//                           isTablet,
//                           isDesktop,
//                           isSmallPhone,
//                           textScaleFactor,
//                         ),
//                         SizedBox(height: getAdaptiveSpacing(h * 0.012)),

//                         // Confirm Password Input Field
//                         _buildPasswordField(
//                           controller: _confirmPasswordController,
//                           focusNode: _confirmPasswordFocus,
//                           hint: "Confirm new password",
//                           obscureText: _obscureConfirmPassword,
//                           onToggleVisibility: () {
//                             setState(() {
//                               _obscureConfirmPassword =
//                                   !_obscureConfirmPassword;
//                             });
//                           },
//                           validator: _validateConfirmPassword,
//                           onFieldSubmitted: (value) {
//                             _handleResetPassword();
//                           },
//                           w: w,
//                           isTablet: isTablet,
//                           isDesktop: isDesktop,
//                           isSmallPhone: isSmallPhone,
//                           textScaleFactor: textScaleFactor,
//                         ),
//                         SizedBox(height: getAdaptiveSpacing(h * 0.04)),

//                         // Reset Password Button
//                         _buildResetButton(
//                           w,
//                           h,
//                           isTablet,
//                           isDesktop,
//                           isSmallPhone,
//                           textScaleFactor,
//                         ),
//                       ],
//                     ),
//                   ),
//                 ),
//               );
//             },
//           ),
//         ),
//       ),
//     );
//   }

//   Widget _buildHeader(
//     double w,
//     double h,
//     bool isTablet,
//     bool isDesktop,
//     bool isLandscape,
//     bool isSmallPhone,
//     double textScaleFactor,
//   ) {
//     double getHeadingFontSize() {
//       if (isDesktop) return 36;
//       if (isTablet) return 32;
//       if (isSmallPhone) return w * 0.065;
//       return w * 0.07;
//     }

//     double getSubtitleFontSize() {
//       if (isDesktop) return 16;
//       if (isTablet) return 15;
//       if (isSmallPhone) return w * 0.035;
//       return w * 0.038;
//     }

//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.center,
//       children: [
//         Text(
//           "Reset Password",
//           textAlign: TextAlign.center,
//           style: AppTypography.headingLarge.copyWith(
//             color: AppColor.headingtext,
//           ),
//         ),
//         SizedBox(height: h * 0.015),
//         Text(
//           "Enter your new password below",
//           textAlign: TextAlign.center,
//           style: AppTypography.body.copyWith(color: Colors.grey.shade600),
//         ),
//       ],
//     );
//   }

//   Widget _buildFieldLabel(
//     String text,
//     double w,
//     bool isTablet,
//     bool isDesktop,
//     bool isSmallPhone,
//     double textScaleFactor,
//   ) {
//     double getLabelFontSize() {
//       if (isDesktop) return 16;
//       if (isTablet) return 15;
//       if (isSmallPhone) return w * 0.035;
//       return w * 0.038;
//     }

//     return Align(
//       alignment: Alignment.centerLeft,
//       child: Text(
//         text,
//         style: AppTypography.inputLabel.copyWith(color: AppColor.headingtext),
//       ),
//     );
//   }

//   Widget _buildPasswordField({
//     required TextEditingController controller,
//     required FocusNode focusNode,
//     required String hint,
//     required bool obscureText,
//     required VoidCallback onToggleVisibility,
//     required String? Function(String?) validator,
//     required void Function(String) onFieldSubmitted,
//     required double w,
//     required bool isTablet,
//     required bool isDesktop,
//     required bool isSmallPhone,
//     required double textScaleFactor,
//   }) {
//     double getInputFontSize() {
//       if (isDesktop) return 16;
//       if (isTablet) return 16;
//       if (isSmallPhone) return w * 0.040;
//       return w * 0.042;
//     }

//     return TextFormField(
//       controller: controller,
//       focusNode: focusNode,
//       obscureText: obscureText,
//       textInputAction: TextInputAction.next,
//       style: AppTypography.input.copyWith(color: AppColor.headingtext),
//       validator: validator,
//       onFieldSubmitted: onFieldSubmitted,
//       decoration: InputDecoration(
//         hintText: hint,
//         hintStyle: AppTypography.inputHint.copyWith(
//           color: Colors.grey.shade500,
//         ),
//         filled: true,
//         fillColor: Colors.grey.shade50,
//         contentPadding: EdgeInsets.symmetric(
//           horizontal: isDesktop ? 20 : (isTablet ? 18 : 16),
//           vertical: isDesktop ? 20 : (isTablet ? 18 : 16),
//         ),
//         suffixIcon: IconButton(
//           icon: Icon(
//             obscureText ? Icons.visibility_off : Icons.visibility,
//             color: Colors.grey.shade600,
//           ),
//           onPressed: onToggleVisibility,
//         ),
//         border: OutlineInputBorder(
//           borderRadius: BorderRadius.circular(12),
//           borderSide: BorderSide(color: Colors.grey.shade300, width: 1.5),
//         ),
//         enabledBorder: OutlineInputBorder(
//           borderRadius: BorderRadius.circular(12),
//           borderSide: BorderSide(color: Colors.grey.shade300, width: 1.5),
//         ),
//         focusedBorder: OutlineInputBorder(
//           borderRadius: BorderRadius.circular(12),
//           borderSide: BorderSide(
//             color: AppColor.buttonbackgroundcolor,
//             width: 2,
//           ),
//         ),
//         errorBorder: OutlineInputBorder(
//           borderRadius: BorderRadius.circular(12),
//           borderSide: const BorderSide(color: Colors.red, width: 1.5),
//         ),
//         focusedErrorBorder: OutlineInputBorder(
//           borderRadius: BorderRadius.circular(12),
//           borderSide: const BorderSide(color: Colors.red, width: 2),
//         ),
//       ),
//     );
//   }

//   Widget _buildResetButton(
//     double w,
//     double h,
//     bool isTablet,
//     bool isDesktop,
//     bool isSmallPhone,
//     double textScaleFactor,
//   ) {
//     double getButtonFontSize() {
//       if (isDesktop) return 18;
//       if (isTablet) return 18;
//       if (isSmallPhone) return w * 0.045;
//       return w * 0.048;
//     }

//     double getButtonHeight() {
//       if (isDesktop) return 56;
//       if (isTablet) return 54;
//       if (isSmallPhone) return h * 0.060;
//       return h * 0.065;
//     }

//     return SizedBox(
//       width: double.infinity,
//       height: getButtonHeight(),
//       child: ElevatedButton(
//         style: ElevatedButton.styleFrom(
//           backgroundColor: AppColor.buttonbackgroundcolor,
//           elevation: 2,
//           shadowColor: AppColor.buttonbackgroundcolor.withValues(alpha: 0.3),
//           shape: RoundedRectangleBorder(
//             borderRadius: BorderRadius.circular(12),
//           ),
//         ),
//         onPressed: _isLoading ? null : _handleResetPassword,
//         child: _isLoading
//             ? SizedBox(
//                 height: 20,
//                 width: 20,
//                 child: CircularProgressIndicator(
//                   strokeWidth: 2,
//                   valueColor: AlwaysStoppedAnimation<Color>(AppColor.white),
//                 ),
//               )
//             : Text(
//                 "Reset Password",
//                 style: AppTypography.button.copyWith(color: AppColor.white),
//               ),
//       ),
//     );
//   }
// }

// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:flutter/foundation.dart'
//     show kIsWeb, defaultTargetPlatform, TargetPlatform;
// import 'package:flutter/services.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter_bloc/flutter_bloc.dart';
// import 'package:unity/bloc/auth/auth_bloc.dart';
// import 'package:unity/bloc/auth/auth_event.dart';
// import 'package:unity/constants/app_assets.dart';
// import 'package:unity/screen/main_layout_screen.dart';
// import 'package:unity/services/access_control_service.dart';
// import 'package:unity/services/firebase_phone_auth_service.dart';
// import 'package:unity/theme/color/app_color.dart';
// import 'package:unity/theme/typography/app_typography.dart';
// import 'package:unity/shared_widgets/shared_app_bar.dart';

// class LoginOtpScreen extends StatefulWidget {
//   const LoginOtpScreen({super.key});

//   @override
//   State<LoginOtpScreen> createState() => _LoginOtpScreenState();
// }

// class _LoginOtpScreenState extends State<LoginOtpScreen> {
//   // Form Controllers
//   final _formKey = GlobalKey<FormState>();
//   final _phoneController = TextEditingController();
//   final _otpController = TextEditingController();

//   // Focus Nodes
//   final _phoneFocus = FocusNode();
//   final _otpFocus = FocusNode();

//   /// Firebase SMS is almost always 6 digits.
//   static const int _otpLength = 6;

//   bool _otpSent = false;
//   bool _isVerifying = false;
//   bool _isSendingOtp = false;

//   /// E.164 number for the active verification session (e.g. +91XXXXXXXXXX).
//   String? _phoneE164;

//   /// Must match the latest [codeSent] / [codeAutoRetrievalTimeout] value.
//   String? _verificationId;

//   /// From [codeSent]; required for [forceResendingToken] on resend.
//   int? _resendToken;

//   /// Increments on each [verifyPhoneNumber] start so late callbacks from a
//   /// previous attempt (especially [codeAutoRetrievalTimeout] after Resend)
//   /// cannot overwrite [_verificationId] and invalidate the current SMS.
//   int _phoneVerifyGeneration = 0;

//   bool get _nativePhoneSupported {
//     if (kIsWeb) return false;
//     return defaultTargetPlatform == TargetPlatform.android ||
//         defaultTargetPlatform == TargetPlatform.iOS;
//   }

//   bool get _hasActiveVerification =>
//       _verificationId != null && _verificationId!.trim().isNotEmpty;

//   @override
//   void dispose() {
//     _phoneController.dispose();
//     _otpController.dispose();
//     _phoneFocus.dispose();
//     _otpFocus.dispose();
//     super.dispose();
//   }

//   // Adaptive breakpoints
//   bool _isSmallPhone(double width) => width < 360;
//   bool _isTablet(double width) => width >= 600 && width < 900;
//   bool _isDesktop(double width) => width >= 900;
//   bool _isLandscape(double width, double height) => width > height;

//   void _snack(String message) {
//     if (!mounted) return;
//     ScaffoldMessenger.of(context).showSnackBar(
//       SnackBar(content: Text(message)),
//     );
//   }

//   /// After Firebase signs in: persists Firebase ID token for [AuthBloc].
//   /// If your APIs expect a Laravel token, exchange this JWT on the server first.
//   Future<void> _finalizeFirebaseSignIn() async {
//     final user = FirebaseAuth.instance.currentUser;
//     if (user == null || !mounted) return;

//     final idToken = await user.getIdToken();
//     if (!mounted || idToken == null || idToken.isEmpty) {
//       _snack('Signed in but could not read ID token. Try again.');
//       return;
//     }

//     await AccessControlService.loadFromStorage();
//     if (!mounted) return;

//     ScaffoldMessenger.of(context).clearSnackBars();
//     context.read<AuthBloc>().add(AuthLoggedIn(idToken));
//     Navigator.of(context).pushAndRemoveUntil(
//       MaterialPageRoute<void>(builder: (context) => const MainLayoutScreen()),
//       (Route<dynamic> r) => false,
//     );
//   }

//   Future<void> _onAutoVerified(
//     PhoneAuthCredential credential,
//     int generation,
//   ) async {
//     if (!mounted || generation != _phoneVerifyGeneration) return;
//     setState(() {
//       _isSendingOtp = false;
//       _otpSent = true;
//     });
//     try {
//       await FirebaseAuth.instance.signInWithCredential(credential);
//       if (!mounted || generation != _phoneVerifyGeneration) return;
//       setState(() => _isVerifying = false);
//       await _finalizeFirebaseSignIn();
//     } on FirebaseAuthException catch (e) {
//       if (!mounted || generation != _phoneVerifyGeneration) return;
//       setState(() => _isVerifying = false);
//       _snack(FirebasePhoneAuthService.messageForException(e));
//     } catch (e) {
//       if (!mounted || generation != _phoneVerifyGeneration) return;
//       setState(() => _isVerifying = false);
//       _snack('Auto sign-in failed: $e');
//     }
//   }

//   /// [isResend]: keep phone field locked; pass [_resendToken] into Firebase.
//   Future<void> _startPhoneVerification({required bool isResend}) async {
//     if (!_nativePhoneSupported) {
//       _snack(
//         'Phone sign-in with Firebase works on Android and iOS. '
//         'On web, Firebase uses reCAPTCHA in the browser.',
//       );
//       return;
//     }

//     if (!isResend) {
//       if (!_formKey.currentState!.validate()) return;
//     }

//     late final String e164;
//     try {
//       e164 = FirebasePhoneAuthService.formatPhoneE164India(
//         _phoneController.text,
//       );
//     } on FormatException catch (e) {
//       _snack(e.message);
//       return;
//     }

//     if (!isResend) {
//       _phoneE164 = e164;
//       _verificationId = null;
//       _resendToken = null;
//       _otpController.clear();
//     } else {
//       _otpController.clear();
//     }

//     if (isResend && _phoneE164 == null) {
//       _snack('Send OTP first.');
//       return;
//     }

//     final int generation = ++_phoneVerifyGeneration;
//     // Do not verify against an id from a prior session while SMS is in flight.
//     _verificationId = null;

//     setState(() {
//       _isSendingOtp = true;
//     });

//     try {
//       await FirebasePhoneAuthService.verifyPhoneNumber(
//         phoneNumberE164: isResend ? _phoneE164! : e164,
//         forceResendingToken: isResend ? _resendToken : null,
//         verificationCompleted: (PhoneAuthCredential c) =>
//             _onAutoVerified(c, generation),
//         verificationFailed: (FirebaseAuthException e) {
//           if (!mounted || generation != _phoneVerifyGeneration) return;
//           setState(() {
//             _isSendingOtp = false;
//           });
//           _snack(FirebasePhoneAuthService.messageForException(e));
//         },
//         codeSent: (String verificationId, int? resendToken) {
//           if (!mounted || generation != _phoneVerifyGeneration) return;
//           setState(() {
//             _isSendingOtp = false;
//             _otpSent = true;
//             _verificationId = verificationId;
//             _resendToken = resendToken;
//           });
//           WidgetsBinding.instance.addPostFrameCallback((_) {
//             if (mounted) _otpFocus.requestFocus();
//           });
//         },
//         codeAutoRetrievalTimeout: (String verificationId) {
//           if (!mounted || generation != _phoneVerifyGeneration) return;
//           if (verificationId.trim().isEmpty) return;
//           _verificationId = verificationId;
//         },
//       );
//     } catch (e) {
//       if (mounted && generation == _phoneVerifyGeneration) {
//         setState(() => _isSendingOtp = false);
//         _snack('Could not start verification: $e');
//       }
//     }
//   }

//   Future<void> _handleSendOtp() async {
//     await _startPhoneVerification(isResend: false);
//   }

//   Future<void> _handleResendOtp() async {
//     if (_isSendingOtp) return;
//     await _startPhoneVerification(isResend: true);
//   }

//   Future<void> _handleVerify() async {
//     final code = _otpController.text.trim();
//     if (code.length != _otpLength) return;

//     if (!_otpSent || !_hasActiveVerification) {
//       _snack('Wait for the SMS code or tap Send OTP.');
//       return;
//     }

//     setState(() => _isVerifying = true);

//     try {
//       await FirebasePhoneAuthService.signInWithSmsCode(
//         verificationId: _verificationId!.trim(),
//         smsCode: code,
//       );
//       if (!mounted) return;
//       setState(() => _isVerifying = false);
//       await _finalizeFirebaseSignIn();
//     } on FirebaseAuthException catch (e) {
//       if (!mounted) return;
//       setState(() => _isVerifying = false);
//       _snack(FirebasePhoneAuthService.messageForException(e));
//     } catch (e) {
//       if (!mounted) return;
//       setState(() => _isVerifying = false);
//       _snack('Verification failed: $e');
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     final MediaQueryData mediaQuery = MediaQuery.of(context);
//     final double h = mediaQuery.size.height;
//     final double w = mediaQuery.size.width;
//     final double textScaleFactor = MediaQuery.textScalerOf(context)
//         .clamp(minScaleFactor: 0.8, maxScaleFactor: 1.2)
//         .scale(1.0);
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
//       appBar: SharedAppBar(
//         backgroundColor: AppColor.white,
//         elevation: 0,
     
//       ),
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
//                 contentWidth = isLandscape ? 600 : 500;
//               } else if (isTablet) {
//                 contentWidth = isLandscape
//                     ? constraints.maxWidth * 0.85
//                     : constraints.maxWidth * 0.75;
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
//                       mainAxisSize: MainAxisSize.min,
//                       children: [
//                         // Logo
//                         _buildLogo(h, isTablet, isDesktop, isSmallPhone),
//                         SizedBox(height: getAdaptiveSpacing(h * 0.03)),

//                         // Header Section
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

//                         // Phone Number Section
//                         _buildPhoneSection(
//                           w,
//                           h,
//                           isTablet,
//                           isDesktop,
//                           isLandscape,
//                           isSmallPhone,
//                           textScaleFactor,
//                           getAdaptiveSpacing,
//                         ),

//                         SizedBox(height: getAdaptiveSpacing(h * 0.03)),

//                         // Divider
//                         _buildDivider(
//                           w,
//                           isTablet,
//                           isDesktop,
//                           isSmallPhone,
//                           textScaleFactor,
//                         ),

//                         SizedBox(height: getAdaptiveSpacing(h * 0.03)),

//                         // OTP Section
//                         _buildOtpSection(
//                           w,
//                           h,
//                           isTablet,
//                           isDesktop,
//                           isLandscape,
//                           isSmallPhone,
//                           textScaleFactor,
//                           getAdaptiveSpacing,
//                         ),

//                         SizedBox(height: getAdaptiveSpacing(h * 0.04)),

//                         // Terms of Service
//                         _buildTermsText(
//                           w,
//                           isTablet,
//                           isDesktop,
//                           isSmallPhone,
//                           textScaleFactor,
//                         ),

//                         SizedBox(height: getAdaptiveSpacing(h * 0.02)),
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

//   Widget _buildLogo(
//     double h,
//     bool isTablet,
//     bool isDesktop,
//     bool isSmallPhone,
//   ) {
//     double logoSize = isDesktop
//         ? 120
//         : (isTablet ? 100 : (isSmallPhone ? h * 0.12 : h * 0.15));

//     return Container(
//       constraints: BoxConstraints(
//         maxHeight: logoSize,
//         maxWidth: logoSize * 1.2, // Allow for wider logos
//       ),
//       padding: const EdgeInsets.all(8),
//       alignment: Alignment.center,
//       child: Image.asset(
//         AppAssets.peersGlobalLogo,
//         fit: BoxFit.contain,
//         alignment: Alignment.center,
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

//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.center,
//       children: [
//         Text(
//           "Welcome to Unity",
//           textAlign: TextAlign.center,
//           style: AppTypography.headingLarge.withColor(AppColor.headingtext),
//         ),
//         SizedBox(height: isLandscape && !isDesktop ? h * 0.005 : h * 0.01),
//         Text(
//           "Login to connect with your community",
//           textAlign: TextAlign.center,
//           style: AppTypography.body.withColor(Colors.grey.shade600),
//         ),
//       ],
//     );
//   }

//   Widget _buildPhoneSection(
//     double w,
//     double h,
//     bool isTablet,
//     bool isDesktop,
//     bool isLandscape,
//     bool isSmallPhone,
//     double textScaleFactor,
//     double Function(double) getAdaptiveSpacing,
//   ) {
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         // Phone Number Label
//         _buildFieldLabel(
//           "Phone Number",
//           w,
//           isTablet,
//           isDesktop,
//           isSmallPhone,
//           textScaleFactor,
//         ),
//         SizedBox(height: isLandscape && !isDesktop ? h * 0.005 : h * 0.008),
//         // Phone Input Field
//         _buildPhoneField(w, isTablet, isDesktop, isSmallPhone, textScaleFactor),
//         SizedBox(height: getAdaptiveSpacing(h * 0.025)),
//         // Send OTP Button
//         _buildSendOtpButton(
//           w,
//           h,
//           isTablet,
//           isDesktop,
//           isLandscape,
//           isSmallPhone,
//           textScaleFactor,
//         ),
//       ],
//     );
//   }

//   Widget _buildOtpSection(
//     double w,
//     double h,
//     bool isTablet,
//     bool isDesktop,
//     bool isLandscape,
//     bool isSmallPhone,
//     double textScaleFactor,
//     double Function(double) getAdaptiveSpacing,
//   ) {
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         // OTP Label
//         _buildFieldLabel(
//           "One-Time Password (OTP)",
//           w,
//           isTablet,
//           isDesktop,
//           isSmallPhone,
//           textScaleFactor,
//         ),
//         SizedBox(height: isLandscape && !isDesktop ? h * 0.005 : h * 0.008),
//         // OTP Input Field
//         _buildOtpField(w, isTablet, isDesktop, isSmallPhone, textScaleFactor),
//         SizedBox(height: getAdaptiveSpacing(h * 0.025)),
//         // Verify Button
//         _buildVerifyButton(
//           w,
//           h,
//           isTablet,
//           isDesktop,
//           isLandscape,
//           isSmallPhone,
//           textScaleFactor,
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

//     return Text(
//       text,
//       style: AppTypography.inputLabel.withColor(AppColor.headingtext),
//     );
//   }

//   Widget _buildPhoneField(
//     double w,
//     bool isTablet,
//     bool isDesktop,
//     bool isSmallPhone,
//     double textScaleFactor,
//   ) {

//     double getIconSize() {
//       if (isDesktop) return 24;
//       if (isTablet) return 22;
//       return 20;
//     }

//     double getHorizontalPadding() {
//       if (isDesktop) return 22;
//       if (isTablet) return 20;
//       if (isSmallPhone) return 14;
//       return 16;
//     }

//     double getVerticalPadding() {
//       if (isDesktop) return 22;
//       if (isTablet) return 20;
//       if (isSmallPhone) return 16;
//       return 18;
//     }

//     double getBorderRadius() {
//       if (isDesktop || isTablet) return 14;
//       return 12;
//     }

//     return TextFormField(
//       controller: _phoneController,
//       focusNode: _phoneFocus,
//       keyboardType: TextInputType.phone,
//       enabled: !_otpSent,
//       style: AppTypography.input.withColor(AppColor.headingtext),
//       validator: (value) {
//         if (value == null || value.trim().isEmpty) {
//           return 'Phone number is required';
//         }
//         final trimmedValue = value.trim().replaceAll(RegExp(r'[^0-9]'), '');
//         if (trimmedValue.length != 10) {
//           return 'Mobile number must be exactly 10 digits';
//         }
//         if (!RegExp(r'^[0-9]{10}$').hasMatch(trimmedValue)) {
//           return 'Please enter a valid 10-digit mobile number';
//         }
//         return null;
//       },
//       decoration: InputDecoration(
//         prefixIcon: Icon(
//           Icons.phone_outlined,
//           color: Colors.grey.shade600,
//           size: getIconSize(),
//         ),
//         hintText: "Enter Your Phone Number",
//         hintStyle: AppTypography.inputHint.withColor(Colors.grey.shade400),
//         filled: true,
//         fillColor: Colors.grey.shade50,
//         contentPadding: EdgeInsets.symmetric(
//           horizontal: getHorizontalPadding(),
//           vertical: getVerticalPadding(),
//         ),
//         border: OutlineInputBorder(
//           borderRadius: BorderRadius.circular(getBorderRadius()),
//           borderSide: BorderSide(color: Colors.grey.shade300, width: 1),
//         ),
//         enabledBorder: OutlineInputBorder(
//           borderRadius: BorderRadius.circular(getBorderRadius()),
//           borderSide: BorderSide(color: Colors.grey.shade300, width: 1),
//         ),
//         focusedBorder: OutlineInputBorder(
//           borderRadius: BorderRadius.circular(getBorderRadius()),
//           borderSide: BorderSide(
//             color: AppColor.buttonbackgroundcolor,
//             width: 2,
//           ),
//         ),
//         disabledBorder: OutlineInputBorder(
//           borderRadius: BorderRadius.circular(getBorderRadius()),
//           borderSide: BorderSide(color: Colors.grey.shade300, width: 1),
//         ),
//       ),
//     );
//   }

//   Widget _buildOtpField(
//     double w,
//     bool isTablet,
//     bool isDesktop,
//     bool isSmallPhone,
//     double textScaleFactor,
//   ) {
   
//     double getIconSize() {
//       if (isDesktop) return 24;
//       if (isTablet) return 22;
//       return 20;
//     }

//     double getHorizontalPadding() {
//       if (isDesktop) return 22;
//       if (isTablet) return 20;
//       if (isSmallPhone) return 14;
//       return 16;
//     }

//     double getVerticalPadding() {
//       if (isDesktop) return 22;
//       if (isTablet) return 20;
//       if (isSmallPhone) return 16;
//       return 18;
//     }

//     double getBorderRadius() {
//       if (isDesktop || isTablet) return 14;
//       return 12;
//     }

//     return TextFormField(
//       controller: _otpController,
//       focusNode: _otpFocus,
//       keyboardType: TextInputType.number,
//       maxLength: _otpLength,
//       enabled: _otpSent,
//       obscureText: false,
//       style: AppTypography.input.withColor(AppColor.headingtext),
//       inputFormatters: [FilteringTextInputFormatter.digitsOnly],
//       onChanged: (value) {
//         setState(() {}); // Update button state
//       },
//       decoration: InputDecoration(
//         prefixIcon: Icon(
//           Icons.lock_outline,
//           color: Colors.grey.shade600,
//           size: getIconSize(),
//         ),
//         hintText: "Enter 6-digit code",
//         hintStyle: AppTypography.inputHint.withColor(Colors.grey.shade400),
//         counterText: "",
//         filled: true,
//         fillColor: Colors.grey.shade50,
//         contentPadding: EdgeInsets.symmetric(
//           horizontal: getHorizontalPadding(),
//           vertical: getVerticalPadding(),
//         ),
//         border: OutlineInputBorder(
//           borderRadius: BorderRadius.circular(getBorderRadius()),
//           borderSide: BorderSide(color: Colors.grey.shade300, width: 1),
//         ),
//         enabledBorder: OutlineInputBorder(
//           borderRadius: BorderRadius.circular(getBorderRadius()),
//           borderSide: BorderSide(color: Colors.grey.shade300, width: 1),
//         ),
//         focusedBorder: OutlineInputBorder(
//           borderRadius: BorderRadius.circular(getBorderRadius()),
//           borderSide: BorderSide(
//             color: AppColor.buttonbackgroundcolor,
//             width: 2,
//           ),
//         ),
//         disabledBorder: OutlineInputBorder(
//           borderRadius: BorderRadius.circular(getBorderRadius()),
//           borderSide: BorderSide(color: Colors.grey.shade300, width: 1),
//         ),
//       ),
//     );
//   }

//   Widget _buildDivider(
//     double w,
//     bool isTablet,
//     bool isDesktop,
//     bool isSmallPhone,
//     double textScaleFactor,
//   ) {
   

//     return Row(
//       children: [
//         Expanded(child: Divider(color: Colors.grey.shade300, thickness: 1)),
//         Padding(
//           padding: const EdgeInsets.symmetric(horizontal: 12.0),
//           child: Text(
//             "Enter OTP below",
//             style: AppTypography.caption.withColor(Colors.grey.shade600),
//           ),
//         ),
//         Expanded(child: Divider(color: Colors.grey.shade300, thickness: 1)),
//       ],
//     );
//   }

//   Widget _buildSendOtpButton(
//     double w,
//     double h,
//     bool isTablet,
//     bool isDesktop,
//     bool isLandscape,
//     bool isSmallPhone,
//     double textScaleFactor,
//   ) {
//     double getButtonHeight() {
//       if (isDesktop) return 58;
//       if (isTablet) return isLandscape ? 52 : 56;
//       if (isSmallPhone) return h * 0.058;
//       return h * 0.065;
//     }

  

//     double getBorderRadius() {
//       if (isDesktop || isTablet) return 14;
//       return 12;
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
//             borderRadius: BorderRadius.circular(getBorderRadius()),
//           ),
//         ),
//         onPressed: _isSendingOtp
//             ? null
//             : (_otpSent ? _handleResendOtp : _handleSendOtp),
//         child: _isSendingOtp
//             ? SizedBox(
//                 height: 22,
//                 width: 22,
//                 child: CircularProgressIndicator(
//                   strokeWidth: 2,
//                   valueColor: AlwaysStoppedAnimation<Color>(AppColor.white),
//                 ),
//               )
//             : Text(
//                 _otpSent ? 'Resend OTP' : 'Send OTP',
//                 style: AppTypography.button,
//               ),
//       ),
//     );
//   }

//   Widget _buildVerifyButton(
//     double w,
//     double h,
//     bool isTablet,
//     bool isDesktop,
//     bool isLandscape,
//     bool isSmallPhone,
//     double textScaleFactor,
//   ) {
//     double getButtonHeight() {
//       if (isDesktop) return 58;
//       if (isTablet) return isLandscape ? 52 : 56;
//       if (isSmallPhone) return h * 0.058;
//       return h * 0.065;
//     }

//     double getButtonFontSize() {
//       if (isDesktop) return 19;
//       if (isTablet) return 18;
//       if (isSmallPhone) return w * 0.044;
//       return w * 0.048;
//     }

//     double getBorderRadius() {
//       if (isDesktop || isTablet) return 14;
//       return 12;
//     }

//     final bool isEnabled = _otpSent &&
//         _hasActiveVerification &&
//         _otpController.text.trim().length == _otpLength &&
//         !_isVerifying;

//     return SizedBox(
//       width: double.infinity,
//       height: getButtonHeight(),
//       child: ElevatedButton(
//         style: ElevatedButton.styleFrom(
//           backgroundColor: isEnabled
//               ? Colors.grey.shade200
//               : Colors.grey.shade100,
//           elevation: isEnabled ? 1 : 0,
//           shadowColor: Colors.transparent,
//           shape: RoundedRectangleBorder(
//             borderRadius: BorderRadius.circular(getBorderRadius()),
//           ),
//         ),
//         onPressed: isEnabled ? _handleVerify : null,
//         child: _isVerifying
//             ? SizedBox(
//                 height: getButtonFontSize(),
//                 width: getButtonFontSize(),
//                 child: CircularProgressIndicator(
//                   strokeWidth: 2,
//                   valueColor: AlwaysStoppedAnimation<Color>(
//                     AppColor.headingtext,
//                   ),
//                 ),
//               )
//             : Text(
//                 "Verify",
//                 style: AppTypography.button.withColor(AppColor.headingtext),
//               ),
//       ),
//     );
//   }

//   Widget _buildTermsText(
//     double w,
//     bool isTablet,
//     bool isDesktop,
//     bool isSmallPhone,
//     double textScaleFactor,
//   ) {
   
//     return Text(
//       "By continuing, you agree to our Terms of Service.",
//       textAlign: TextAlign.center,
//       style: AppTypography.caption.withColor(Colors.grey.shade500),
//     );
//   }
// }

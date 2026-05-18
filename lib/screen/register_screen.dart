// import 'package:flutter/material.dart';
// import 'package:flutter_bloc/flutter_bloc.dart';
// import 'package:unity/bloc/auth/auth_bloc.dart';
// import 'package:unity/bloc/auth/auth_event.dart';
// import 'package:unity/bloc/register/register_bloc.dart';
// import 'package:unity/bloc/register/register_event.dart';
// import 'package:unity/bloc/register/register_state.dart';
// import 'package:unity/screen/main_layout_screen.dart';
// import 'package:unity/screen/welcomescreen.dart';
// import 'package:unity/screen/auth_guard.dart';
// import 'package:unity/theme/color/app_color.dart';
// import 'package:unity/theme/typography/app_typography.dart';
// import 'package:unity/services/auth_api_service.dart';
// import 'package:unity/services/auth_storage.dart';
// import 'package:unity/shared_widgets/shared_app_bar.dart';
// import 'package:unity/shared_widgets/auth_terms_conditions_widget.dart';

// /// RegisterScreen - User registration screen
// ///
// /// This screen is wrapped with GuestGuard to ensure:
// /// - If user is logged in → Redirects to HomeScreen
// /// - If user is not logged in → Shows register screen
// class RegisterScreen extends StatefulWidget {
//   final String? referralCode;
//   const RegisterScreen({super.key, this.referralCode});

//   @override
//   State<RegisterScreen> createState() => _RegisterScreenState();
// }

// class _RegisterScreenState extends State<RegisterScreen> {
//   static const List<String> _designationOptions = [
//     'Founder',
//     'Co-Founder',
//     'Business Owner',
//     'Entrepreneur',
//     'Managing Director',
//     'Director',
//     'Partner',
//     'Consultant',
//     'Independent Professional',
//     'Chartered Accountant',
//     'Lawyer',
//     'Advisor',
//     'Startup Founder',
//     'Solopreneur',
//     'Self-Employed',
//     'Startup/Business Investor',
//   ];

//   // Form Controllers
//   final _formKey = GlobalKey<FormState>();
//   final _firstNameController = TextEditingController();
//   final _lastNameController = TextEditingController();
//   final _emailController = TextEditingController();
//   final _phoneController = TextEditingController();
//   final _businessController = TextEditingController();

//   /// Single-select designation (Position) from [_designationOptions].
//   String? _selectedDesignation;

//   // Focus Nodes for better UX
//   final _firstNameFocus = FocusNode();
//   final _lastNameFocus = FocusNode();
//   final _emailFocus = FocusNode();
//   final _phoneFocus = FocusNode();
//   final _businessFocus = FocusNode();
//   final _referralController = TextEditingController();
//   final _referralFocus = FocusNode();
//   bool _isVerifyingOtp = false;

//   final AuthApiService _authApiService = AuthApiService();

//   @override
//   void initState() {
//     super.initState();
//     if (widget.referralCode != null) {
//       _referralController.text = widget.referralCode!;
//     }
//   }

//   @override
//   void dispose() {
//     _firstNameController.dispose();
//     _lastNameController.dispose();
//     _emailController.dispose();
//     _phoneController.dispose();
//     _businessController.dispose();
//     _referralController.dispose();
//     _firstNameFocus.dispose();
//     _lastNameFocus.dispose();
//     _emailFocus.dispose();
//     _phoneFocus.dispose();
//     _businessFocus.dispose();
//     _referralFocus.dispose();
//     super.dispose();
//   }

//   Future<void> _submitRegistration() async {
//     if (!_formKey.currentState!.validate()) return;

//     FocusScope.of(context).unfocus();
//     setState(() => _isVerifyingOtp = true);

//     try {
//       await _authApiService.logout();

//       if (!mounted) return;
//       setState(() => _isVerifyingOtp = false);

//       context.read<RegisterBloc>().add(
//             RegisterSubmitted(
//               firstName: _firstNameController.text.trim(),
//               lastName: _lastNameController.text.trim(),
//               email: _emailController.text.trim(),
//               phone: _phoneController.text.trim(),
//               companyName: _businessController.text.trim(),
//               designation: (_selectedDesignation ?? '').trim(),
//               referralCode: _referralController.text.trim(),
//             ),
//           );
//     } catch (e) {
//       if (mounted) {
//         setState(() => _isVerifyingOtp = false);
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(
//             content: Text(e.toString()),
//             backgroundColor: Colors.red,
//             behavior: SnackBarBehavior.floating,
//           ),
//         );
//       }
//     }
//   }

//   // Adaptive breakpoints
//   bool _isSmallPhone(double width) => width < 360;
//   bool _isTablet(double width) => width >= 600 && width < 900;
//   bool _isDesktop(double width) => width >= 900;
//   bool _isLandscape(double width, double height) => width > height;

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
//     final double viewInsets = View.of(context).viewInsets.bottom;
//     final bool keyboardVisible = viewInsets > 0;

//     // Adaptive spacing based on device and orientation
//     double getAdaptiveSpacing(double baseSpacing) {
//       if (isLandscape && !isDesktop) {
//         return baseSpacing * 0.6; // Reduce spacing in landscape
//       }
//       if (isSmallPhone) {
//         return baseSpacing * 0.8; // Reduce spacing on small phones
//       }
//       if (isDesktop) {
//         return baseSpacing * 1.2; // Increase spacing on desktop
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

//     return GuestGuard(
//       child: Scaffold(
//         backgroundColor: AppColor.white,
//         appBar: SharedAppBar(
//           backgroundColor: AppColor.white,
//           elevation: 0,
//         leading: IconButton(
//             icon: Icon(
//               Icons.arrow_back_ios_new,
//               size: isTablet || isDesktop ? 22 : 20,
//             ),
//             color: AppColor.headingtext,
//             onPressed: () {
//               if (Navigator.of(context).canPop()) {
//                 Navigator.of(context).pop();
//               } else {
//                 Navigator.of(context).pushReplacement(
//                   MaterialPageRoute<void>(
//                     builder: (context) => const WelcomeScreen(),
//                   ),
//                 );
//               }
//             },
//           ),
//         ),
//         body: SafeArea(
//           minimum: EdgeInsets.only(bottom: keyboardVisible ? 8 : 0),
//           child: SingleChildScrollView(
//             physics: const AlwaysScrollableScrollPhysics(),
//             keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
//             child: LayoutBuilder(
//               builder: (context, constraints) {
//                 // Adaptive content width
//                 double contentWidth;
//                 if (isDesktop) {
//                   contentWidth = isLandscape ? 600 : 500;
//                 } else if (isTablet) {
//                   contentWidth = isLandscape
//                       ? constraints.maxWidth * 0.85
//                       : constraints.maxWidth * 0.75;
//                 } else {
//                   contentWidth = constraints.maxWidth * 0.92;
//                 }

//                 return Align(
//                   alignment: Alignment.topCenter,
//                   child: Container(
//                     width: contentWidth,
//                     padding: EdgeInsets.only(
//                       left: getHorizontalPadding(),
//                       right: getHorizontalPadding(),
//                       top: getVerticalPadding(),
//                       bottom: getVerticalPadding() + (keyboardVisible ? (viewInsets + 100.0) : 20.0),
//                     ),
//                     child: Form(
//                       key: _formKey,
//                       child: Column(
//                         crossAxisAlignment: CrossAxisAlignment.start,
//                         mainAxisSize: MainAxisSize.min,
//                         children: [
//                           // Header Section
//                           _buildHeader(
//                             w,
//                             h,
//                             isTablet,
//                             isDesktop,
//                             isLandscape,
//                             isSmallPhone,
//                             textScaleFactor,
//                           ),
//                           SizedBox(height: getAdaptiveSpacing(h * 0.025)),

//                           // Form Fields
//                           _buildFormFields(
//                             w,
//                             h,
//                             isTablet,
//                             isDesktop,
//                             isLandscape,
//                             isSmallPhone,
//                             textScaleFactor,
//                             getAdaptiveSpacing,
//                           ),

//                           SizedBox(height: getAdaptiveSpacing(h * 0.03)),

//                           // Register Button
//                           _buildRegisterButton(
//                             w,
//                             h,
//                             isTablet,
//                             isDesktop,
//                             isLandscape,
//                             isSmallPhone,
//                             textScaleFactor,
//                           ),

//                           SizedBox(height: getAdaptiveSpacing(h * 0.015)),

//                           const AuthTermsConditionsWidget(),
//                         ],
//                       ),
//                     ),
//                   ),
//                 );
//               },
//             ),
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
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Text(
//           "Create Account",
//           style: AppTypography.headingLarge.copyWith(
//             color: AppColor.headingtext,
//           ),
//         ),
//         SizedBox(height: isLandscape && !isDesktop ? h * 0.005 : h * 0.01),
//         Text(
//           "Fill in your details to get started",
//           style: AppTypography.bodyMedium.copyWith(color: Colors.grey.shade600),
//         ),
//       ],
//     );
//   }

//   Widget _buildFormFields(
//     double w,
//     double h,
//     bool isTablet,
//     bool isDesktop,
//     bool isLandscape,
//     bool isSmallPhone,
//     double textScaleFactor,
//     double Function(double) getAdaptiveSpacing,
//   ) {
//     double getFieldSpacing() {
//       if (isLandscape && !isDesktop) return h * 0.015;
//       if (isSmallPhone) return h * 0.018;
//       return h * 0.022;
//     }

//     double getLabelSpacing() {
//       if (isLandscape && !isDesktop) return h * 0.005;
//       return h * 0.008;
//     }

//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         // First Name
//         _buildFieldLabel(
//           "First Name",
//           w,
//           isTablet,
//           isDesktop,
//           isSmallPhone,
//           textScaleFactor,
//         ),
//         SizedBox(height: getLabelSpacing()),
//         _buildCustomField(
//           controller: _firstNameController,
//           focusNode: _firstNameFocus,
//           nextFocus: _lastNameFocus,
//           icon: Icons.person_outline,
//           hint: "Enter first name",
//           keyboardType: TextInputType.name,
//           textCapitalization: TextCapitalization.words,
//           w: w,
//           isTablet: isTablet,
//           isDesktop: isDesktop,
//           isSmallPhone: isSmallPhone,
//           textScaleFactor: textScaleFactor,
//           validator: (value) {
//             if (value == null || value.trim().isEmpty) {
//               return 'First name is required';
//             }
//             return null;
//           },
//         ),
//         SizedBox(height: getFieldSpacing()),

//         // Last Name
//         _buildFieldLabel(
//           "Last Name",
//           w,
//           isTablet,
//           isDesktop,
//           isSmallPhone,
//           textScaleFactor,
//         ),
//         SizedBox(height: getLabelSpacing()),
//         _buildCustomField(
//           controller: _lastNameController,
//           focusNode: _lastNameFocus,
//           nextFocus: _emailFocus,
//           icon: Icons.person_outline,
//           hint: "Enter last name",
//           keyboardType: TextInputType.name,
//           textCapitalization: TextCapitalization.words,
//           w: w,
//           isTablet: isTablet,
//           isDesktop: isDesktop,
//           isSmallPhone: isSmallPhone,
//           textScaleFactor: textScaleFactor,
//           validator: (value) {
//             if (value == null || value.trim().isEmpty) {
//               return 'Last name is required';
//             }
//             return null;
//           },
//         ),
//         SizedBox(height: getFieldSpacing()),

//         // Email
//         _buildFieldLabel(
//           "Email",
//           w,
//           isTablet,
//           isDesktop,
//           isSmallPhone,
//           textScaleFactor,
//         ),
//         SizedBox(height: getLabelSpacing()),
//         _buildCustomField(
//           controller: _emailController,
//           focusNode: _emailFocus,
//           nextFocus: _phoneFocus,
//           icon: Icons.email_outlined,
//           hint: "you@example.com",
//           keyboardType: TextInputType.emailAddress,
//           w: w,
//           isTablet: isTablet,
//           isDesktop: isDesktop,
//           isSmallPhone: isSmallPhone,
//           textScaleFactor: textScaleFactor,
//           validator: (value) {
//             if (value == null || value.trim().isEmpty) {
//               return 'Email is required';
//             }
//             final trimmedValue = value.trim();
//             final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
//             if (!emailRegex.hasMatch(trimmedValue)) {
//               return 'Please enter a valid email address';
//             }
//             return null;
//           },
//         ),
//         SizedBox(height: getFieldSpacing()),

//         // Phone Number
//         _buildFieldLabel(
//           "Phone Number",
//           w,
//           isTablet,
//           isDesktop,
//           isSmallPhone,
//           textScaleFactor,
//         ),
//         SizedBox(height: getLabelSpacing()),
//         _buildCustomField(
//           controller: _phoneController,
//           focusNode: _phoneFocus,
//           nextFocus: _businessFocus,
//           icon: Icons.phone_outlined,
//           hint: "+91 9876543210",
//           keyboardType: TextInputType.phone,
//           w: w,
//           isTablet: isTablet,
//           isDesktop: isDesktop,
//           isSmallPhone: isSmallPhone,
//           textScaleFactor: textScaleFactor,
//           validator: (value) {
//             if (value == null || value.trim().isEmpty) {
//               return 'Phone number is required';
//             }
//             final trimmedValue = value.trim().replaceAll(RegExp(r'[^0-9]'), '');
//             if (trimmedValue.length != 10) {
//               return 'Mobile number must be exactly 10 digits';
//             }
//             if (!RegExp(r'^[0-9]{10}$').hasMatch(trimmedValue)) {
//               return 'Please enter a valid 10-digit mobile number';
//             }
//             return null;
//           },
//         ),
//         SizedBox(height: getFieldSpacing()),

//         // Business Name
//         _buildFieldLabel(
//           "Business Name",
//           w,
//           isTablet,
//           isDesktop,
//           isSmallPhone,
//           textScaleFactor,
//         ),
//         SizedBox(height: getLabelSpacing()),
//         _buildCustomField(
//           controller: _businessController,
//           focusNode: _businessFocus,
//           nextFocus: null,
//           icon: Icons.business_outlined,
//           hint: "Enter business name",
//           keyboardType: TextInputType.text,
//           textCapitalization: TextCapitalization.words,
//           w: w,
//           isTablet: isTablet,
//           isDesktop: isDesktop,
//           isSmallPhone: isSmallPhone,
//           textScaleFactor: textScaleFactor,
//           validator: (value) {
//             if (value == null || value.trim().isEmpty) {
//               return 'Business name is required';
//             }
//             return null;
//           },
//         ),
//         SizedBox(height: getFieldSpacing()),

//         // Position (single-select)
//         _buildFieldLabel(
//           "Position",
//           w,
//           isTablet,
//           isDesktop,
//           isSmallPhone,
//           textScaleFactor,
//         ),
//         SizedBox(height: getLabelSpacing()),
//         _buildDesignationDropdown(
//           w: w,
//           isTablet: isTablet,
//           isDesktop: isDesktop,
//           isSmallPhone: isSmallPhone,
//         ),
//         SizedBox(height: getFieldSpacing()),

//         // Referral Code (Optional)
//         _buildFieldLabel(
//           "Referral Code (Optional)",
//           w,
//           isTablet,
//           isDesktop,
//           isSmallPhone,
//           textScaleFactor,
//         ),
//         SizedBox(height: getLabelSpacing()),
//         _buildCustomField(
//           controller: _referralController,
//           focusNode: _referralFocus,
//           nextFocus: null,
//           icon: Icons.card_giftcard_outlined,
//           hint: "Enter referral code",
//           keyboardType: TextInputType.text,
//           textCapitalization: TextCapitalization.characters,
//           w: w,
//           isTablet: isTablet,
//           isDesktop: isDesktop,
//           isSmallPhone: isSmallPhone,
//           textScaleFactor: textScaleFactor,
//           validator: (value) => null, // Optional
//         ),
//       ],
//     );
//   }

//   Widget _buildDesignationDropdown({
//     required double w,
//     required bool isTablet,
//     required bool isDesktop,
//     required bool isSmallPhone,
//   }) {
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

//     final decoration = InputDecoration(
//       prefixIcon: Icon(
//         Icons.work_outline,
//         color: Colors.grey.shade600,
//         size: getIconSize(),
//       ),
//       hintText: 'Select your position',
//       hintStyle: AppTypography.inputHint.copyWith(color: Colors.grey.shade400),
//       filled: true,
//       fillColor: Colors.grey.shade50,
//       contentPadding: EdgeInsets.symmetric(
//         horizontal: getHorizontalPadding(),
//         vertical: getVerticalPadding(),
//       ),
//       border: OutlineInputBorder(
//         borderRadius: BorderRadius.circular(getBorderRadius()),
//         borderSide: BorderSide(color: Colors.grey.shade300, width: 1),
//       ),
//       enabledBorder: OutlineInputBorder(
//         borderRadius: BorderRadius.circular(getBorderRadius()),
//         borderSide: BorderSide(color: Colors.grey.shade300, width: 1),
//       ),
//       focusedBorder: OutlineInputBorder(
//         borderRadius: BorderRadius.circular(getBorderRadius()),
//         borderSide: BorderSide(color: AppColor.buttonbackgroundcolor, width: 2),
//       ),
//       errorBorder: OutlineInputBorder(
//         borderRadius: BorderRadius.circular(getBorderRadius()),
//         borderSide: const BorderSide(color: Colors.red, width: 1),
//       ),
//       focusedErrorBorder: OutlineInputBorder(
//         borderRadius: BorderRadius.circular(getBorderRadius()),
//         borderSide: const BorderSide(color: Colors.red, width: 2),
//       ),
//     );

//     return DropdownButtonFormField<String>(
//       initialValue: _selectedDesignation,
//       isExpanded: true,
//       icon: Icon(
//         Icons.keyboard_arrow_down_rounded,
//         color: Colors.grey.shade600,
//         size: getIconSize() + 2,
//       ),
//       style: AppTypography.input.copyWith(color: AppColor.headingtext),
//       dropdownColor: AppColor.white,
//       decoration: decoration,
//       items: _designationOptions
//           .map(
//             (title) => DropdownMenuItem<String>(
//               value: title,
//               child: Text(title, overflow: TextOverflow.ellipsis, maxLines: 1),
//             ),
//           )
//           .toList(),
//       onChanged: (value) {
//         setState(() => _selectedDesignation = value);
//       },
//       validator: (value) {
//         if (value == null || value.isEmpty) {
//           return 'Please select a position';
//         }
//         return null;
//       },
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
//       style: AppTypography.inputLabel.copyWith(
//         color: AppColor.headingtext,
//         letterSpacing: 0.2,
//       ),
//     );
//   }

//   Widget _buildCustomField({
//     required TextEditingController controller,
//     required FocusNode focusNode,
//     required FocusNode? nextFocus,
//     required IconData icon,
//     required String hint,
//     required double w,
//     required bool isTablet,
//     required bool isDesktop,
//     required bool isSmallPhone,
//     required double textScaleFactor,
//     TextInputType keyboardType = TextInputType.text,
//     TextCapitalization textCapitalization = TextCapitalization.none,
//     String? Function(String?)? validator,
//     bool enabled = true,
//   }) {
    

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
//       controller: controller,
//       focusNode: focusNode,
//       enabled: enabled,
//       keyboardType: keyboardType,
//       textCapitalization: textCapitalization,
//       validator: validator,
//       scrollPadding: const EdgeInsets.only(bottom: 220.0),
//       style: AppTypography.input.copyWith(color: AppColor.headingtext),
//       onFieldSubmitted: (value) {
//         if (nextFocus != null) {
//           FocusScope.of(context).requestFocus(nextFocus);
//         } else {
//           focusNode.unfocus();
//         }
//       },
//       decoration: InputDecoration(
//         prefixIcon: Icon(
//           icon,
//           color: Colors.grey.shade600,
//           size: getIconSize(),
//         ),
//         hintText: hint,
//         hintStyle: AppTypography.inputHint.copyWith(
//           color: Colors.grey.shade400,
//         ),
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
//         errorBorder: OutlineInputBorder(
//           borderRadius: BorderRadius.circular(getBorderRadius()),
//           borderSide: const BorderSide(color: Colors.red, width: 1),
//         ),
//         focusedErrorBorder: OutlineInputBorder(
//           borderRadius: BorderRadius.circular(getBorderRadius()),
//           borderSide: const BorderSide(color: Colors.red, width: 2),
//         ),
//       ),
//     );
//   }

//   Widget _buildRegisterButton(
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

//     return BlocConsumer<RegisterBloc, RegisterState>(
//       listener: (context, state) async {
//         if (state is RegisterSuccess) {
//           // CRITICAL: Save token using AuthStorage (used by ApiService) with verification
//           // This ensures the token is properly saved and available for all API calls
//           if (state.token != null && state.token!.isNotEmpty) {
//             try {
//               // Save token using AuthStorage with verification
//               // This is the same storage that ApiService uses to get tokens
//               final authStorage = AuthStorage();
//               await authStorage.saveToken(state.token!);

//               // Verify token was saved correctly
//               final savedToken = await authStorage.getToken();
//               if (savedToken == null || savedToken.isEmpty) {
//                 // Token save failed - show error
//                 if (context.mounted) {
//                   ScaffoldMessenger.of(context).showSnackBar(
//                     const SnackBar(
//                       content: Text(
//                         'Failed to save authentication token. Please try logging in.',
//                       ),
//                       backgroundColor: Colors.red,
//                       behavior: SnackBarBehavior.floating,
//                       duration: Duration(seconds: 3),
//                     ),
//                   );
//                 }
//                 return;
//               }

//               if (!context.mounted) return;

//               // Also update AuthBloc state for consistency
//               context.read<AuthBloc>().add(AuthLoggedIn(state.token!));

//               // Wait a moment to ensure token is fully persisted
//               await Future.delayed(const Duration(milliseconds: 200));

//               // Navigate to HomeScreen
//               if (context.mounted) {
//                 Navigator.pushAndRemoveUntil(
//                   context,
//                   MaterialPageRoute(
//                     builder: (context) => const MainLayoutScreen(),
//                   ),
//                   (route) => false, // Remove all previous routes
//                 );

//                 // Show success message on HomeScreen
//                 Future.delayed(const Duration(milliseconds: 300), () {
//                   if (context.mounted) {
//                     ScaffoldMessenger.of(context).showSnackBar(
//                       const SnackBar(
//                         content: Text('Registration Successful!'),
//                         backgroundColor: Colors.green,
//                         behavior: SnackBarBehavior.floating,
//                         duration: Duration(seconds: 3),
//                       ),
//                     );
//                   }
//                 });
//               }
//             } catch (e) {
//               // Error saving token
//               if (context.mounted) {
//                 ScaffoldMessenger.of(context).showSnackBar(
//                   SnackBar(
//                     content: Text(
//                       'Error saving authentication: ${e.toString()}',
//                     ),
//                     backgroundColor: Colors.red,
//                     behavior: SnackBarBehavior.floating,
//                     duration: const Duration(seconds: 3),
//                   ),
//                 );
//               }
//             }
//           } else {
//             // No token in response - registration succeeded but no token
//             // User might need to login separately
//             if (context.mounted) {
//               ScaffoldMessenger.of(context).showSnackBar(
//                 const SnackBar(
//                   content: Text(
//                     'Registration successful, but no token received. Please login.',
//                   ),
//                   backgroundColor: Colors.orange,
//                   behavior: SnackBarBehavior.floating,
//                   duration: Duration(seconds: 3),
//                 ),
//               );
//             }
//           }
//         } else if (state is RegisterFailure) {
//           ScaffoldMessenger.of(context).showSnackBar(
//             SnackBar(
//               content: Text(state.message),
//               backgroundColor: Colors.red,
//               behavior: SnackBarBehavior.floating,
//               duration: const Duration(seconds: 3),
//             ),
//           );
//         }
//       },
//       builder: (context, state) {
//         final isLoading = state is RegisterLoading || _isVerifyingOtp;

//         return SizedBox(
//           width: double.infinity,
//           height: getButtonHeight(),
//           child: ElevatedButton(
//             style: ElevatedButton.styleFrom(
//               backgroundColor: AppColor.buttonbackgroundcolor,
//               elevation: 2,
//               shadowColor: AppColor.buttonbackgroundcolor.withValues(alpha: 0.3),
//               shape: RoundedRectangleBorder(
//                 borderRadius: BorderRadius.circular(getBorderRadius()),
//               ),
//               disabledBackgroundColor: Colors.grey.shade300,
//             ),
//             onPressed: isLoading ? null : _submitRegistration,
//             child: isLoading
//                 ? SizedBox(
//                     height: getButtonHeight() * 0.5,
//                     width: getButtonHeight() * 0.5,
//                     child: const CircularProgressIndicator(
//                       strokeWidth: 2,
//                       valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
//                     ),
//                   )
//                 : Text(
//                     "Register",
//                     style: AppTypography.button.copyWith(
//                       color: AppColor.white,
//                       letterSpacing: 0.5,
//                     ),
//                   ),
//           ),
//         );
//       },
//     );
//   }
// }

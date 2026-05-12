// import 'dart:io';
// import 'package:flutter/material.dart';
// import 'package:image_picker/image_picker.dart';
// import 'package:unity/theme/color/app_color.dart';
// import 'package:unity/theme/typography/app_typography.dart';
// import 'package:unity/widgets/custom_textfield.dart';
// import 'package:unity/widgets/custom_button.dart';
// import 'package:unity/services/profile_service.dart';
// import 'package:unity/services/auth_storage.dart';
// import 'package:intl/intl.dart';
// import 'package:unity/shared_widgets/shared_app_bar.dart';

// /// CompleteProfileScreen - Form to complete user profile
// ///
// /// This screen allows users to fill in the remaining profile fields:
// /// - About
// /// - Gender
// /// - Date of Birth
// /// - Experience Years
// /// - Experience Summary
// /// - City
// /// - Skills
// /// - Interests
// /// - Social Links (LinkedIn, Facebook, Instagram, Website)
// class CompleteProfileScreen extends StatefulWidget {
//   final String? firstName;
//   final String? lastName;
//   final String? companyName;
//   final String? designation;

//   const CompleteProfileScreen({
//     super.key,
//     this.firstName,
//     this.lastName,
//     this.companyName,
//     this.designation,
//   });

//   @override
//   State<CompleteProfileScreen> createState() => _CompleteProfileScreenState();
// }

// class _CompleteProfileScreenState extends State<CompleteProfileScreen> {
//   final _formKey = GlobalKey<FormState>();
//   final ProfileService _profileService = ProfileService();
//   final AuthStorage _authStorage = AuthStorage();

//   // Controllers
//   final _aboutController = TextEditingController();
//   final _experienceSummaryController = TextEditingController();
//   final _experienceYearsController = TextEditingController();
//   final _cityController = TextEditingController();
//   final _linkedinController = TextEditingController();
//   final _facebookController = TextEditingController();
//   final _instagramController = TextEditingController();
//   final _websiteController = TextEditingController();
//   final _skillController = TextEditingController();
//   final _interestController = TextEditingController();

//   // State
//   String? _selectedGender;
//   DateTime? _selectedDate;
//   final List<String> _skills = [];
//   final List<String> _interests = [];
//   bool _isLoading = false;
//   String? _profilePhotoId; // Store profile photo ID after upload
//   File? _selectedProfileImage;
//   final ImagePicker _imagePicker = ImagePicker();
//   bool _isUploadingImage = false;

//   @override
//   void dispose() {
//     _aboutController.dispose();
//     _experienceSummaryController.dispose();
//     _experienceYearsController.dispose();
//     _cityController.dispose();
//     _linkedinController.dispose();
//     _facebookController.dispose();
//     _instagramController.dispose();
//     _websiteController.dispose();
//     _skillController.dispose();
//     _interestController.dispose();
//     super.dispose();
//   }

//   Future<void> _selectDate(BuildContext context) async {
//     final DateTime? picked = await showDatePicker(
//       context: context,
//       initialDate:
//           _selectedDate ??
//           DateTime.now().subtract(const Duration(days: 365 * 25)),
//       firstDate: DateTime(1950),
//       lastDate: DateTime.now(),
//       builder: (context, child) {
//         return Theme(
//           data: Theme.of(context).copyWith(
//             colorScheme: ColorScheme.light(
//               primary: AppColor.buttonbackgroundcolor,
//               onPrimary: Colors.white,
//               onSurface: Colors.black,
//             ),
//           ),
//           child: child!,
//         );
//       },
//     );
//     if (picked != null && picked != _selectedDate) {
//       setState(() {
//         _selectedDate = picked;
//       });
//     }
//   }

//   void _addSkill() {
//     if (_skillController.text.trim().isNotEmpty) {
//       setState(() {
//         _skills.add(_skillController.text.trim());
//         _skillController.clear();
//       });
//     }
//   }

//   void _removeSkill(int index) {
//     setState(() {
//       _skills.removeAt(index);
//     });
//   }

//   void _addInterest() {
//     if (_interestController.text.trim().isNotEmpty) {
//       setState(() {
//         _interests.add(_interestController.text.trim());
//         _interestController.clear();
//       });
//     }
//   }

//   void _removeInterest(int index) {
//     setState(() {
//       _interests.removeAt(index);
//     });
//   }

//   Future<void> _pickProfileImage(ImageSource source) async {
//     try {
//       final XFile? image = await _imagePicker.pickImage(
//         source: source,
//         maxWidth: 1920,
//         maxHeight: 1920,
//         imageQuality: 85,
//       );

//       if (image != null) {
//         setState(() {
//           _selectedProfileImage = File(image.path);
//         });
//       }
//     } catch (e) {
//       if (mounted) {
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(
//             content: Text('Error picking image: ${e.toString()}'),
//             backgroundColor: Colors.red,
//           ),
//         );
//       }
//     }
//   }

//   Future<void> _showImageSourceDialog() async {
//     showModalBottomSheet(
//       context: context,
//       backgroundColor: Colors.transparent,
//       builder: (context) => Container(
//         decoration: const BoxDecoration(
//           color: Colors.white,
//           borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
//         ),
//         child: SafeArea(
//           child: Column(
//             mainAxisSize: MainAxisSize.min,
//             children: [
//               ListTile(
//                 leading: const Icon(
//                   Icons.photo_library,
//                   color: AppColor.buttonbackgroundcolor,
//                 ),
//                 title: const Text('Choose from Gallery'),
//                 onTap: () {
//                   Navigator.pop(context);
//                   _pickProfileImage(ImageSource.gallery);
//                 },
//               ),
//               ListTile(
//                 leading: const Icon(
//                   Icons.camera_alt,
//                   color: AppColor.buttonbackgroundcolor,
//                 ),
//                 title: const Text('Take a Photo'),
//                 onTap: () {
//                   Navigator.pop(context);
//                   _pickProfileImage(ImageSource.camera);
//                 },
//               ),
//               const SizedBox(height: 8),
//             ],
//           ),
//         ),
//       ),
//     );
//   }

//   Future<void> _uploadProfileImage() async {
//     if (_selectedProfileImage == null) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(
//           content: Text('Please select an image first'),
//           backgroundColor: Colors.red,
//         ),
//       );
//       return;
//     }

//     setState(() {
//       _isUploadingImage = true;
//     });

//     try {
//       // Upload image to /files/upload endpoint
//       final result = await _profileService.uploadFile(_selectedProfileImage!);

//       if (mounted) {
//         setState(() {
//           _isUploadingImage = false;
//         });

//         if (result['success'] == true) {
//           // Store the file ID for profile update
//           final uploadedId = result['file_id'] as String?;
//           setState(() {
//             _profilePhotoId = uploadedId;
//           });

//           // Debug: Print stored ID
//           print('Stored profile photo ID: $_profilePhotoId');

//           ScaffoldMessenger.of(context).showSnackBar(
//             SnackBar(
//               content: Text(
//                 result['message'] ?? 'Profile picture uploaded successfully',
//               ),
//               backgroundColor: Colors.green,
//               duration: const Duration(seconds: 3),
//             ),
//           );
//         } else {
//           // Show detailed error message
//           final errorMessage =
//               result['message'] ?? 'Failed to upload profile picture';
//           ScaffoldMessenger.of(context).showSnackBar(
//             SnackBar(
//               content: Text(errorMessage),
//               backgroundColor: Colors.red,
//               duration: const Duration(seconds: 4),
//             ),
//           );
//         }
//       }
//     } catch (e) {
//       if (mounted) {
//         setState(() {
//           _isUploadingImage = false;
//         });
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(
//             content: Text('Error uploading image: ${e.toString()}'),
//             backgroundColor: Colors.red,
//             duration: const Duration(seconds: 4),
//           ),
//         );
//       }
//     }
//   }

//   Future<void> _submitProfile() async {
//     if (!_formKey.currentState!.validate()) {
//       return;
//     }

//     if (_selectedGender == null) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(
//           content: Text('Please select your gender'),
//           backgroundColor: Colors.red,
//         ),
//       );
//       return;
//     }

//     if (_selectedDate == null) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(
//           content: Text('Please select your date of birth'),
//           backgroundColor: Colors.red,
//         ),
//       );
//       return;
//     }

//     setState(() {
//       _isLoading = true;
//     });

//     try {
//       // Verify user is authenticated
//       final token = await _authStorage.getToken();
//       if (token == null || token.isEmpty) {
//         if (mounted) {
//           ScaffoldMessenger.of(context).showSnackBar(
//             const SnackBar(
//               content: Text('Please login again to continue'),
//               backgroundColor: Colors.red,
//             ),
//           );
//         }
//         setState(() {
//           _isLoading = false;
//         });
//         return;
//       }

//       // Call API to update profile
//       // Include profile photo ID if it was uploaded
//       print('Submitting profile with photo ID: $_profilePhotoId');

//       final result = await _profileService.updateProfile(
//         firstName: widget.firstName ?? '',
//         lastName: widget.lastName ?? '',
//         companyName: widget.companyName ?? '',
//         designation: widget.designation ?? '',
//         about: _aboutController.text.trim(),
//         gender: _selectedGender!,
//         dob: _selectedDate!,
//         experienceYears: int.tryParse(_experienceYearsController.text) ?? 0,
//         experienceSummary: _experienceSummaryController.text.trim(),
//         city: _cityController.text.trim().isNotEmpty
//             ? _cityController.text.trim()
//             : null,
//         skills: _skills,
//         interests: _interests,
//         linkedin: _linkedinController.text.trim().isNotEmpty
//             ? _linkedinController.text.trim()
//             : null,
//         facebook: _facebookController.text.trim().isNotEmpty
//             ? _facebookController.text.trim()
//             : null,
//         instagram: _instagramController.text.trim().isNotEmpty
//             ? _instagramController.text.trim()
//             : null,
//         website: _websiteController.text.trim().isNotEmpty
//             ? _websiteController.text.trim()
//             : null,
//         profilePhotoId: _profilePhotoId, // Include profile photo ID if uploaded
//       );

//       if (mounted) {
//         if (result['success'] == true) {
//           ScaffoldMessenger.of(context).showSnackBar(
//             SnackBar(
//               content: Text(
//                 result['message'] ?? 'Profile completed successfully!',
//               ),
//               backgroundColor: Colors.green,
//             ),
//           );
//           Navigator.pop(context, true); // Return true to indicate success
//         } else {
//           ScaffoldMessenger.of(context).showSnackBar(
//             SnackBar(
//               content: Text(result['message'] ?? 'Failed to update profile'),
//               backgroundColor: Colors.red,
//             ),
//           );
//         }
//       }
//     } catch (e) {
//       if (mounted) {
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(
//             content: Text('Error: ${e.toString()}'),
//             backgroundColor: Colors.red,
//           ),
//         );
//       }
//     } finally {
//       if (mounted) {
//         setState(() {
//           _isLoading = false;
//         });
//       }
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     final screenWidth = MediaQuery.of(context).size.width;
//     final screenHeight = MediaQuery.of(context).size.height;
//     final isTablet = screenWidth >= 600;

//     return PopScope(
//       canPop: false,
//       onPopInvokedWithResult: (didPop, result) async {
//         if (didPop) return;

//         final bool? shouldExit = await showDialog<bool>(
//           context: context,
//           builder: (context) => AlertDialog(
//             shape: RoundedRectangleBorder(
//               borderRadius: BorderRadius.circular(16),
//             ),
//             title: const Text('Profile Incomplete'),
//             content: const Text(
//               'Your profile is not yet complete. A complete profile helps you connect better with peers. Are you sure you want to go back?',
//             ),
//             actions: [
//               TextButton(
//                 onPressed: () => Navigator.pop(context, false),
//                 child: Text(
//                   'Continue Editing',
//                   style: TextStyle(color: AppColor.buttonbackgroundcolor),
//                 ),
//               ),
//               TextButton(
//                 onPressed: () => Navigator.pop(context, true),
//                 child: const Text(
//                   'Exit Anyway',
//                   style: TextStyle(color: Colors.red),
//                 ),
//               ),
//             ],
//           ),
//         );

//         if (shouldExit == true && mounted) {
//           Navigator.pop(context);
//         }
//       },
//       child: Scaffold(
//         backgroundColor: Colors.white,
//         appBar: SharedAppBar(
//           backgroundColor: Colors.white,
//           elevation: 0,
//           leading: IconButton(
//             icon: const Icon(Icons.arrow_back, color: Colors.black),
//             onPressed: () async {
//               // This will trigger PopScope's onPopInvoked
//               final bool shouldPop = Navigator.canPop(context);
//               if (shouldPop) {
//                 WidgetsBinding.instance.addPostFrameCallback((_) {
//                   Navigator.maybePop(context);
//                 });
//               }
//             },
//           ),
//           title: Text(
//             'Complete Your Profile',
//             style: AppTypography.appBarTitle.copyWith(color: Colors.black),
//           ),
//         ),
//         body: SingleChildScrollView(
//           padding: EdgeInsets.symmetric(
//             horizontal: isTablet ? screenWidth * 0.15 : screenWidth * 0.05,
//             vertical: screenHeight * 0.02,
//           ),
//           child: Form(
//             key: _formKey,
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 // Header Info
//                 if (widget.firstName != null || widget.lastName != null)
//                   Container(
//                     padding: const EdgeInsets.all(16),
//                     margin: const EdgeInsets.only(bottom: 24),
//                     decoration: BoxDecoration(
//                       color: AppColor.buttonbackgroundcolor.withValues(
//                         alpha: 0.1,
//                       ),
//                       borderRadius: BorderRadius.circular(12),
//                     ),
//                     child: Row(
//                       children: [
//                         Icon(
//                           Icons.info_outline,
//                           color: AppColor.buttonbackgroundcolor,
//                         ),
//                         const SizedBox(width: 12),
//                         Expanded(
//                           child: Text(
//                             'Basic information (${widget.firstName ?? ''} ${widget.lastName ?? ''}, ${widget.companyName ?? ''}, ${widget.designation ?? ''}) is already saved.',
//                             style: AppTypography.caption.copyWith(
//                               color: Colors.grey.shade700,
//                             ),
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),

//                 // Profile Picture Upload Section
//                 Text(
//                   'Profile Picture',
//                   style: AppTypography.inputLabel.copyWith(
//                     color: AppColor.headingtext,
//                   ),
//                 ),
//                 SizedBox(height: screenHeight * 0.01),
//                 Row(
//                   children: [
//                     // Image Preview
//                     Container(
//                       width: 100,
//                       height: 100,
//                       decoration: BoxDecoration(
//                         shape: BoxShape.circle,
//                         border: Border.all(
//                           color: AppColor.buttonbackgroundcolor,
//                           width: 2,
//                         ),
//                       ),
//                       child: ClipOval(
//                         child: _selectedProfileImage != null
//                             ? Image.file(
//                                 _selectedProfileImage!,
//                                 fit: BoxFit.cover,
//                               )
//                             : Icon(
//                                 Icons.person,
//                                 size: 50,
//                                 color: Colors.grey.shade400,
//                               ),
//                       ),
//                     ),
//                     const SizedBox(width: 16),
//                     Expanded(
//                       child: Column(
//                         crossAxisAlignment: CrossAxisAlignment.start,
//                         children: [
//                           ElevatedButton.icon(
//                             onPressed: _isUploadingImage
//                                 ? null
//                                 : _showImageSourceDialog,
//                             icon: const Icon(Icons.camera_alt, size: 18),
//                             label: const Text('Select Image'),
//                             style: ElevatedButton.styleFrom(
//                               backgroundColor: AppColor.buttonbackgroundcolor,
//                             ),
//                           ),
//                           if (_selectedProfileImage != null) ...[
//                             const SizedBox(height: 8),
//                             SizedBox(
//                               width: double.infinity,
//                               child: ElevatedButton(
//                                 onPressed: _isUploadingImage
//                                     ? null
//                                     : _uploadProfileImage,
//                                 style: ElevatedButton.styleFrom(
//                                   backgroundColor: Colors.green,
//                                 ),
//                                 child: _isUploadingImage
//                                     ? const SizedBox(
//                                         height: 20,
//                                         width: 20,
//                                         child: CircularProgressIndicator(
//                                           strokeWidth: 2,
//                                           valueColor:
//                                               AlwaysStoppedAnimation<Color>(
//                                                 Colors.white,
//                                               ),
//                                         ),
//                                       )
//                                     : const Text('Upload Image'),
//                               ),
//                             ),
//                           ],
//                           if (_profilePhotoId != null) ...[
//                             const SizedBox(height: 4),
//                             Text(
//                               '✓ Image uploaded',
//                               style: AppTypography.captionSmall.copyWith(
//                                 color: Colors.green,
//                                 fontWeight: FontWeight.w500,
//                               ),
//                             ),
//                           ],
//                         ],
//                       ),
//                     ),
//                   ],
//                 ),
//                 SizedBox(height: screenHeight * 0.025),

//                 // About Section
//                 CustomTextField(
//                   controller: _aboutController,
//                   label: 'About *',
//                   hint: 'Tell us about yourself...',
//                   keyboardType: TextInputType.multiline,
//                   textCapitalization: TextCapitalization.sentences,
//                   validator: (value) {
//                     if (value == null || value.trim().isEmpty) {
//                       return 'About is required';
//                     }
//                     if (value.trim().length < 20) {
//                       return 'Please provide at least 20 characters';
//                     }
//                     return null;
//                   },
//                 ),
//                 SizedBox(height: screenHeight * 0.025),

//                 // Gender Section
//                 Text(
//                   'Gender *',
//                   style: AppTypography.inputLabel.copyWith(
//                     color: AppColor.headingtext,
//                   ),
//                 ),
//                 SizedBox(height: screenHeight * 0.01),
//                 Row(
//                   children: [
//                     Expanded(
//                       child: RadioListTile<String>(
//                         title: const Text('Male'),
//                         value: 'male',
//                         groupValue: _selectedGender,
//                         onChanged: (String? value) {
//                           setState(() {
//                             _selectedGender = value;
//                           });
//                         },
//                         activeColor: AppColor.buttonbackgroundcolor,
//                       ),
//                     ),
//                     Expanded(
//                       child: RadioListTile<String>(
//                         title: const Text('Female'),
//                         value: 'female',
//                         groupValue: _selectedGender,
//                         onChanged: (String? value) {
//                           setState(() {
//                             _selectedGender = value;
//                           });
//                         },
//                         activeColor: AppColor.buttonbackgroundcolor,
//                       ),
//                     ),
//                     Expanded(
//                       child: RadioListTile<String>(
//                         title: const Text('Other'),
//                         value: 'other',
//                         groupValue: _selectedGender,
//                         onChanged: (String? value) {
//                           setState(() {
//                             _selectedGender = value;
//                           });
//                         },
//                         activeColor: AppColor.buttonbackgroundcolor,
//                       ),
//                     ),
//                   ],
//                 ),
//                 SizedBox(height: screenHeight * 0.025),

//                 // Date of Birth
//                 Text(
//                   'Date of Birth *',
//                   style: AppTypography.inputLabel.copyWith(
//                     color: AppColor.headingtext,
//                   ),
//                 ),
//                 SizedBox(height: screenHeight * 0.01),
//                 InkWell(
//                   onTap: () => _selectDate(context),
//                   child: Container(
//                     padding: const EdgeInsets.symmetric(
//                       horizontal: 16,
//                       vertical: 12,
//                     ),
//                     decoration: BoxDecoration(
//                       border: Border.all(color: Colors.grey.shade300),
//                       borderRadius: BorderRadius.circular(10),
//                     ),
//                     child: Row(
//                       children: [
//                         Icon(Icons.calendar_today, color: Colors.grey.shade600),
//                         const SizedBox(width: 12),
//                         Text(
//                           _selectedDate != null
//                               ? DateFormat('yyyy-MM-dd').format(_selectedDate!)
//                               : 'Select date of birth',
//                           style: _selectedDate != null
//                               ? AppTypography.input.copyWith(
//                                   color: Colors.black,
//                                 )
//                               : AppTypography.inputHint.copyWith(
//                                   color: Colors.grey.shade500,
//                                 ),
//                         ),
//                       ],
//                     ),
//                   ),
//                 ),
//                 SizedBox(height: screenHeight * 0.025),

//                 // Experience Years
//                 CustomTextField(
//                   controller: _experienceYearsController,
//                   label: 'Years of Experience *',
//                   hint: 'e.g., 5',
//                   keyboardType: TextInputType.number,
//                   validator: (value) {
//                     if (value == null || value.trim().isEmpty) {
//                       return 'Experience years is required';
//                     }
//                     final years = int.tryParse(value);
//                     if (years == null || years < 0) {
//                       return 'Please enter a valid number';
//                     }
//                     return null;
//                   },
//                 ),
//                 SizedBox(height: screenHeight * 0.025),

//                 // Experience Summary
//                 CustomTextField(
//                   controller: _experienceSummaryController,
//                   label: 'Experience Summary *',
//                   hint: 'Brief summary of your professional experience...',
//                   keyboardType: TextInputType.multiline,
//                   textCapitalization: TextCapitalization.sentences,
//                   validator: (value) {
//                     if (value == null || value.trim().isEmpty) {
//                       return 'Experience summary is required';
//                     }
//                     if (value.trim().length < 20) {
//                       return 'Please provide at least 20 characters';
//                     }
//                     return null;
//                   },
//                 ),
//                 SizedBox(height: screenHeight * 0.025),

//                 // City
//                 CustomTextField(
//                   controller: _cityController,
//                   label: 'City',
//                   hint: 'Enter your city',
//                   keyboardType: TextInputType.text,
//                 ),
//                 SizedBox(height: screenHeight * 0.025),

//                 // Skills Section
//                 Text(
//                   'Skills *',
//                   style: AppTypography.inputLabel.copyWith(
//                     color: AppColor.headingtext,
//                   ),
//                 ),
//                 SizedBox(height: screenHeight * 0.01),
//                 Row(
//                   children: [
//                     Expanded(
//                       child: CustomTextField(
//                         controller: _skillController,
//                         label: '',
//                         hint: 'Add a skill',
//                         onSubmitted: (_) => _addSkill(),
//                       ),
//                     ),
//                     const SizedBox(width: 8),
//                     ElevatedButton(
//                       onPressed: _addSkill,
//                       style: ElevatedButton.styleFrom(
//                         backgroundColor: AppColor.buttonbackgroundcolor,
//                         padding: const EdgeInsets.symmetric(
//                           horizontal: 20,
//                           vertical: 16,
//                         ),
//                       ),
//                       child: const Text(
//                         'Add',
//                         style: TextStyle(color: Colors.white),
//                       ),
//                     ),
//                   ],
//                 ),
//                 if (_skills.isNotEmpty) ...[
//                   SizedBox(height: screenHeight * 0.01),
//                   Wrap(
//                     spacing: 8,
//                     runSpacing: 8,
//                     children: _skills.asMap().entries.map((entry) {
//                       return Chip(
//                         label: Text(entry.value),
//                         onDeleted: () => _removeSkill(entry.key),
//                         deleteIcon: const Icon(Icons.close, size: 18),
//                         backgroundColor: AppColor.buttonbackgroundcolor
//                             .withValues(alpha: 0.1),
//                       );
//                     }).toList(),
//                   ),
//                 ],
//                 SizedBox(height: screenHeight * 0.025),

//                 // Interests Section
//                 Text(
//                   'Interests *',
//                   style: AppTypography.inputLabel.copyWith(
//                     color: AppColor.headingtext,
//                   ),
//                 ),
//                 SizedBox(height: screenHeight * 0.01),
//                 Row(
//                   children: [
//                     Expanded(
//                       child: CustomTextField(
//                         controller: _interestController,
//                         label: '',
//                         hint: 'Add an interest',
//                         onSubmitted: (_) => _addInterest(),
//                       ),
//                     ),
//                     const SizedBox(width: 8),
//                     ElevatedButton(
//                       onPressed: _addInterest,
//                       style: ElevatedButton.styleFrom(
//                         backgroundColor: AppColor.buttonbackgroundcolor,
//                         padding: const EdgeInsets.symmetric(
//                           horizontal: 20,
//                           vertical: 16,
//                         ),
//                       ),
//                       child: const Text(
//                         'Add',
//                         style: TextStyle(color: Colors.white),
//                       ),
//                     ),
//                   ],
//                 ),
//                 if (_interests.isNotEmpty) ...[
//                   SizedBox(height: screenHeight * 0.01),
//                   Wrap(
//                     spacing: 8,
//                     runSpacing: 8,
//                     children: _interests.asMap().entries.map((entry) {
//                       return Chip(
//                         label: Text(entry.value),
//                         onDeleted: () => _removeInterest(entry.key),
//                         deleteIcon: const Icon(Icons.close, size: 18),
//                         backgroundColor: AppColor.buttonbackgroundcolor
//                             .withValues(alpha: 0.1),
//                       );
//                     }).toList(),
//                   ),
//                 ],
//                 SizedBox(height: screenHeight * 0.025),

//                 // Social Links Section (Optional)
//                 Text(
//                   'Social Links (Optional)',
//                   style: AppTypography.titleSmall.copyWith(
//                     color: AppColor.headingtext,
//                   ),
//                 ),
//                 SizedBox(height: screenHeight * 0.02),
//                 CustomTextField(
//                   controller: _linkedinController,
//                   label: 'LinkedIn (Optional)',
//                   hint: 'https://linkedin.com/in/username',
//                   keyboardType: TextInputType.url,
//                   validator: (value) {
//                     // Optional field - only validate format if provided
//                     if (value != null && value.trim().isNotEmpty) {
//                       if (!value.trim().startsWith('http://') &&
//                           !value.trim().startsWith('https://')) {
//                         return 'Please enter a valid URL';
//                       }
//                     }
//                     return null;
//                   },
//                 ),
//                 SizedBox(height: screenHeight * 0.02),
//                 CustomTextField(
//                   controller: _facebookController,
//                   label: 'Facebook (Optional)',
//                   hint: 'https://facebook.com/username',
//                   keyboardType: TextInputType.url,
//                   validator: (value) {
//                     // Optional field - only validate format if provided
//                     if (value != null && value.trim().isNotEmpty) {
//                       if (!value.trim().startsWith('http://') &&
//                           !value.trim().startsWith('https://')) {
//                         return 'Please enter a valid URL';
//                       }
//                     }
//                     return null;
//                   },
//                 ),
//                 SizedBox(height: screenHeight * 0.02),
//                 CustomTextField(
//                   controller: _instagramController,
//                   label: 'Instagram (Optional)',
//                   hint: 'https://instagram.com/username',
//                   keyboardType: TextInputType.url,
//                   validator: (value) {
//                     // Optional field - only validate format if provided
//                     if (value != null && value.trim().isNotEmpty) {
//                       if (!value.trim().startsWith('http://') &&
//                           !value.trim().startsWith('https://')) {
//                         return 'Please enter a valid URL';
//                       }
//                     }
//                     return null;
//                   },
//                 ),
//                 SizedBox(height: screenHeight * 0.02),
//                 CustomTextField(
//                   controller: _websiteController,
//                   label: 'Website (Optional)',
//                   hint: 'https://yourwebsite.com',
//                   keyboardType: TextInputType.url,
//                   validator: (value) {
//                     // Optional field - only validate format if provided
//                     if (value != null && value.trim().isNotEmpty) {
//                       if (!value.trim().startsWith('http://') &&
//                           !value.trim().startsWith('https://')) {
//                         return 'Please enter a valid URL';
//                       }
//                     }
//                     return null;
//                   },
//                 ),
//                 SizedBox(height: screenHeight * 0.04),

//                 // Submit Button
//                 CustomButton(
//                   text: 'Complete Profile',
//                   onPressed: _submitProfile,
//                   isLoading: _isLoading,
//                   backgroundColor: AppColor.buttonbackgroundcolor,
//                   height: screenHeight * 0.065,
//                 ),
//                 SizedBox(height: screenHeight * 0.02),
//               ],
//             ),
//           ),
//         ),
//       ),
//     );
//   }
// }

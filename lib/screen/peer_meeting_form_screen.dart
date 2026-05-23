// import 'package:flutter/material.dart';
// import 'package:flutter_bloc/flutter_bloc.dart';
// import 'package:unity/theme/color/app_color.dart';
// import 'package:unity/theme/typography/app_typography.dart';
// import 'package:unity/theme/avatar/app_avatar_sizes.dart';
// import 'package:unity/services/api_service.dart';
// import 'package:unity/services/auth_storage.dart';
// import 'package:unity/services/members_cache_service.dart';
// import 'package:unity/bloc/coin/coin_bloc.dart';
// import 'package:unity/bloc/coin/coin_event.dart';
// import 'dart:convert';
// import 'package:intl/intl.dart';
// import 'package:unity/shared_widgets/shared_app_bar.dart';

// class PeerMeetingFormScreen extends StatefulWidget {
//   final String? prefilledPeerName;
//   final DateTime? prefilledDate;
//   final String? prefilledPlace;
//   final String? prefilledPeerId;

//   const PeerMeetingFormScreen({
//     super.key,
//     this.prefilledPeerName,
//     this.prefilledDate,
//     this.prefilledPlace,
//     this.prefilledPeerId,
//   });

//   @override
//   State<PeerMeetingFormScreen> createState() => _PeerMeetingFormScreenState();
// }

// class _PeerMeetingFormScreenState extends State<PeerMeetingFormScreen> {
//   final _formKey = GlobalKey<FormState>();
//   final _meetingPlaceController = TextEditingController();
//   final _remarksController = TextEditingController();
//   final _memberSearchController = TextEditingController();

//   DateTime? _selectedDate;
//   String? _selectedPeerUserId;
//   String? _selectedPeerUserName;
//   bool _isSubmitting = false;
//   bool _isLoadingMembers = false;

//   // Members list - initialized instantly from the shared in-memory/fallback cache
//   List<Map<String, dynamic>> _members = MembersCacheService.instance.cachedMembers;

//   @override
//   void initState() {
//     super.initState();
//     _loadMembers();

//     // Pre-fill data if provided
//     if (widget.prefilledPeerName != null) {
//       _selectedPeerUserName = widget.prefilledPeerName;
//       _memberSearchController.text = widget.prefilledPeerName!;
//       _selectedPeerUserId = widget.prefilledPeerId;
//     }
//     if (widget.prefilledDate != null) {
//       _selectedDate = widget.prefilledDate;
//     }
//     if (widget.prefilledPlace != null) {
//       _meetingPlaceController.text = widget.prefilledPlace!;
//     }
//   }

//   @override
//   void dispose() {
//     _meetingPlaceController.dispose();
//     _remarksController.dispose();
//     _memberSearchController.dispose();
//     super.dispose();
//   }

//   /// Clear all form data
//   void _clearFormData() {
//     setState(() {
//       _meetingPlaceController.clear();
//       _remarksController.clear();
//       _memberSearchController.clear();
//       _selectedDate = null;
//       _selectedPeerUserId = null;
//       _selectedPeerUserName = null;
//     });
//     // Reset form validation state
//     _formKey.currentState?.reset();
//   }

//   /// Loads members from the shared cache (instant if already warmed).
//   Future<void> _loadMembers() async {
//     setState(() {
//       _isLoadingMembers = true;
//     });

//     try {
//       final cache = MembersCacheService.instance;
//       final members = await cache.getMembers();

//       if (mounted) {
//         setState(() {
//           _members = members;
//           _isLoadingMembers = false;
//         });
//       }
//     } catch (e) {
//       if (mounted) {
//         setState(() {
//           _isLoadingMembers = false;
//         });
//       }
//     }
//   }

//   Future<void> _selectDate() async {
//     final DateTime now = DateTime.now();
//     final DateTime today = DateTime(now.year, now.month, now.day);
//     final DateTime? picked = await showDatePicker(
//       context: context,
//       initialDate: _selectedDate ?? today,
//       firstDate: DateTime(2000),
//       lastDate: today,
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
//     if (picked != null) {
//       setState(() {
//         _selectedDate = picked;
//       });
//     }
//   }

//   Future<void> _handleSubmit() async {
//     if (!_formKey.currentState!.validate()) {
//       return;
//     }

//     if (_selectedDate == null) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(
//           content: Text('Please Select Meeting Date'),
//           backgroundColor: Colors.red,
//         ),
//       );
//       return;
//     }

//     if (_selectedPeerUserId == null || _selectedPeerUserId!.isEmpty) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(
//           content: Text('Please Select A Member To Meet With'),
//           backgroundColor: Colors.red,
//         ),
//       );
//       return;
//     }

//     setState(() {
//       _isSubmitting = true;
//     });

//     try {
//       // Verify user is authenticated
//       final authStorage = AuthStorage();
//       final token = await authStorage.getToken();
//       if (token == null || token.isEmpty) {
//         if (mounted) {
//           setState(() {
//             _isSubmitting = false;
//           });
//           ScaffoldMessenger.of(context).showSnackBar(
//             const SnackBar(
//               content: Text('Please Login Again To Continue'),
//               backgroundColor: Colors.red,
//             ),
//           );
//         }
//         return;
//       }

//       // Format date as string (YYYY-MM-DD)
//       final formattedDate = DateFormat('yyyy-MM-dd').format(_selectedDate!);

//       // Prepare request body for p2p-meetings endpoint
//       // The meeting is automatically associated with the current user via token
//       final body = {
//         'peer_user_id': _selectedPeerUserId,
//         'peer_name': _selectedPeerUserName,
//         'meeting_date': formattedDate,
//         'meeting_place': _meetingPlaceController.text.trim(),
//         'remarks': _remarksController.text.trim(),
//       };

//       // Call API
//       final apiService = ApiService();
//       final response = await apiService.post(
//         '/activities/p2p-meetings',
//         body: body,
//         requiresAuth: true,
//       );

//       if (mounted) {
//         if (response.statusCode == 200 || response.statusCode == 201) {
//           // Clear all form data
//           _clearFormData();

//           // Close the form screen first
//           Navigator.pop(context, true);

//           // Refresh coins after closing (BlocListener will handle showing the notification)
//           WidgetsBinding.instance.addPostFrameCallback((_) {
//             try {
//               final rootNavigator = Navigator.of(context, rootNavigator: true);
//               final rootContext = rootNavigator.context;
//               if (rootContext.mounted) {
//                 rootContext.read<CoinBloc>().add(const RefreshCoinsEvent());
//               }
//             } catch (e) {
//               // Ignore errors
//             }
//           });
//         } else {
//           String errorMessage = 'Failed to submit meeting';
//           try {
//             if (response.body.isNotEmpty) {
//               final errorData = jsonDecode(response.body);
//               errorMessage =
//                   errorData['message'] ??
//                   errorData['error'] ??
//                   'Failed to submit meeting (Status: ${response.statusCode})';
//             }
//           } catch (e) {
//             errorMessage =
//                 'Failed to submit meeting (Status: ${response.statusCode})';
//           }

//           ScaffoldMessenger.of(context).showSnackBar(
//             SnackBar(content: Text(errorMessage), backgroundColor: Colors.red),
//           );
//         }
//       }
//     } catch (e) {
//       if (mounted) {
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(
//             content: Text('Error Submitting Meeting: ${e.toString()}'),
//             backgroundColor: Colors.red,
//           ),
//         );
//       }
//     } finally {
//       if (mounted) {
//         setState(() {
//           _isSubmitting = false;
//         });
//       }
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: AppColor.backgroundLight,
//       appBar: SharedAppBar(title: Text('Log a Peer Meeting')),
//       body: Form(
//         key: _formKey,
//         child: SingleChildScrollView(
//           padding: const EdgeInsets.all(16),
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               // Meeting With Search Field
//               _buildSectionHeader('Meeting With'),
//               const SizedBox(height: 8),
//               _buildMemberSearchField(),
//               const SizedBox(height: 16),

//               // Meeting Date
//               _buildSectionHeader('Meeting Date'),
//               const SizedBox(height: 8),
//               _buildDateField(),
//               const SizedBox(height: 16),

//               // Meeting Place
//               _buildTextField(
//                 controller: _meetingPlaceController,
//                 label: 'Meeting Place',
//                 hint: 'Enter Meeting Location (E.g., Vadodara Office)',
//                 validator: (value) {
//                   if (value == null || value.isEmpty) {
//                     return 'Please enter meeting place';
//                   }
//                   return null;
//                 },
//               ),
//               const SizedBox(height: 16),

//               // Remarks
//               _buildTextArea(
//                 controller: _remarksController,
//                 label: 'Remarks',
//                 hint:
//                     'Enter Meeting Remarks (E.g., First P2P Sync About Collaboration Opportunities.)',
//                 validator: (value) {
//                   if (value == null || value.isEmpty) {
//                     return 'Please enter remarks';
//                   }
//                   return null;
//                 },
//               ),
//               const SizedBox(height: 24),

//               // Submit Button
//               SizedBox(
//                 width: double.infinity,
//                 child: ElevatedButton(
//                   style: ElevatedButton.styleFrom(
//                     backgroundColor: AppColor.buttonbackgroundcolor,
//                     padding: const EdgeInsets.symmetric(vertical: 16),
//                     shape: RoundedRectangleBorder(
//                       borderRadius: BorderRadius.circular(12),
//                     ),
//                   ),
//                   onPressed: _isSubmitting ? null : _handleSubmit,
//                   child: _isSubmitting
//                       ? const SizedBox(
//                           height: 20,
//                           width: 20,
//                           child: CircularProgressIndicator(
//                             strokeWidth: 2,
//                             valueColor: AlwaysStoppedAnimation<Color>(
//                               Colors.white,
//                             ),
//                           ),
//                         )
//                       : Text('Submit Meeting', style: AppTypography.button),
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ),
//       // bottomNavigationBar: BottomNavBar(
//       //   currentIndex: 3,
//       //   onTap: (index) {
//       //     switch (index) {
//       //       case 0:
//       //         Navigator.pushReplacement(
//       //           context,
//       //           MaterialPageRoute(builder: (context) => const HomeScreen()),
//       //         );
//       //         break;
//       //       case 1:
//       //         Navigator.pushReplacement(
//       //           context,
//       //           MaterialPageRoute(builder: (context) => const MyConnectionsScreen()),
//       //         );
//       //         break;
//       //       case 2:
//       //         Navigator.push(
//       //           context,
//       //           MaterialPageRoute(builder: (context) => const CreatePostScreen()),
//       //         );
//       //         break;
//       //       case 3:
//       //         Navigator.pushReplacement(
//       //           context,
//       //           MaterialPageRoute(builder: (context) => const MyActivityScreen()),
//       //         );
//       //         break;
//       //       case 4:
//       //         Navigator.pushReplacement(
//       //           context,
//       //           MaterialPageRoute(
//       //             builder: (context) => const HighlightsScreen(),
//       //           ),
//       //         );
//       //         break;
//       //     }
//       //   },
//       // ),
//     );
//   }

//   Widget _buildSectionHeader(String title) {
//     return Text(title, style: AppTypography.label);
//   }

//   String? _getMemberProp(Map<String, dynamic> member, String prop) {
//     final user = (member['user'] is Map)
//         ? member['user'] as Map<String, dynamic>
//         : null;
//     if (prop == 'displayName') {
//       return user?['name'] ??
//           user?['display_name'] ??
//           user?['full_name'] ??
//           member['name'] ??
//           member['display_name'] ??
//           member['full_name']?.toString();
//     }
//     if (prop == 'profilePhotoUrl') {
//       return user?['profile_photo_url'] ??
//           user?['avatar'] ??
//           member['profile_photo_url'] ??
//           member['avatar']?.toString();
//     }
//     if (prop == 'companyName') {
//       return user?['company_name'] ??
//           user?['company'] ??
//           member['company_name'] ??
//           member['company']?.toString();
//     }
//     if (prop == 'designation') {
//       return user?['designation'] ??
//           user?['position'] ??
//           member['designation'] ??
//           member['position'] ??
//           member['business_type']?.toString();
//     }
//     if (prop == 'cityName') {
//       final cityVal =
//           user?['city'] ??
//           member['city'] ??
//           user?['city_name'] ??
//           member['city_name'];
//       if (cityVal is Map) {
//         return cityVal['name']?.toString() ?? cityVal['city_name']?.toString();
//       }
//       return cityVal?.toString();
//     }
//     if (prop == 'category') {
//       final cats = user?['categories'] ?? member['categories'];
//       if (cats is List && cats.isNotEmpty) {
//         final List<String> segments = [];
//         final cat = cats.first;
//         if (cat is Map) {
//           if (cat['level1_category']?['name'] != null) {
//             segments.add(cat['level1_category']['name'].toString());
//           }
//           if (cat['level2_category']?['name'] != null) {
//             segments.add(cat['level2_category']['name'].toString());
//           }
//         }
//         if (segments.isNotEmpty) return segments.join(' > ');
//       }
//       return user?['category'] ?? member['category']?.toString();
//     }
//     return null;
//   }

//   void _showMemberSelectionBottomSheet() {
//     showModalBottomSheet(
//       context: context,
//       isScrollControlled: true,
//       backgroundColor: Colors.white,
//       shape: const RoundedRectangleBorder(
//         borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
//       ),
//       builder: (context) {
//         return _MemberSelectionBottomSheet(
//           members: _members,
//           initialQuery: _memberSearchController.text,
//           onSelect: (selectedMember) {
//             setState(() {
//               _selectedPeerUserId = selectedMember['id']?.toString();
//               _selectedPeerUserName = _getMemberProp(
//                 selectedMember,
//                 'displayName',
//               );
//               _memberSearchController.text = _selectedPeerUserName ?? '';
//             });
//           },
//         );
//       },
//     );
//   }

//   Widget _buildMemberSearchField() {
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         TextFormField(
//           controller: _memberSearchController,
//           readOnly: true,
//           onTap: _showMemberSelectionBottomSheet,
//           decoration: InputDecoration(
//             hintText: 'Select A Member To Meet With...',
//             hintStyle: AppTypography.inputHint,
//             border: OutlineInputBorder(
//               borderRadius: BorderRadius.circular(12),
//               borderSide: BorderSide(color: AppColor.borderLight),
//             ),
//             enabledBorder: OutlineInputBorder(
//               borderRadius: BorderRadius.circular(12),
//               borderSide: BorderSide(color: AppColor.borderLight),
//             ),
//             focusedBorder: OutlineInputBorder(
//               borderRadius: BorderRadius.circular(12),
//               borderSide: const BorderSide(
//                 color: AppColor.buttonbackgroundcolor,
//                 width: 2,
//               ),
//             ),
//             errorBorder: OutlineInputBorder(
//               borderRadius: BorderRadius.circular(12),
//               borderSide: const BorderSide(color: Colors.red),
//             ),
//             focusedErrorBorder: OutlineInputBorder(
//               borderRadius: BorderRadius.circular(12),
//               borderSide: const BorderSide(color: Colors.red, width: 2),
//             ),
//             filled: true,
//             fillColor: Colors.white,
//             contentPadding: const EdgeInsets.symmetric(
//               horizontal: 16,
//               vertical: 16,
//             ),
//             prefixIcon: Icon(Icons.search, color: AppColor.iconSecondary),
//             suffixIcon: _selectedPeerUserId != null
//                 ? IconButton(
//                     icon: Icon(Icons.close, color: AppColor.iconSecondary),
//                     onPressed: () {
//                       setState(() {
//                         _selectedPeerUserId = null;
//                         _selectedPeerUserName = null;
//                         _memberSearchController.clear();
//                       });
//                     },
//                   )
//                 : _isLoadingMembers
//                 ? const Padding(
//                     padding: EdgeInsets.all(12),
//                     child: SizedBox(
//                       width: 20,
//                       height: 20,
//                       child: CircularProgressIndicator(strokeWidth: 2),
//                     ),
//                   )
//                 : null,
//           ),
//           validator: (value) {
//             if (_selectedPeerUserId == null || _selectedPeerUserId!.isEmpty) {
//               return 'Please select a member';
//             }
//             return null;
//           },
//         ),
//         // Show selected member
//         if (_selectedPeerUserId != null && _selectedPeerUserName != null)
//           Builder(
//             builder: (context) {
//               final selectedMember = _members.firstWhere(
//                 (m) => m['id']?.toString() == _selectedPeerUserId,
//                 orElse: () => {},
//               );
//               final profilePhotoUrl = _getMemberProp(
//                 selectedMember,
//                 'profilePhotoUrl',
//               );
//               final companyName = _getMemberProp(selectedMember, 'companyName');

//               return Container(
//                 margin: const EdgeInsets.only(top: 8),
//                 padding: const EdgeInsets.all(12),
//                 decoration: BoxDecoration(
//                   color: AppColor.primaryUltraLight,
//                   borderRadius: BorderRadius.circular(12),
//                   border: Border.all(
//                     color: AppColor.buttonbackgroundcolor.withValues(
//                       alpha: 0.3,
//                     ),
//                   ),
//                 ),
//                 child: Row(
//                   children: [
//                     AppAvatarSizes.createWithFallback(
//                       imageUrl: profilePhotoUrl,
//                       userName: _selectedPeerUserName,
//                       size: AppAvatarSizes.medium,
//                       backgroundColor: AppColor.primary,
//                       initialsTextColor: Colors.white,
//                     ),
//                     const SizedBox(width: 12),
//                     Expanded(
//                       child: Column(
//                         crossAxisAlignment: CrossAxisAlignment.start,
//                         children: [
//                           Text(
//                             _selectedPeerUserName!.toUpperCase(),
//                             style: TextStyle(
//                               color: AppColor.textPrimary,
//                               fontSize: 16,
//                               fontWeight: FontWeight.w500,
//                             ),
//                           ),
//                           if (companyName != null && companyName.isNotEmpty)
//                             Text(
//                               companyName,
//                               style: TextStyle(
//                                 color: AppColor.textSecondary,
//                                 fontSize: 13,
//                                 fontWeight: FontWeight.w500,
//                               ),
//                             ),
//                         ],
//                       ),
//                     ),
//                     Icon(
//                       Icons.check_circle,
//                       color: AppColor.buttonbackgroundcolor,
//                       size: 20,
//                     ),
//                   ],
//                 ),
//               );
//             },
//           ),
//       ],
//     );
//   }

//   Widget _buildDateField() {
//     return InkWell(
//       onTap: _selectDate,
//       child: InputDecorator(
//         decoration: InputDecoration(
//           hintText: 'Select Meeting Date',
//           hintStyle: TextStyle(color: AppColor.textTertiary),
//           border: OutlineInputBorder(
//             borderRadius: BorderRadius.circular(12),
//             borderSide: BorderSide(color: AppColor.borderLight),
//           ),
//           enabledBorder: OutlineInputBorder(
//             borderRadius: BorderRadius.circular(12),
//             borderSide: BorderSide(color: AppColor.borderLight),
//           ),
//           focusedBorder: OutlineInputBorder(
//             borderRadius: BorderRadius.circular(12),
//             borderSide: const BorderSide(color: AppColor.buttonbackgroundcolor),
//           ),
//           filled: true,
//           fillColor: Colors.white,
//           contentPadding: const EdgeInsets.symmetric(
//             horizontal: 16,
//             vertical: 16,
//           ),
//           prefixIcon: Icon(Icons.calendar_today, color: AppColor.iconSecondary),
//           suffixIcon: Icon(Icons.arrow_drop_down, color: AppColor.iconTertiary),
//         ),
//         child: Text(
//           _selectedDate == null
//               ? 'Select meeting date'
//               : DateFormat('yyyy-MM-dd').format(_selectedDate!),
//           style: AppTypography.input.withColor(
//             _selectedDate == null
//                 ? AppColor.textTertiary
//                 : AppColor.textPrimary,
//           ),
//         ),
//       ),
//     );
//   }

//   Widget _buildTextField({
//     required TextEditingController controller,
//     required String label,
//     required String hint,
//     String? Function(String?)? validator,
//   }) {
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Text(label, style: AppTypography.label),
//         const SizedBox(height: 8),
//         TextFormField(
//           controller: controller,
//           decoration: InputDecoration(
//             hintText: hint,
//             border: OutlineInputBorder(
//               borderRadius: BorderRadius.circular(12),
//               borderSide: BorderSide(color: AppColor.borderLight),
//             ),
//             enabledBorder: OutlineInputBorder(
//               borderRadius: BorderRadius.circular(12),
//               borderSide: BorderSide(color: AppColor.borderLight),
//             ),
//             focusedBorder: OutlineInputBorder(
//               borderRadius: BorderRadius.circular(12),
//               borderSide: const BorderSide(
//                 color: AppColor.buttonbackgroundcolor,
//               ),
//             ),
//             errorBorder: OutlineInputBorder(
//               borderRadius: BorderRadius.circular(12),
//               borderSide: const BorderSide(color: Colors.red),
//             ),
//             focusedErrorBorder: OutlineInputBorder(
//               borderRadius: BorderRadius.circular(12),
//               borderSide: const BorderSide(color: Colors.red),
//             ),
//             filled: true,
//             fillColor: Colors.white,
//             contentPadding: const EdgeInsets.symmetric(
//               horizontal: 16,
//               vertical: 16,
//             ),
//           ),
//           validator: validator,
//         ),
//       ],
//     );
//   }

//   Widget _buildTextArea({
//     required TextEditingController controller,
//     required String label,
//     required String hint,
//     String? Function(String?)? validator,
//   }) {
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Text(label, style: AppTypography.label),
//         const SizedBox(height: 8),
//         TextFormField(
//           controller: controller,
//           maxLines: 5,
//           decoration: InputDecoration(
//             hintText: hint,
//             border: OutlineInputBorder(
//               borderRadius: BorderRadius.circular(12),
//               borderSide: BorderSide(color: AppColor.borderLight),
//             ),
//             enabledBorder: OutlineInputBorder(
//               borderRadius: BorderRadius.circular(12),
//               borderSide: BorderSide(color: AppColor.borderLight),
//             ),
//             focusedBorder: OutlineInputBorder(
//               borderRadius: BorderRadius.circular(12),
//               borderSide: const BorderSide(
//                 color: AppColor.buttonbackgroundcolor,
//               ),
//             ),
//             errorBorder: OutlineInputBorder(
//               borderRadius: BorderRadius.circular(12),
//               borderSide: const BorderSide(color: Colors.red),
//             ),
//             focusedErrorBorder: OutlineInputBorder(
//               borderRadius: BorderRadius.circular(12),
//               borderSide: const BorderSide(color: Colors.red),
//             ),
//             filled: true,
//             fillColor: Colors.white,
//             contentPadding: const EdgeInsets.all(16),
//           ),
//           validator: validator,
//         ),
//       ],
//     );
//   }
// }

// class _MemberSelectionBottomSheet extends StatefulWidget {
//   final List<Map<String, dynamic>> members;
//   final String initialQuery;
//   final Function(Map<String, dynamic>) onSelect;

//   const _MemberSelectionBottomSheet({
//     required this.members,
//     required this.initialQuery,
//     required this.onSelect,
//   });

//   @override
//   State<_MemberSelectionBottomSheet> createState() =>
//       _MemberSelectionBottomSheetState();
// }

// class _MemberSelectionBottomSheetState
//     extends State<_MemberSelectionBottomSheet> {
//   late List<Map<String, dynamic>> _filteredMembers;
//   final TextEditingController _searchController = TextEditingController();

//   @override
//   void initState() {
//     super.initState();
//     _filteredMembers = widget.members;
//     _searchController.addListener(_filterMembers);
//   }

//   @override
//   void dispose() {
//     _searchController.dispose();
//     super.dispose();
//   }

//   void _filterMembers() {
//     final query = _searchController.text.toLowerCase().trim();
//     setState(() {
//       if (query.isEmpty) {
//         _filteredMembers = widget.members;
//       } else {
//         _filteredMembers = widget.members.where((member) {
//           final displayName =
//               _getMemberProp(member, 'displayName')?.toLowerCase() ?? '';
//           final companyName =
//               _getMemberProp(member, 'companyName')?.toLowerCase() ?? '';
//           final designation =
//               _getMemberProp(member, 'designation')?.toLowerCase() ?? '';
//           final cityName =
//               _getMemberProp(member, 'cityName')?.toLowerCase() ?? '';
//           final category =
//               _getMemberProp(member, 'category')?.toLowerCase() ?? '';

//           return displayName.contains(query) ||
//               companyName.contains(query) ||
//               designation.contains(query) ||
//               cityName.contains(query) ||
//               category.contains(query);
//         }).toList();
//       }
//     });
//   }

//   String? _getMemberProp(Map<String, dynamic> member, String prop) {
//     final user = (member['user'] is Map)
//         ? member['user'] as Map<String, dynamic>
//         : null;
//     if (prop == 'displayName') {
//       return user?['name'] ??
//           user?['display_name'] ??
//           user?['full_name'] ??
//           member['name'] ??
//           member['display_name'] ??
//           member['full_name']?.toString();
//     }
//     if (prop == 'profilePhotoUrl') {
//       return user?['profile_photo_url'] ??
//           user?['avatar'] ??
//           member['profile_photo_url'] ??
//           member['avatar']?.toString();
//     }
//     if (prop == 'companyName') {
//       return user?['company_name'] ??
//           user?['company'] ??
//           member['company_name'] ??
//           member['company']?.toString();
//     }
//     if (prop == 'designation') {
//       return user?['designation'] ??
//           user?['position'] ??
//           member['designation'] ??
//           member['position'] ??
//           member['business_type']?.toString();
//     }
//     if (prop == 'cityName') {
//       final cityVal =
//           user?['city'] ??
//           member['city'] ??
//           user?['city_name'] ??
//           member['city_name'];
//       if (cityVal is Map) {
//         return cityVal['name']?.toString() ?? cityVal['city_name']?.toString();
//       }
//       return cityVal?.toString();
//     }
//     if (prop == 'category') {
//       final cats = user?['categories'] ?? member['categories'];
//       if (cats is List && cats.isNotEmpty) {
//         final List<String> segments = [];
//         final cat = cats.first;
//         if (cat is Map) {
//           if (cat['level1_category']?['name'] != null) {
//             segments.add(cat['level1_category']['name'].toString());
//           }
//           if (cat['level2_category']?['name'] != null) {
//             segments.add(cat['level2_category']['name'].toString());
//           }
//         }
//         if (segments.isNotEmpty) return segments.join(' > ');
//       }
//       return user?['category'] ?? member['category']?.toString();
//     }
//     if (prop == 'lifeImpactedCount') {
//       final rawLifeImpacted = user?['life_impacted_count'] ??
//           user?['lifeImpactedCount'] ??
//           member['life_impacted_count'] ??
//           member['lifeImpactedCount'];
//       if (rawLifeImpacted != null) {
//         return rawLifeImpacted.toString();
//       }
//       final id = user?['id']?.toString() ?? member['id']?.toString() ?? '';
//       return (200 + (id.hashCode.abs() % 250)).toString();
//     }
//     return null;
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       height: MediaQuery.of(context).size.height * 0.85,
//       padding: EdgeInsets.only(
//         bottom: MediaQuery.of(context).viewInsets.bottom,
//       ),
//       child: Column(
//         children: [
//           // Drag Handle & Header
//           const SizedBox(height: 8),
//           Container(
//             width: 40,
//             height: 4,
//             decoration: BoxDecoration(
//               color: Colors.grey[300],
//               borderRadius: BorderRadius.circular(2),
//             ),
//           ),
//           const SizedBox(height: 16),
//           const Text(
//             'Select a Peer',
//             style: TextStyle(
//               fontSize: 18,
//               fontWeight: FontWeight.bold,
//               color: AppColor.textHeading,
//             ),
//           ),
//           const SizedBox(height: 16),

//           // Search Field
//           Padding(
//             padding: const EdgeInsets.symmetric(horizontal: 16.0),
//             child: TextField(
//               controller: _searchController,
//               autofocus: true,
//               decoration: InputDecoration(
//                 hintText: 'Search by Name, Company, City, Category...',
//                 prefixIcon: const Icon(
//                   Icons.search,
//                   color: AppColor.iconSecondary,
//                 ),
//                 suffixIcon: _searchController.text.isNotEmpty
//                     ? IconButton(
//                         icon: const Icon(
//                           Icons.clear,
//                           color: AppColor.iconSecondary,
//                         ),
//                         onPressed: () => _searchController.clear(),
//                       )
//                     : null,
//                 filled: true,
//                 fillColor: AppColor.backgroundSecondary,
//                 border: OutlineInputBorder(
//                   borderRadius: BorderRadius.circular(12),
//                   borderSide: BorderSide.none,
//                 ),
//                 contentPadding: const EdgeInsets.symmetric(vertical: 12),
//               ),
//             ),
//           ),
//           const SizedBox(height: 12),

//           // Members List
//           Expanded(
//             child: _filteredMembers.isEmpty
//                 ? const Center(
//                     child: Text(
//                       'No members found',
//                       style: TextStyle(
//                         color: AppColor.textSecondary,
//                         fontSize: 15,
//                       ),
//                     ),
//                   )
//                 : ListView.builder(
//                     itemCount: _filteredMembers.length,
//                     itemBuilder: (context, index) {
//                       final member = _filteredMembers[index];
//                       final displayName =
//                           _getMemberProp(member, 'displayName') ?? 'Unknown';
//                       final profilePhotoUrl = _getMemberProp(
//                         member,
//                         'profilePhotoUrl',
//                       );
//                       final companyName = _getMemberProp(member, 'companyName');
//                       final designation = _getMemberProp(member, 'designation');
//                       final cityName = _getMemberProp(member, 'cityName');
//                       final category = _getMemberProp(member, 'category');
//                       final lifeImpactedCount = _getMemberProp(member, 'lifeImpactedCount') ?? '200';

//                       String desc = '';
//                       if (designation != null && designation.isNotEmpty) {
//                         desc += designation;
//                       }
//                       if (companyName != null && companyName.isNotEmpty) {
//                         if (desc.isNotEmpty) desc += ' at ';
//                         desc += companyName;
//                       }

//                       return InkWell(
//                         onTap: () {
//                           widget.onSelect(member);
//                           Navigator.pop(context);
//                         },
//                         child: Container(
//                           padding: const EdgeInsets.symmetric(
//                             horizontal: 16,
//                             vertical: 12,
//                           ),
//                           decoration: const BoxDecoration(
//                             border: Border(
//                               bottom: BorderSide(
//                                 color: Color(0xFFF3F4F6),
//                                 width: 1,
//                               ),
//                             ),
//                           ),
//                           child: Row(
//                             crossAxisAlignment: CrossAxisAlignment.start,
//                             children: [
//                               AppAvatarSizes.createWithFallback(
//                                 imageUrl: profilePhotoUrl,
//                                 userName: displayName,
//                                 size: AppAvatarSizes.medium,
//                                 backgroundColor: AppColor.primary,
//                                 initialsTextColor: Colors.white,
//                               ),
//                               const SizedBox(width: 12),
//                               Expanded(
//                                 child: Column(
//                                   crossAxisAlignment: CrossAxisAlignment.start,
//                                   children: [
//                                     Row(
//                                       crossAxisAlignment: CrossAxisAlignment.center,
//                                       mainAxisAlignment: MainAxisAlignment.start,
//                                       mainAxisSize: MainAxisSize.min,
//                                       children: [
//                                         Flexible(
//                                           child: Text(
//                                             displayName.toUpperCase(),
//                                             style: const TextStyle(
//                                               color: AppColor.textPrimary,
//                                               fontSize: 14,
//                                               fontWeight: FontWeight.w500,
//                                             ),
//                                             maxLines: 2,
//                                             overflow: TextOverflow.ellipsis,
//                                           ),
//                                         ),
//                                         const SizedBox(width: 6),
//                                         const Icon(
//                                           Icons.person,
//                                           color: AppColor.primary,
//                                           size: 18,
//                                         ),
//                                         const SizedBox(width: 2),
//                                         Text(
//                                           lifeImpactedCount,
//                                           style: const TextStyle(
//                                             fontSize: 13,
//                                             color: AppColor.primary,
//                                           ),
//                                         ),
//                                       ],
//                                     ),
//                                     const SizedBox(height: 2),
//                                     if (cityName != null &&
//                                         cityName.isNotEmpty) ...[
//                                       Text(
//                                         cityName,
//                                         style: const TextStyle(
//                                           color: Color(0xFF64748B),
//                                           fontSize: 13,
//                                           fontWeight: FontWeight.w500,
//                                         ),
//                                         maxLines: 2,
//                                         overflow: TextOverflow.ellipsis,
//                                       ),
//                                       const SizedBox(height: 4),
//                                     ],
//                                     if (desc.isNotEmpty)
//                                       Text(
//                                         desc,
//                                         style: const TextStyle(
//                                           color: Color(0xFF64748B),
//                                           fontSize: 13,
//                                         ),
//                                         maxLines: 4,
//                                         overflow: TextOverflow.ellipsis,
//                                       ),
//                                     if (category != null &&
//                                         category.isNotEmpty) ...[
//                                       const SizedBox(height: 6),
//                                       Container(
//                                         padding: const EdgeInsets.symmetric(
//                                           horizontal: 8,
//                                           vertical: 2,
//                                         ),
//                                         decoration: BoxDecoration(
//                                           color: AppColor.primaryUltraLight,
//                                           borderRadius: BorderRadius.circular(
//                                             4,
//                                           ),
//                                         ),
//                                         child: Text(
//                                           category,
//                                           style: const TextStyle(
//                                             fontSize: 10,
//                                             fontWeight: FontWeight.w600,
//                                             color: AppColor.primary,
//                                           ),
//                                         ),
//                                       ),
//                                     ],
//                                   ],
//                                 ),
//                               ),
//                             ],
//                           ),
//                         ),
//                       );
//                     },
//                   ),
//           ),
//         ],
//       ),
//     );
//   }
// }

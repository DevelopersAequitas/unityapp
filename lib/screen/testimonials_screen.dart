// import 'package:flutter/material.dart';
// import 'package:unity/theme/color/app_color.dart';
// import 'package:unity/theme/typography/app_typography.dart';
// import 'package:unity/theme/avatar/app_avatar_sizes.dart';
// import 'package:unity/shared_widgets/shared_app_bar.dart';
// import 'package:unity/widgets/shimmer_widget.dart';
// import 'package:unity/models/testimonial_model.dart';
// import 'package:unity/services/api_service.dart';
// import 'package:unity/services/auth_storage.dart';
// import 'package:unity/screen/testimonial_form_screen.dart';
// import 'dart:convert';

// class TestimonialsScreen extends StatefulWidget {
//   const TestimonialsScreen({super.key});

//   @override
//   State<TestimonialsScreen> createState() => _TestimonialsScreenState();
// }

// class _TestimonialsScreenState extends State<TestimonialsScreen>
//     with SingleTickerProviderStateMixin {
//   late TabController _tabController;
//   final TextEditingController _searchController = TextEditingController();

//   // Data from API
//   final List<TestimonialModel> _givenTestimonials = [];
//   final List<TestimonialModel> _receivedTestimonials = [];
//   bool _isLoadingGiven = false;
//   bool _isLoadingReceived = false;
//   String? _errorMessage;
//   final ApiService _apiService = ApiService();

//   @override
//   void initState() {
//     super.initState();
//     _tabController = TabController(length: 2, vsync: this);
//     _tabController.addListener(() {
//       if (!_tabController.indexIsChanging) {
//         _loadTabData(_tabController.index);
//       }
//     });
//     // Load given testimonials initially
//     _loadGivenTestimonials();
//   }

//   @override
//   void dispose() {
//     _tabController.dispose();
//     _searchController.dispose();
//     super.dispose();
//   }

//   void _loadTabData(int tabIndex) {
//     switch (tabIndex) {
//       case 0: // Given
//         if (_givenTestimonials.isEmpty && !_isLoadingGiven) {
//           _loadGivenTestimonials();
//         }
//         break;
//       case 1: // Received
//         if (_receivedTestimonials.isEmpty && !_isLoadingReceived) {
//           _loadReceivedTestimonials();
//         }
//         break;
//     }
//   }

//   Future<void> _loadGivenTestimonials() async {
//     setState(() {
//       _isLoadingGiven = true;
//       _errorMessage = null;
//     });

//     try {
//       final authStorage = AuthStorage();
//       final token = await authStorage.getToken();
//       if (token == null || token.isEmpty) {
//         if (mounted) {
//           setState(() {
//             _isLoadingGiven = false;
//             _errorMessage = 'Please login again to continue';
//           });
//         }
//         return;
//       }

//       final response = await _apiService.get(
//         '/activities/testimonials?filter=given',
//         requiresAuth: true,
//       );

//       if (!mounted) return;

//       if (response.statusCode == 200 || response.statusCode == 201) {
//         final data = jsonDecode(response.body);
//         List<dynamic> items = _extractItems(data);

//         _givenTestimonials.clear();
//         for (var item in items) {
//           if (item is Map<String, dynamic>) {
//             final testimonial = _mapToTestimonialModel(item, true);
//             if (testimonial != null) {
//               _givenTestimonials.add(testimonial);
//             }
//           }
//         }

//         // Sort by date (most recent first)
//         _givenTestimonials.sort((a, b) => b.createdAt.compareTo(a.createdAt));

//         setState(() {
//           _isLoadingGiven = false;
//         });
//       } else {
//         setState(() {
//           _isLoadingGiven = false;
//           _errorMessage = 'Failed to load testimonials';
//         });
//       }
//     } catch (e) {
//       if (mounted) {
//         setState(() {
//           _isLoadingGiven = false;
//           _errorMessage = 'Error loading testimonials: ${e.toString()}';
//         });
//       }
//     }
//   }

//   Future<void> _loadReceivedTestimonials() async {
//     setState(() {
//       _isLoadingReceived = true;
//       _errorMessage = null;
//     });

//     try {
//       final authStorage = AuthStorage();
//       final token = await authStorage.getToken();
//       if (token == null || token.isEmpty) {
//         if (mounted) {
//           setState(() {
//             _isLoadingReceived = false;
//             _errorMessage = 'Please login again to continue';
//           });
//         }
//         return;
//       }

//       final response = await _apiService.get(
//         '/activities/testimonials?filter=received',
//         requiresAuth: true,
//       );

//       if (!mounted) return;

//       if (response.statusCode == 200 || response.statusCode == 201) {
//         final data = jsonDecode(response.body);
//         List<dynamic> items = _extractItems(data);

//         _receivedTestimonials.clear();
//         for (var item in items) {
//           if (item is Map<String, dynamic>) {
//             final testimonial = _mapToTestimonialModel(item, false);
//             if (testimonial != null) {
//               _receivedTestimonials.add(testimonial);
//             }
//           }
//         }

//         // Sort by date (most recent first)
//         _receivedTestimonials.sort(
//           (a, b) => b.createdAt.compareTo(a.createdAt),
//         );

//         setState(() {
//           _isLoadingReceived = false;
//         });
//       } else {
//         setState(() {
//           _isLoadingReceived = false;
//           _errorMessage = 'Failed to load testimonials';
//         });
//       }
//     } catch (e) {
//       if (mounted) {
//         setState(() {
//           _isLoadingReceived = false;
//           _errorMessage = 'Error loading testimonials: ${e.toString()}';
//         });
//       }
//     }
//   }

//   List<dynamic> _extractItems(dynamic data) {
//     if (data is Map<String, dynamic>) {
//       if (data.containsKey('data') && data['data'] is Map) {
//         final dataMap = data['data'] as Map<String, dynamic>;
//         if (dataMap.containsKey('items') && dataMap['items'] is List) {
//           return dataMap['items'] as List<dynamic>;
//         }
//       } else if (data.containsKey('items') && data['items'] is List) {
//         return data['items'] as List<dynamic>;
//       } else if (data.containsKey('data') && data['data'] is List) {
//         return data['data'] as List<dynamic>;
//       }
//     } else if (data is List) {
//       return data;
//     }
//     return [];
//   }

//   TestimonialModel? _mapToTestimonialModel(
//     Map<String, dynamic> item,
//     bool isGiven,
//   ) {
//     try {
//       final id = item['id']?.toString() ?? '';
//       final fromUserId = item['from_user_id']?.toString() ?? '';
//       final toUserId = item['to_user_id']?.toString() ?? '';
//       final content = item['content']?.toString() ?? '';
//       final media = item['media']?.toString();

//       final createdAtStr = item['created_at']?.toString() ?? '';
//       final updatedAtStr = item['updated_at']?.toString() ?? '';

//       DateTime? createdAt;
//       try {
//         createdAt = DateTime.parse(createdAtStr);
//       } catch (e) {
//         createdAt = DateTime.now();
//       }

//       DateTime? updatedAt;
//       try {
//         updatedAt = DateTime.parse(updatedAtStr);
//       } catch (e) {
//         updatedAt = DateTime.now();
//       }

//       // Extract other user name and profile photo URL
//       final otherUserName = item['other_user_name']?.toString() ?? 'Unknown';

//       // Extract profile photo URL - try multiple field names and nested structures
//       String? otherUserProfilePhotoUrl;

//       // Method 1: Direct field access (primary)
//       if (item.containsKey('other_user_profile_photo_url')) {
//         final value = item['other_user_profile_photo_url'];
//         if (value != null) {
//           final urlStr = value.toString().trim();
//           if (urlStr.isNotEmpty && urlStr != 'null') {
//             otherUserProfilePhotoUrl = urlStr;
//           }
//         }
//       }

//       // Method 2: Alternative field names
//       if (otherUserProfilePhotoUrl == null ||
//           otherUserProfilePhotoUrl.isEmpty) {
//         final altFields = [
//           'other_user_profile_photo',
//           'profile_photo_url',
//           'avatar_url',
//           'photo_url',
//         ];
//         for (final field in altFields) {
//           if (item.containsKey(field)) {
//             final value = item[field];
//             if (value != null) {
//               final urlStr = value.toString().trim();
//               if (urlStr.isNotEmpty && urlStr != 'null') {
//                 otherUserProfilePhotoUrl = urlStr;
//                 break;
//               }
//             }
//           }
//         }
//       }

//       // Method 3: Check nested structures (e.g., other_user object)
//       if ((otherUserProfilePhotoUrl == null ||
//               otherUserProfilePhotoUrl.isEmpty) &&
//           item.containsKey('other_user') &&
//           item['other_user'] is Map) {
//         final otherUser = item['other_user'] as Map<String, dynamic>;
//         if (otherUser.containsKey('profile_photo_url')) {
//           final value = otherUser['profile_photo_url'];
//           if (value != null) {
//             final urlStr = value.toString().trim();
//             if (urlStr.isNotEmpty && urlStr != 'null') {
//               otherUserProfilePhotoUrl = urlStr;
//             }
//           }
//         }
//       }

//       // Clean up - remove empty strings and "null" strings
//       if (otherUserProfilePhotoUrl != null) {
//         otherUserProfilePhotoUrl = otherUserProfilePhotoUrl.trim();
//         if (otherUserProfilePhotoUrl.isEmpty ||
//             otherUserProfilePhotoUrl == 'null' ||
//             otherUserProfilePhotoUrl == 'Null') {
//           otherUserProfilePhotoUrl = null;
//         }
//       }

//       // If URL is a file ID (not a full URL), construct the full URL
//       if (otherUserProfilePhotoUrl != null &&
//           otherUserProfilePhotoUrl.isNotEmpty &&
//           !otherUserProfilePhotoUrl.startsWith('http://') &&
//           !otherUserProfilePhotoUrl.startsWith('https://')) {
//         otherUserProfilePhotoUrl =
//             'https://peersunity.com/api/v1/files/$otherUserProfilePhotoUrl';
//       }

//       // Debug: Log the extracted URL for troubleshooting
//       if (otherUserProfilePhotoUrl != null &&
//           otherUserProfilePhotoUrl.isNotEmpty) {
//         debugPrint(
//           '✅ Extracted profile photo URL for $otherUserName: $otherUserProfilePhotoUrl',
//         );
//       } else {
//         debugPrint('⚠️ No profile photo URL found for $otherUserName');
//         debugPrint('   Available keys: ${item.keys.toList()}');
//         // Check if the field exists but is null
//         if (item.containsKey('other_user_profile_photo_url')) {
//           debugPrint(
//             '   other_user_profile_photo_url exists but value is: ${item['other_user_profile_photo_url']}',
//           );
//         }
//       }

//       return TestimonialModel(
//         id: id,
//         fromUserId: fromUserId,
//         toUserId: toUserId,
//         content: content,
//         media: media,
//         createdAt: createdAt,
//         updatedAt: updatedAt,
//         otherUserName: otherUserName,
//         isGiven: isGiven,
//         otherUserProfilePhotoUrl: otherUserProfilePhotoUrl,
//       );
//     } catch (e) {
//       return null;
//     }
//   }

//   List<TestimonialModel> _getFilteredTestimonials(
//     List<TestimonialModel> testimonials,
//   ) {
//     if (_searchController.text.isEmpty) {
//       return testimonials;
//     }
//     final query = _searchController.text.toLowerCase();
//     return testimonials.where((testimonial) {
//       return testimonial.otherUserName.toLowerCase().contains(query) ||
//           testimonial.content.toLowerCase().contains(query);
//     }).toList();
//   }

//   void _showFullScreenImage(BuildContext context, String imageUrl) {
//     Navigator.of(context).push(
//       MaterialPageRoute(
//         builder: (context) => Scaffold(
//           backgroundColor: Colors.black,
//           appBar: AppBar(
//             backgroundColor: Colors.black,
//             iconTheme: const IconThemeData(color: Colors.white),
//             elevation: 0,
//           ),
//           body: Center(
//             child: InteractiveViewer(
//               minScale: 0.5,
//               maxScale: 4.0,
//               child: Image.network(
//                 imageUrl,
//                 fit: BoxFit.contain,
//                 loadingBuilder: (context, child, loadingProgress) {
//                   if (loadingProgress == null) return child;
//                   return Center(
//                     child: CircularProgressIndicator(
//                       value: loadingProgress.expectedTotalBytes != null
//                           ? loadingProgress.cumulativeBytesLoaded /
//                                 loadingProgress.expectedTotalBytes!
//                           : null,
//                       valueColor: const AlwaysStoppedAnimation<Color>(
//                         Colors.white,
//                       ),
//                     ),
//                   );
//                 },
//                 errorBuilder: (context, error, stackTrace) {
//                   return Center(
//                     child: Column(
//                       mainAxisAlignment: MainAxisAlignment.center,
//                       children: [
//                         const Icon(
//                           Icons.broken_image_rounded,
//                           size: 64,
//                           color: Colors.white70,
//                         ),
//                         const SizedBox(height: 16),
//                         Text(
//                           'Failed to load image',
//                           style: AppTypography.body.withColor(Colors.white70),
//                         ),
//                       ],
//                     ),
//                   );
//                 },
//               ),
//             ),
//           ),
//         ),
//       ),
//     );
//   }

//   @override
//   Widget build(BuildContext context) {
//     final mediaQuery = MediaQuery.of(context);
//     final width = mediaQuery.size.width;
//     final isTablet = width > 600;
//     final horizontalPadding = isTablet ? 24.0 : 16.0;
//     double scaleFor(double base) => base * (width / 375).clamp(0.85, 1.3);

//     return Scaffold(
//       backgroundColor: AppColor.backgroundLight,
//       appBar: SharedAppBar(
//         title: Text('Testimonials'),
//         bottom: PreferredSize(
//           preferredSize: const Size.fromHeight(56),
//           child: Container(
//             decoration: BoxDecoration(
//               color: Colors.white,
//               boxShadow: [
//                 BoxShadow(
//                   color: Colors.black.withValues(alpha: 0.03),
//                   blurRadius: 4,
//                   offset: const Offset(0, 2),
//                 ),
//               ],
//             ),
//             child: TabBar(
//               controller: _tabController,
//               indicatorColor: AppColor.buttonbackgroundcolor,
//               indicatorWeight: 3,
//               labelColor: AppColor.buttonbackgroundcolor,
//               unselectedLabelColor: AppColor.textSecondary,
//               labelStyle: AppTypography.body.semiBold,
//               unselectedLabelStyle: AppTypography.body.medium,
//               dividerColor: Colors.transparent,
//               tabs: const [
//                 Tab(text: 'Given'),
//                 Tab(text: 'Received'),
//               ],
//             ),
//           ),
//         ),
//       ),
//       body: Column(
//         children: [
//           // Enhanced Search Bar
//           Container(
//             padding: EdgeInsets.fromLTRB(
//               horizontalPadding,
//               16,
//               horizontalPadding,
//               16,
//             ),
//             decoration: BoxDecoration(
//               color: Colors.white,
//               boxShadow: [
//                 BoxShadow(
//                   color: Colors.black.withValues(alpha: 0.03),
//                   blurRadius: 8,
//                   offset: const Offset(0, 2),
//                 ),
//               ],
//             ),
//             child: TextField(
//               controller: _searchController,
//               decoration: InputDecoration(
//                 hintText: 'Search Testimonials...',
//                 hintStyle: AppTypography.body.withColor(AppColor.textTertiary),
//                 prefixIcon: Icon(
//                   Icons.search_rounded,
//                   color: AppColor.iconSecondary,
//                   size: 22,
//                 ),
//                 suffixIcon: ValueListenableBuilder<TextEditingValue>(
//                   valueListenable: _searchController,
//                   builder: (context, value, child) {
//                     return value.text.isNotEmpty
//                         ? IconButton(
//                             icon: Icon(
//                               Icons.clear_rounded,
//                               color: AppColor.iconSecondary,
//                               size: 20,
//                             ),
//                             onPressed: () {
//                               setState(() {
//                                 _searchController.clear();
//                               });
//                             },
//                           )
//                         : const SizedBox.shrink();
//                   },
//                 ),
//                 filled: true,
//                 fillColor: AppColor.backgroundLight,
//                 border: OutlineInputBorder(
//                   borderRadius: BorderRadius.circular(16),
//                   borderSide: BorderSide.none,
//                 ),
//                 enabledBorder: OutlineInputBorder(
//                   borderRadius: BorderRadius.circular(16),
//                   borderSide: BorderSide.none,
//                 ),
//                 focusedBorder: OutlineInputBorder(
//                   borderRadius: BorderRadius.circular(16),
//                   borderSide: BorderSide(
//                     color: AppColor.buttonbackgroundcolor,
//                     width: 2,
//                   ),
//                 ),
//                 contentPadding: const EdgeInsets.symmetric(
//                   horizontal: 20,
//                   vertical: 16,
//                 ),
//               ),
//               onChanged: (value) {
//                 setState(() {});
//               },
//             ),
//           ),
//           // Tab Content
//           Expanded(
//             child: TabBarView(
//               controller: _tabController,
//               children: [
//                 _buildGivenTab(scaleFor, horizontalPadding),
//                 _buildReceivedTab(scaleFor, horizontalPadding),
//               ],
//             ),
//           ),
//         ],
//       ),
//       floatingActionButton: Container(
//         decoration: BoxDecoration(
//           borderRadius: BorderRadius.circular(16),
//           boxShadow: [
//             BoxShadow(
//               color: AppColor.buttonbackgroundcolor.withValues(alpha: 0.4),
//               blurRadius: 20,
//               offset: const Offset(0, 8),
//             ),
//           ],
//         ),
//         child: FloatingActionButton.extended(
//           onPressed: () {
//             Navigator.push(
//               context,
//               MaterialPageRoute(
//                 builder: (context) => const TestimonialFormScreen(),
//               ),
//             ).then((_) {
//               // Refresh data after returning from form
//               if (_tabController.index == 0) {
//                 _loadGivenTestimonials();
//               } else {
//                 _loadReceivedTestimonials();
//               }
//             });
//           },
//           backgroundColor: AppColor.buttonbackgroundcolor,
//           elevation: 0,
//           icon: const Icon(Icons.add_rounded, color: Colors.white, size: 24),
//           label: Text(
//             'Add Testimonial',
//             style: AppTypography.button.bold
//                 .withColor(Colors.white)
//                 .copyWith(letterSpacing: 0.3),
//           ),
//         ),
//       ),
//       // bottomNavigationBar: BottomNavBar(
//       //   // Keep Home tab highlighted even on activity screens
//       //   currentIndex: 0,
//       //   onTap: (index) {
//       //     setState(() {
//       //       _currentIndex = index;
//       //     });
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
//       //           MaterialPageRoute(
//       //             builder: (context) => const MyConnectionsScreen(),
//       //           ),
//       //         );
//       //         break;
//       //       case 2:
//       //         // Open unified activities bottom sheet from center (+) button
//       //         showActivitiesBottomSheet(context);
//       //         break;
//       //       case 3:
//       //         Navigator.pushReplacement(
//       //           context,
//       //           MaterialPageRoute(
//       //             builder: (context) => const MyActivityScreen(),
//       //           ),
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

//   Widget _buildGivenTab(
//     double Function(double) scaleFor,
//     double horizontalPadding,
//   ) {
//     if (_isLoadingGiven) {
//       return _buildShimmerList(scaleFor, horizontalPadding);
//     }

//     if (_errorMessage != null) {
//       return _buildErrorState(_errorMessage!, _loadGivenTestimonials);
//     }

//     final filtered = _getFilteredTestimonials(_givenTestimonials);

//     if (filtered.isEmpty && _givenTestimonials.isNotEmpty) {
//       return Center(
//         child: Padding(
//           padding: const EdgeInsets.all(32),
//           child: Column(
//             mainAxisAlignment: MainAxisAlignment.center,
//             children: [
//               Icon(Icons.search_off, size: 64, color: AppColor.textTertiary),
//               const SizedBox(height: 16),
//               Text('No testimonials found', style: AppTypography.title),
//               const SizedBox(height: 8),
//               Text(
//                 'Try adjusting your search',
//                 style: AppTypography.body.withColor(AppColor.textSecondary),
//               ),
//             ],
//           ),
//         ),
//       );
//     }

//     if (filtered.isEmpty) {
//       return _buildEmptyState(
//         'No Testimonials Given Yet',
//         'Start sharing your appreciation with others!',
//         scaleFor,
//       );
//     }

//     return RefreshIndicator(
//       onRefresh: _loadGivenTestimonials,
//       color: AppColor.buttonbackgroundcolor,
//       child: ListView.builder(
//         padding: EdgeInsets.symmetric(
//           horizontal: horizontalPadding,
//           vertical: 20,
//         ),
//         itemCount: filtered.length,
//         itemBuilder: (context, index) {
//           return _buildTestimonialCard(filtered[index], index, scaleFor);
//         },
//       ),
//     );
//   }

//   Widget _buildReceivedTab(
//     double Function(double) scaleFor,
//     double horizontalPadding,
//   ) {
//     if (_isLoadingReceived) {
//       return _buildShimmerList(scaleFor, horizontalPadding);
//     }

//     if (_errorMessage != null) {
//       return _buildErrorState(_errorMessage!, _loadReceivedTestimonials);
//     }

//     final filtered = _getFilteredTestimonials(_receivedTestimonials);

//     if (filtered.isEmpty && _receivedTestimonials.isNotEmpty) {
//       return Center(
//         child: Padding(
//           padding: const EdgeInsets.all(32),
//           child: Column(
//             mainAxisAlignment: MainAxisAlignment.center,
//             children: [
//               Icon(Icons.search_off, size: 64, color: AppColor.textTertiary),
//               const SizedBox(height: 16),
//               Text('No testimonials found', style: AppTypography.title),
//               const SizedBox(height: 8),
//               Text(
//                 'Try adjusting your search',
//                 style: AppTypography.body.withColor(AppColor.textSecondary),
//               ),
//             ],
//           ),
//         ),
//       );
//     }

//     if (filtered.isEmpty) {
//       return _buildEmptyState(
//         'No Testimonials Received Yet',
//         'Testimonials you receive will appear here',
//         scaleFor,
//       );
//     }

//     return RefreshIndicator(
//       onRefresh: _loadReceivedTestimonials,
//       color: AppColor.buttonbackgroundcolor,
//       child: ListView.builder(
//         padding: EdgeInsets.symmetric(
//           horizontal: horizontalPadding,
//           vertical: 20,
//         ),
//         itemCount: filtered.length,
//         itemBuilder: (context, index) {
//           return _buildTestimonialCard(filtered[index], index, scaleFor);
//         },
//       ),
//     );
//   }

//   Widget _buildTestimonialCard(
//     TestimonialModel testimonial,
//     int index,
//     double Function(double) scaleFor,
//   ) {
//     return TweenAnimationBuilder<double>(
//       tween: Tween(begin: 0.0, end: 1.0),
//       duration: Duration(milliseconds: 300 + (index * 40)),
//       curve: Curves.easeOutCubic,
//       builder: (context, value, child) {
//         return Transform.translate(
//           offset: Offset(0, 16 * (1 - value)),
//           child: Opacity(opacity: value, child: child),
//         );
//       },
//       child: Container(
//         margin: const EdgeInsets.only(bottom: 14),
//         decoration: BoxDecoration(
//           color: Colors.white,
//           borderRadius: BorderRadius.circular(16),
//           boxShadow: [
//             BoxShadow(
//               color: Colors.black.withValues(alpha: 0.05),
//               blurRadius: 10,
//               offset: const Offset(0, 2),
//             ),
//           ],
//         ),
//         child: Material(
//           color: Colors.transparent,
//           child: InkWell(
//             borderRadius: BorderRadius.circular(16),
//             onTap: () {},
//             child: Padding(
//               padding: const EdgeInsets.all(16),
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   // Top: avatar, name, date, and badge in one row
//                   Row(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       // Profile Image - Clickable
//                       Builder(
//                         builder: (context) {
//                           final photoUrl = testimonial.otherUserProfilePhotoUrl;
//                           return GestureDetector(
//                             onTap: () {
//                               if (photoUrl != null && photoUrl.isNotEmpty) {
//                                 _showFullScreenImage(context, photoUrl);
//                               }
//                             },
//                             child: CircleAvatar(
//                               radius: AppAvatarSizes.medium,
//                               backgroundColor: AppColor.primaryUltraLight,
//                               backgroundImage:
//                                   photoUrl != null &&
//                                       photoUrl.isNotEmpty &&
//                                       photoUrl.startsWith('http')
//                                   ? NetworkImage(photoUrl) as ImageProvider
//                                   : null,
//                               child:
//                                   photoUrl == null ||
//                                       photoUrl.isEmpty ||
//                                       !photoUrl.startsWith('http')
//                                   ? Icon(
//                                       Icons.person,
//                                       size: 22,
//                                       color: AppColor.primary,
//                                     )
//                                   : null,
//                             ),
//                           );
//                         },
//                       ),
//                       const SizedBox(width: 12),
//                       // Name, Date - Expanded
//                       Expanded(
//                         child: Column(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           children: [
//                             Text(
//                               testimonial.otherUserName,
//                               style: AppTypography.cardTitle,
//                               maxLines: 1,
//                               overflow: TextOverflow.ellipsis,
//                             ),
//                             const SizedBox(height: 4),
//                             Row(
//                               children: [
//                                 Icon(
//                                   Icons.access_time,
//                                   size: 12,
//                                   color: AppColor.textSecondary,
//                                 ),
//                                 const SizedBox(width: 4),
//                                 Text(
//                                   testimonial.formattedDate,
//                                   style: AppTypography.caption,
//                                 ),
//                               ],
//                             ),
//                           ],
//                         ),
//                       ),
//                       // Badge - Right side
//                       Container(
//                         padding: const EdgeInsets.symmetric(
//                           horizontal: 10,
//                           vertical: 5,
//                         ),
//                         decoration: BoxDecoration(
//                           borderRadius: BorderRadius.circular(12),
//                           border: Border.all(
//                             color: testimonial.isGiven
//                                 ? AppColor.buttonbackgroundcolor
//                                 : AppColor.buttonbackgroundcolor.withValues(
//                                     alpha: 0.3,
//                                   ),
//                             width: 1.5,
//                           ),
//                         ),
//                         child: Row(
//                           mainAxisSize: MainAxisSize.min,
//                           children: [
//                             Icon(
//                               testimonial.isGiven
//                                   ? Icons.north_east_rounded
//                                   : Icons.south_west_rounded,
//                               size: 12,
//                               color: AppColor.buttonbackgroundcolor,
//                             ),
//                             const SizedBox(width: 4),
//                             Text(
//                               testimonial.isGiven ? 'Given' : 'Received',
//                               style: AppTypography.labelSmall.semiBold
//                                   .withColor(AppColor.buttonbackgroundcolor),
//                             ),
//                           ],
//                         ),
//                       ),
//                     ],
//                   ),
//                   const SizedBox(height: 12),
//                   // Content text
//                   Text(testimonial.content, style: AppTypography.body),
//                   // Media preview if exists
//                   if (testimonial.mediaItems.isNotEmpty) ...[
//                     const SizedBox(height: 12),
//                     GestureDetector(
//                       onTap: () {
//                         final mediaUrl =
//                             'https://peersunity.com/api/v1/files/${testimonial.mediaItems.first['id']}';
//                         _showFullScreenImage(context, mediaUrl);
//                       },
//                       child: ClipRRect(
//                         borderRadius: BorderRadius.circular(12),
//                         child: AspectRatio(
//                           aspectRatio: 16 / 9,
//                           child: Stack(
//                             fit: StackFit.expand,
//                             children: [
//                               Image.network(
//                                 'https://peersunity.com/api/v1/files/${testimonial.mediaItems.first['id']}',
//                                 fit: BoxFit.cover,
//                                 loadingBuilder:
//                                     (context, child, loadingProgress) {
//                                       if (loadingProgress == null) return child;
//                                       return Container(
//                                         color: AppColor.backgroundLight,
//                                         child: Center(
//                                           child: CircularProgressIndicator(
//                                             value:
//                                                 loadingProgress
//                                                         .expectedTotalBytes !=
//                                                     null
//                                                 ? loadingProgress
//                                                           .cumulativeBytesLoaded /
//                                                       loadingProgress
//                                                           .expectedTotalBytes!
//                                                 : null,
//                                             strokeWidth: 2.5,
//                                             valueColor:
//                                                 AlwaysStoppedAnimation<Color>(
//                                                   AppColor
//                                                       .buttonbackgroundcolor,
//                                                 ),
//                                           ),
//                                         ),
//                                       );
//                                     },
//                                 errorBuilder: (context, error, stackTrace) {
//                                   return Container(
//                                     color: AppColor.backgroundLight,
//                                     child: Center(
//                                       child: Icon(
//                                         Icons.broken_image_rounded,
//                                         size: 32,
//                                         color: AppColor.iconSecondary,
//                                       ),
//                                     ),
//                                   );
//                                 },
//                               ),
//                               // Overlay to indicate it's clickable
//                               Positioned(
//                                 top: 8,
//                                 right: 8,
//                                 child: Container(
//                                   padding: const EdgeInsets.all(6),
//                                   decoration: BoxDecoration(
//                                     color: Colors.black.withValues(alpha: 0.5),
//                                     borderRadius: BorderRadius.circular(8),
//                                   ),
//                                   child: const Icon(
//                                     Icons.fullscreen,
//                                     color: Colors.white,
//                                     size: 16,
//                                   ),
//                                 ),
//                               ),
//                             ],
//                           ),
//                         ),
//                       ),
//                     ),
//                   ],
//                 ],
//               ),
//             ),
//           ),
//         ),
//       ),
//     );
//   }

//   Widget _buildShimmerList(
//     double Function(double) scaleFor,
//     double horizontalPadding,
//   ) {
//     return ListView.builder(
//       padding: EdgeInsets.symmetric(
//         horizontal: horizontalPadding,
//         vertical: 20,
//       ),
//       itemCount: 5,
//       itemBuilder: (context, index) {
//         return Container(
//           margin: const EdgeInsets.only(bottom: 16),
//           height: 200,
//           decoration: BoxDecoration(
//             color: Colors.white,
//             borderRadius: BorderRadius.circular(20),
//           ),
//           child: ShimmerWidget(
//             child: Container(
//               decoration: BoxDecoration(
//                 color: Colors.grey.shade300,
//                 borderRadius: BorderRadius.circular(20),
//               ),
//             ),
//           ),
//         );
//       },
//     );
//   }

//   Widget _buildEmptyState(
//     String title,
//     String message,
//     double Function(double) scaleFor,
//   ) {
//     return Center(
//       child: Column(
//         mainAxisAlignment: MainAxisAlignment.center,
//         children: [
//           Icon(Icons.inbox_outlined, size: 100, color: AppColor.iconSecondary),
//           const SizedBox(height: 24),
//           Text(title, style: AppTypography.headingMedium),
//           const SizedBox(height: 8),
//           Text(
//             message,
//             style: AppTypography.body.withColor(AppColor.textSecondary),
//             textAlign: TextAlign.center,
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildErrorState(String message, VoidCallback onRetry) {
//     return Center(
//       child: Padding(
//         padding: const EdgeInsets.all(24),
//         child: Column(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             Icon(Icons.error_outline, size: 64, color: AppColor.error),
//             const SizedBox(height: 16),
//             Text(
//               'Error',
//               style: AppTypography.headingMedium.withColor(AppColor.error),
//             ),
//             const SizedBox(height: 8),
//             Text(
//               message,
//               style: AppTypography.body.withColor(AppColor.textSecondary),
//               textAlign: TextAlign.center,
//             ),
//             const SizedBox(height: 24),
//             ElevatedButton.icon(
//               onPressed: onRetry,
//               icon: const Icon(Icons.refresh),
//               label: const Text('Retry'),
//               style: ElevatedButton.styleFrom(
//                 backgroundColor: AppColor.buttonbackgroundcolor,
//                 foregroundColor: Colors.white,
//                 padding: const EdgeInsets.symmetric(
//                   horizontal: 24,
//                   vertical: 12,
//                 ),
//                 shape: RoundedRectangleBorder(
//                   borderRadius: BorderRadius.circular(12),
//                 ),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }

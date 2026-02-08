import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/widgets/bottom_nav_bar.dart';
import 'package:unity/widgets/shimmer_widget.dart';
import 'package:unity/models/referral_model.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/screen/referral_passed_form_screen.dart';
import 'package:unity/screen/my_activity_screen.dart';
import 'package:unity/screen/home_screen.dart';
import 'package:unity/screen/my_connections_screen.dart';
import 'package:unity/screen/profile_screen.dart';
import 'package:unity/screen/create_post_screen.dart';
import 'package:unity/widgets/activities_bottom_sheet.dart';
import 'package:sizer/sizer.dart';
import 'dart:convert';

class ReferralsScreen extends StatefulWidget {
  const ReferralsScreen({super.key});

  @override
  State<ReferralsScreen> createState() => _ReferralsScreenState();
}

class _ReferralsScreenState extends State<ReferralsScreen>
    with SingleTickerProviderStateMixin {
  int _currentIndex = 3;
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();

  // Data from API
  final List<ReferralModel> _givenReferrals = [];
  final List<ReferralModel> _receivedReferrals = [];
  bool _isLoadingGiven = false;
  bool _isLoadingReceived = false;
  String? _errorMessage;
  final ApiService _apiService = ApiService();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        _loadTabData(_tabController.index);
      }
    });
    // Load given referrals initially
    _loadGivenReferrals();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _loadTabData(int tabIndex) {
    switch (tabIndex) {
      case 0: // Given
        if (_givenReferrals.isEmpty && !_isLoadingGiven) {
          _loadGivenReferrals();
        }
        break;
      case 1: // Received
        if (_receivedReferrals.isEmpty && !_isLoadingReceived) {
          _loadReceivedReferrals();
        }
        break;
    }
  }

  Future<void> _loadGivenReferrals() async {
    setState(() {
      _isLoadingGiven = true;
      _errorMessage = null;
    });

    try {
      final authStorage = AuthStorage();
      final token = await authStorage.getToken();
      if (token == null || token.isEmpty) {
        if (mounted) {
          setState(() {
            _isLoadingGiven = false;
            _errorMessage = 'Please login again to continue';
          });
        }
        return;
      }

      final response = await _apiService.get(
        '/activities/referrals?filter=given',
        requiresAuth: true,
      );

      if (!mounted) return;

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        List<dynamic> items = _extractItems(data);

        _givenReferrals.clear();
        for (var item in items) {
          if (item is Map<String, dynamic>) {
            final referral = _mapToReferralModel(item, true);
            if (referral != null) {
              _givenReferrals.add(referral);
            }
          }
        }

        // Sort by date (most recent first)
        _givenReferrals.sort((a, b) => b.createdAt.compareTo(a.createdAt));

        setState(() {
          _isLoadingGiven = false;
        });
      } else {
        setState(() {
          _isLoadingGiven = false;
          _errorMessage = 'Failed to load referrals';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingGiven = false;
          _errorMessage = 'Error loading referrals: ${e.toString()}';
        });
      }
    }
  }

  Future<void> _loadReceivedReferrals() async {
    setState(() {
      _isLoadingReceived = true;
      _errorMessage = null;
    });

    try {
      final authStorage = AuthStorage();
      final token = await authStorage.getToken();
      if (token == null || token.isEmpty) {
        if (mounted) {
          setState(() {
            _isLoadingReceived = false;
            _errorMessage = 'Please login again to continue';
          });
        }
        return;
      }

      final response = await _apiService.get(
        '/activities/referrals?filter=received',
        requiresAuth: true,
      );

      if (!mounted) return;

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        List<dynamic> items = _extractItems(data);

        _receivedReferrals.clear();
        for (var item in items) {
          if (item is Map<String, dynamic>) {
            final referral = _mapToReferralModel(item, false);
            if (referral != null) {
              _receivedReferrals.add(referral);
            }
          }
        }

        // Sort by date (most recent first)
        _receivedReferrals.sort((a, b) => b.createdAt.compareTo(a.createdAt));

        setState(() {
          _isLoadingReceived = false;
        });
      } else {
        setState(() {
          _isLoadingReceived = false;
          _errorMessage = 'Failed to load referrals';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingReceived = false;
          _errorMessage = 'Error loading referrals: ${e.toString()}';
        });
      }
    }
  }

  List<dynamic> _extractItems(dynamic data) {
    if (data is Map<String, dynamic>) {
      if (data.containsKey('data') && data['data'] is Map) {
        final dataMap = data['data'] as Map<String, dynamic>;
        if (dataMap.containsKey('items') && dataMap['items'] is List) {
          return dataMap['items'] as List<dynamic>;
        }
      } else if (data.containsKey('items') && data['items'] is List) {
        return data['items'] as List<dynamic>;
      } else if (data.containsKey('data') && data['data'] is List) {
        return data['data'] as List<dynamic>;
      }
    } else if (data is List) {
      return data;
    }
    return [];
  }

  ReferralModel? _mapToReferralModel(Map<String, dynamic> item, bool isGiven) {
    try {
      final id = item['id']?.toString() ?? '';
      final fromUserId = item['from_user_id']?.toString() ?? '';
      final toUserId = item['to_user_id']?.toString() ?? '';
      final referralType = item['referral_type']?.toString() ?? '';
      final referralDate = item['referral_date']?.toString() ?? '';
      final referralOf = item['referral_of']?.toString() ?? '';
      final phone = item['phone']?.toString() ?? '';
      final email = item['email']?.toString() ?? '';
      final address = item['address']?.toString() ?? '';
      final hotValue = item['hot_value'] is int 
          ? item['hot_value'] as int 
          : (item['hot_value'] is String 
              ? int.tryParse(item['hot_value']) ?? 0 
              : 0);
      final remarks = item['remarks']?.toString() ?? '';
      final isDeleted = item['is_deleted'] == true;
      
      final createdAtStr = item['created_at']?.toString() ?? '';
      final updatedAtStr = item['updated_at']?.toString() ?? '';
      
      DateTime createdAt;
      try {
        createdAt = DateTime.parse(createdAtStr);
      } catch (e) {
        createdAt = DateTime.now();
      }
      
      DateTime updatedAt;
      try {
        updatedAt = DateTime.parse(updatedAtStr);
      } catch (e) {
        updatedAt = DateTime.now();
      }
      
      DateTime? deletedAt;
      if (item['deleted_at'] != null) {
        try {
          deletedAt = DateTime.parse(item['deleted_at'].toString());
        } catch (e) {
          deletedAt = null;
        }
      }

      // Extract other user name and profile photo URL
      final otherUserName = item['other_user_name']?.toString() ?? 'Unknown';
      
      // Extract profile photo URL
      String? otherUserProfilePhotoUrl;
      if (item.containsKey('other_user_profile_photo_url')) {
        final value = item['other_user_profile_photo_url'];
        if (value != null) {
          final urlStr = value.toString().trim();
          if (urlStr.isNotEmpty && urlStr != 'null') {
            otherUserProfilePhotoUrl = urlStr;
          }
        }
      }
      
      // Clean up
      if (otherUserProfilePhotoUrl != null && otherUserProfilePhotoUrl.trim().isEmpty) {
        otherUserProfilePhotoUrl = null;
      }
      
      // If URL is a file ID (not a full URL), construct the full URL
      if (otherUserProfilePhotoUrl != null && 
          otherUserProfilePhotoUrl.isNotEmpty &&
          !otherUserProfilePhotoUrl.startsWith('http://') &&
          !otherUserProfilePhotoUrl.startsWith('https://')) {
        otherUserProfilePhotoUrl = 'https://peersunity.com/api/v1/files/$otherUserProfilePhotoUrl';
      }

      return ReferralModel(
        id: id,
        fromUserId: fromUserId,
        toUserId: toUserId,
        referralType: referralType,
        referralDate: referralDate,
        referralOf: referralOf,
        phone: phone,
        email: email,
        address: address,
        hotValue: hotValue,
        remarks: remarks,
        isDeleted: isDeleted,
        createdAt: createdAt,
        updatedAt: updatedAt,
        deletedAt: deletedAt,
        otherUserName: otherUserName,
        isGiven: isGiven,
        otherUserProfilePhotoUrl: otherUserProfilePhotoUrl,
      );
    } catch (e) {
      debugPrint('Error mapping referral: $e');
      return null;
    }
  }

  List<ReferralModel> _getFilteredReferrals(List<ReferralModel> referrals) {
    if (_searchController.text.isEmpty) {
      return referrals;
    }
    final query = _searchController.text.toLowerCase();
    return referrals.where((referral) {
      return referral.otherUserName.toLowerCase().contains(query) ||
          referral.referralOf.toLowerCase().contains(query) ||
          referral.email.toLowerCase().contains(query) ||
          referral.phone.contains(query) ||
          referral.remarks.toLowerCase().contains(query);
    }).toList();
  }

  Widget _buildAvatarImage(String? photoUrl) {
    String? cleanUrl;
    if (photoUrl != null) {
      cleanUrl = photoUrl.trim();
      if (cleanUrl.isEmpty || cleanUrl == 'null' || cleanUrl == 'Null') {
        cleanUrl = null;
      }
    }
    
    final hasValidUrl = cleanUrl != null && cleanUrl.isNotEmpty;

    return Container(
      width: 6.h,
      height: 6.h,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 0.5.h,
            offset: Offset(0, 0.25.h),
          ),
        ],
      ),
      padding: EdgeInsets.all(0.25.w),
      child: Container(
        width: 5.5.h,
        height: 5.5.h,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColor.primaryUltraLight,
        ),
        child: hasValidUrl
            ? ClipOval(
                child: Image.network(
                  cleanUrl!,
                  width: 5.5.h,
                  height: 5.5.h,
                  fit: BoxFit.cover,
                  cacheWidth: 88,
                  cacheHeight: 88,
                  headers: {
                    'Accept': 'image/*',
                  },
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      width: 5.5.h,
                      height: 5.5.h,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColor.primaryUltraLight,
                      ),
                      child: Icon(
                        Icons.person,
                        color: AppColor.buttonbackgroundcolor,
                        size: 3.h,
                      ),
                    );
                  },
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return Container(
                      width: 5.5.h,
                      height: 5.5.h,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColor.primaryUltraLight,
                      ),
                      child: Center(
                        child: SizedBox(
                          width: 2.5.h,
                          height: 2.5.h,
                          child: CircularProgressIndicator(
                            strokeWidth: 0.25.w,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              AppColor.buttonbackgroundcolor,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                  frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
                    if (wasSynchronouslyLoaded) return child;
                    return AnimatedOpacity(
                      opacity: frame == null ? 0 : 1,
                      duration: const Duration(milliseconds: 200),
                      child: child,
                    );
                  },
                ),
              )
            : Icon(
                Icons.person,
                color: AppColor.buttonbackgroundcolor,
                size: 3.h,
              ),
      ),
    );
  }

  Widget _buildCustomTab(String label, int index) {
    return GestureDetector(
      onTap: () {
        _tabController.animateTo(index);
      },
      child: AnimatedBuilder(
        animation: _tabController,
        builder: (context, child) {
          // Calculate the selection value based on animation
          // TabController animation value ranges from 0.0 to (length-1)
          final double value = _tabController.animation!.value;
          // Calculate how "selected" this tab is (1.0 = fully selected, 0.0 = not selected)
          final double selectionValue = 1.0 - (value - index).abs().clamp(0.0, 1.0);
          final isSelected = selectionValue > 0.5;
          
          return Container(
            padding: EdgeInsets.symmetric(vertical: 1.2.h),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: Color.lerp(
                    Colors.transparent,
                    AppColor.buttonbackgroundcolor,
                    selectionValue,
                  )!,
                  width: 0.3.w,
                ),
              ),
            ),
            child: Center(
              child: Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Color.lerp(
                    AppColor.textSecondary,
                    AppColor.buttonbackgroundcolor,
                    selectionValue,
                  ),
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  fontSize: 13.sp,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _showFullScreenImage(BuildContext context, String imageUrl) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            iconTheme: const IconThemeData(color: Colors.white),
            elevation: 0,
          ),
          body: Center(
            child: InteractiveViewer(
              minScale: 0.5,
              maxScale: 4.0,
              child: Image.network(
                imageUrl,
                fit: BoxFit.contain,
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return Center(
                    child: CircularProgressIndicator(
                      value: loadingProgress.expectedTotalBytes != null
                          ? loadingProgress.cumulativeBytesLoaded /
                              loadingProgress.expectedTotalBytes!
                          : null,
                      valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  );
                },
                errorBuilder: (context, error, stackTrace) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.broken_image_rounded,
                          size: 64,
                          color: Colors.white70,
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Failed to load image',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final horizontalPadding = 4.w;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppColor.textHeading, size: 24.sp),
          onPressed: () => Navigator.pop(context),
        ),
        title: null,
      ),
      body: Column(
        children: [
          // Header Section with Title and Subtitle
          Padding(
            padding: EdgeInsets.fromLTRB(horizontalPadding, 1.h, horizontalPadding, 2.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Referrals',
                  style: TextStyle(
                    color: AppColor.textHeading,
                    fontWeight: FontWeight.bold,
                    fontSize: 28.sp,
                  ),
                ),
                SizedBox(height: 0.8.h),
                Text(
                  'Manage your referral network',
                  style: TextStyle(
                    color: AppColor.textSecondary,
                    fontSize: 14.sp,
                  ),
                ),
                SizedBox(height: 2.5.h),
                // Custom Tabs with Underline Indicator
                Row(
                  children: [
                    Expanded(
                      child: _buildCustomTab(
                        'Referrals Given',
                        0,
                      ),
                    ),
                    SizedBox(width: 2.w),
                    Expanded(
                      child: _buildCustomTab(
                        'Referrals Received',
                        1,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Search Bar
          Padding(
            padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search by name or location...',
                hintStyle: TextStyle(
                  color: AppColor.textTertiary,
                  fontSize: 13.sp,
                ),
                prefixIcon: Icon(
                  Icons.search,
                  color: AppColor.iconSecondary,
                  size: 20.sp,
                ),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: Icon(
                          Icons.clear,
                          color: AppColor.iconSecondary,
                          size: 18.sp,
                        ),
                        onPressed: () {
                          setState(() {
                            _searchController.clear();
                          });
                        },
                      )
                    : null,
                filled: true,
                fillColor: AppColor.backgroundLight,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(1.5.h),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(1.5.h),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(1.5.h),
                  borderSide: BorderSide(
                    color: AppColor.buttonbackgroundcolor,
                    width: 0.2.w,
                  ),
                ),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 4.w,
                  vertical: 1.5.h,
                ),
              ),
              onChanged: (value) {
                setState(() {});
              },
            ),
          ),
          SizedBox(height: 2.h),
          // Tab Content
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildGivenTab(horizontalPadding),
                _buildReceivedTab(horizontalPadding),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: Padding(
        padding: EdgeInsets.only(right: horizontalPadding),
        child: Container(
          width: 50.w,
          height: 6.5.h,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(1.5.h),
            color: AppColor.buttonbackgroundcolor,
            boxShadow: [
              BoxShadow(
                color: AppColor.buttonbackgroundcolor.withOpacity(0.3),
                blurRadius: 1.h,
                offset: Offset(0, 0.5.h),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(1.5.h),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const ReferralPassedFormScreen(),
                  ),
                ).then((_) {
                  // Refresh data after returning from form
                  if (_tabController.index == 0) {
                    _loadGivenReferrals();
                  } else {
                    _loadReceivedReferrals();
                  }
                });
              },
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.add,
                    color: Colors.white,
                    size: 22.sp,
                  ),
                  SizedBox(width: 2.w),
                  Flexible(
                    child: Text(
                      'Add Referral',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 15.sp,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      bottomNavigationBar: BottomNavBar(
        // Keep Home tab highlighted even on activity screens
        currentIndex: 0,
        onTap: (index) {
          // Close drawer if it's open before navigation
          try {
            final scaffold = Scaffold.of(context);
            if (scaffold.isDrawerOpen) {
              scaffold.closeDrawer();
              // Wait a frame for drawer to close before navigating
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) {
                  setState(() {
                    _currentIndex = index;
                  });
                  _performNavigation(index);
                }
              });
              return;
            }
          } catch (e) {
            // If context is not available, proceed with navigation
          }
          
          setState(() {
            _currentIndex = index;
          });
          _performNavigation(index);
        },
      ),
    );
  }

  void _performNavigation(int index) {
    switch (index) {
            case 0:
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => const HomeScreen()),
              );
              break;
            case 1:
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => const MyConnectionsScreen()),
              );
              break;
            case 2:
              // Open unified activities bottom sheet from center (+) button
              showActivitiesBottomSheet(context);
              break;
            case 3:
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => const MyActivityScreen()),
              );
              break;
            case 4:
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => const ProfileScreen()),
              );
              break;
    }
  }

  Widget _buildGivenTab(double horizontalPadding) {
    if (_isLoadingGiven) {
      return _buildShimmerList(horizontalPadding);
    }

    if (_errorMessage != null) {
      return _buildErrorState(_errorMessage!, _loadGivenReferrals);
    }

    final filtered = _getFilteredReferrals(_givenReferrals);

    if (filtered.isEmpty) {
      return _buildEmptyState(
        'No Referrals Given Yet',
        'Start sharing referrals with others!',
      );
    }

    return RefreshIndicator(
      onRefresh: _loadGivenReferrals,
      color: AppColor.buttonbackgroundcolor,
      child: ListView.builder(
        padding: EdgeInsets.fromLTRB(horizontalPadding, 2.h, horizontalPadding, 10.h),
        itemCount: filtered.length,
        itemBuilder: (context, index) {
          return _buildReferralCard(filtered[index], index, horizontalPadding);
        },
      ),
    );
  }

  Widget _buildReceivedTab(double horizontalPadding) {
    if (_isLoadingReceived) {
      return _buildShimmerList(horizontalPadding);
    }

    if (_errorMessage != null) {
      return _buildErrorState(_errorMessage!, _loadReceivedReferrals);
    }

    final filtered = _getFilteredReferrals(_receivedReferrals);

    if (filtered.isEmpty) {
      return _buildEmptyState(
        'No Referrals Received Yet',
        'Referrals you receive will appear here',
      );
    }

    return RefreshIndicator(
      onRefresh: _loadReceivedReferrals,
      color: AppColor.buttonbackgroundcolor,
      child: ListView.builder(
        padding: EdgeInsets.fromLTRB(horizontalPadding, 2.h, horizontalPadding, 10.h),
        itemCount: filtered.length,
        itemBuilder: (context, index) {
          return _buildReferralCard(filtered[index], index, horizontalPadding);
        },
      ),
    );
  }

  Widget _buildReferralCard(
      ReferralModel referral, int index, double horizontalPadding) {
    return Container(
      margin: EdgeInsets.only(
        bottom: 2.h,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(2.h),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(2.h),
          onTap: () {},
          child: Padding(
            padding: EdgeInsets.all(2.2.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Row: Avatar, Name, Status
                Row(
                  children: [
                    // Profile Picture
                    GestureDetector(
                      onTap: () {
                        final photoUrl = referral.otherUserProfilePhotoUrl;
                        if (photoUrl != null && photoUrl.isNotEmpty) {
                          _showFullScreenImage(context, photoUrl);
                        }
                      },
                      child: _buildAvatarImage(referral.otherUserProfilePhotoUrl),
                    ),
                    SizedBox(width: 3.w),
                    // Name and Date
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            referral.otherUserName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 16.sp,
                              fontWeight: FontWeight.w600,
                              color: AppColor.textHeading,
                            ),
                          ),
                          SizedBox(height: 0.8.h),
                          Row(
                            children: [
                              Icon(
                                Icons.calendar_today,
                                size: 16.sp,
                                color: AppColor.iconSecondary,
                              ),
                              SizedBox(width: 1.5.w),
                              Flexible(
                                child: Text(
                                  referral.formattedReferralDate,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12.sp,
                                    color: AppColor.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    // Badge showing "Given" or "Received"
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 3.w,
                        vertical: 1.h,
                      ),
                      decoration: BoxDecoration(
                        color: referral.isGiven 
                            ? AppColor.buttonbackgroundcolor 
                            : Colors.green.shade600,
                        borderRadius: BorderRadius.circular(2.5.h),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            referral.isGiven ? Icons.arrow_upward : Icons.arrow_downward,
                            size: 16.sp,
                            color: Colors.white,
                          ),
                          SizedBox(width: 1.5.w),
                          Flexible(
                            child: Text(
                              referral.isGiven ? 'Given' : 'Received',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.sp,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 1.8.h),
                // Divider
                Divider(
                  height: 1,
                  thickness: 0.15.w,
                  color: Colors.grey.shade200,
                ),
                SizedBox(height: 1.8.h),
                // Referral Type
                Padding(
                  padding: EdgeInsets.only(bottom: 1.5.h),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.category_outlined,
                        size: 18.sp,
                        color: AppColor.iconSecondary,
                      ),
                      SizedBox(width: 2.5.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Referral Type',
                              style: TextStyle(
                                fontSize: 11.sp,
                                color: AppColor.textSecondary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            SizedBox(height: 0.5.h),
                            Text(
                              referral.referralTypeDisplay,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14.sp,
                                color: AppColor.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                // Phone
                if (referral.phone.isNotEmpty)
                  Padding(
                    padding: EdgeInsets.only(bottom: 1.5.h),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.phone_outlined,
                          size: 18.sp,
                          color: AppColor.iconSecondary,
                        ),
                        SizedBox(width: 2.5.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Phone',
                                style: TextStyle(
                                  fontSize: 11.sp,
                                  color: AppColor.textSecondary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              SizedBox(height: 0.5.h),
                              Text(
                                referral.phone,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14.sp,
                                  color: AppColor.textPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                // Email
                if (referral.email.isNotEmpty)
                  Padding(
                    padding: EdgeInsets.only(bottom: 1.5.h),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.email_outlined,
                          size: 18.sp,
                          color: AppColor.iconSecondary,
                        ),
                        SizedBox(width: 2.5.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Email',
                                style: TextStyle(
                                  fontSize: 11.sp,
                                  color: AppColor.textSecondary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              SizedBox(height: 0.5.h),
                              Text(
                                referral.email,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14.sp,
                                  color: AppColor.textPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 18.sp,
          color: AppColor.iconSecondary,
        ),
        SizedBox(width: 2.5.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 11.sp,
                  color: AppColor.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
              SizedBox(height: 0.5.h),
              Text(
                value,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14.sp,
                  color: AppColor.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildShimmerList(double horizontalPadding) {
    return ListView.builder(
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: 2.5.h),
      itemCount: 5,
      itemBuilder: (context, index) {
        return Container(
          margin: EdgeInsets.only(bottom: 2.h),
          height: 25.h,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(2.5.h),
          ),
          child: ShimmerWidget(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2.5.h),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmptyState(String title, String message) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(4.w),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.handshake_outlined,
              size: 12.h,
              color: AppColor.iconSecondary,
            ),
            SizedBox(height: 3.h),
            Text(
              title,
              style: TextStyle(
                fontSize: 20.sp,
                fontWeight: FontWeight.bold,
                color: AppColor.textHeading,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 1.h),
            Text(
              message,
              style: TextStyle(
                fontSize: 14.sp,
                color: AppColor.textSecondary,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(String message, VoidCallback onRetry) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(6.w),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 8.h,
              color: AppColor.error,
            ),
            SizedBox(height: 2.h),
            Text(
              'Error',
              style: TextStyle(
                fontSize: 20.sp,
                fontWeight: FontWeight.bold,
                color: AppColor.error,
              ),
            ),
            SizedBox(height: 1.h),
            Text(
              message,
              style: TextStyle(
                fontSize: 14.sp,
                color: AppColor.textSecondary,
              ),
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            SizedBox(height: 3.h),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: Icon(Icons.refresh, size: 20.sp),
              label: Text('Retry', style: TextStyle(fontSize: 14.sp)),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColor.buttonbackgroundcolor,
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 1.5.h),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(1.5.h),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

